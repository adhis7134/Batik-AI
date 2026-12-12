import 'dart:js_interop';
import 'package:flutter/foundation.dart';

@JS('eval')
external JSAny? _jsEval(JSString code);

@JS('batikCamera.capturePhoto')
external JSPromise<JSUint8Array?> _jsCapturePhoto();

@JS('batikCamera.diagnoseCameras')
external JSPromise<JSString> _jsDiagnoseCameras(JSBoolean requestPermission);

const String _kInitCameraJs = r'''
window.batikCamera = {
  VIRTUAL_CAMERA_REGEX: /camo|reincubate|obs|droidcam|iriun|virtual|manycam|snap camera|xsplit|epoccam|vcam|ndi|animaze|prism|splitcam|youcam/i,
  PHYSICAL_CAMERA_REGEX: /usb video|video device|integrated|internal|built-in|hd webcam|hd camera|user facing|usb2\.0|uvc|front|laptop|webcam|realtek|chicony|sunplus|sonix|bison|azurewave|logitech/i,

  isVirtual: function(label) {
    return this.VIRTUAL_CAMERA_REGEX.test(label || '');
  },

  isPreferredPhysical: function(label) {
    return this.PHYSICAL_CAMERA_REGEX.test(label || '');
  },

  getVideoDevicesWithLabels: async function(requestPermission) {
    if (!navigator.mediaDevices || !navigator.mediaDevices.enumerateDevices) {
      throw new Error('Browser ini tidak mendukung enumerateDevices().');
    }
    let devices = await navigator.mediaDevices.enumerateDevices();
    let videoDevices = devices.filter(d => d.kind === 'videoinput');

    // Pada WebRTC Chrome, label kamera dikosongkan sebelum izin kamera diberikan.
    if (requestPermission && (videoDevices.length === 0 || videoDevices.some(d => !d.label))) {
      const tempStream = await navigator.mediaDevices.getUserMedia({ video: true, audio: false });
      tempStream.getTracks().forEach(t => t.stop());
      await new Promise(r => setTimeout(r, 120));
      devices = await navigator.mediaDevices.enumerateDevices();
      videoDevices = devices.filter(d => d.kind === 'videoinput');
    }
    return videoDevices;
  },

  selectBestPhysicalCamera: function(videoDevices) {
    if (!videoDevices || videoDevices.length === 0) return null;

    // 1. Abaikan semua kamera virtual (Camo, OBS Virtual Camera, DroidCam, Iriun, dll.)
    const nonVirtual = videoDevices.filter(d => !this.isVirtual(d.label));

    // 2. Prioritaskan webcam fisik bawaan laptop (USB Video Device / Integrated Camera / HD Webcam)
    const preferredPhysical = nonVirtual.filter(d => this.isPreferredPhysical(d.label));
    if (preferredPhysical.length > 0) {
      return preferredPhysical[0];
    }

    // 3. Jika label tidak memuat kata kunci di atas tetapi bukan kamera virtual, pilih kamera non-virtual pertama
    if (nonVirtual.length > 0) {
      return nonVirtual[0];
    }

    // 4. Fallback terakhir hanya jika tidak ada kamera lain sama sekali
    return videoDevices[0];
  },

  diagnoseCameras: async function(requestPermission) {
    try {
      const videoDevices = await this.getVideoDevicesWithLabels(!!requestPermission);
      const chosen = this.selectBestPhysicalCamera(videoDevices);
      const lines = ['=== DAFTAR KAMERA TERDETEKSI (availableCameras / enumerateDevices) ==='];
      videoDevices.forEach((d, idx) => {
        const label = d.label || ('Kamera #' + (idx + 1) + ' (label menunggu izin kamera)');
        const virtualTag = this.isVirtual(d.label) ? ' [VIRTUAL - DIABAIKAN]' : ' [FISIK]';
        const selectedTag = (chosen && chosen.deviceId === d.deviceId) ? ' <-- DIPILIH OTOMATIS' : '';
        lines.push((idx + 1) + '. "' + label + '" (id: ' + (d.deviceId ? d.deviceId.slice(0, 12) + '...' : '-') + ')' + virtualTag + selectedTag);
      });
      if (chosen) {
        lines.push('Kamera aktif yang dipilih: "' + (chosen.label || chosen.deviceId) + '"');
      } else {
        lines.push('Tidak ada kamera yang terdeteksi.');
      }
      const report = lines.join('\n');
      console.log(report);
      return report;
    } catch (e) {
      return 'Gagal mendeteksi daftar kamera: ' + e;
    }
  },

  openCameraStream: async function(deviceId) {
    if (deviceId) {
      try {
        return await navigator.mediaDevices.getUserMedia({
          video: { deviceId: { exact: deviceId }, width: { ideal: 1280 }, height: { ideal: 720 } },
          audio: false
        });
      } catch (_) {
        return await navigator.mediaDevices.getUserMedia({
          video: { deviceId: { exact: deviceId } },
          audio: false
        });
      }
    }
    return await navigator.mediaDevices.getUserMedia({
      video: true,
      audio: false
    });
  },

  capturePhoto: async function() {
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      throw new Error('Browser ini tidak mendukung akses kamera WebRTC.');
    }

    let videoDevices;
    try {
      videoDevices = await this.getVideoDevicesWithLabels(true);
    } catch (err) {
      throw new Error('Gagal mengakses kamera: pastikan izin kamera di Chrome sudah diizinkan (' + err.message + ').');
    }

    if (videoDevices.length === 0) {
      throw new Error('Tidak ada perangkat kamera/webcam yang terdeteksi.');
    }

    const bestCamera = this.selectBestPhysicalCamera(videoDevices);
    await this.diagnoseCameras(false);

    let currentStream;
    try {
      currentStream = await this.openCameraStream(bestCamera ? bestCamera.deviceId : null);
    } catch (err) {
      throw new Error('Gagal membuka webcam fisik (' + (bestCamera ? bestCamera.label : '') + '): ' + err.message);
    }

    return new Promise((resolve, reject) => {
      const overlay = document.createElement('div');
      overlay.style.cssText = 'position:fixed;inset:0;background:rgba(0,0,0,0.75);z-index:2147483647;display:flex;align-items:center;justify-content:center;padding:16px;font-family:system-ui,-apple-system,sans-serif;pointer-events:auto;';
      ['pointerdown', 'pointerup', 'mousedown', 'mouseup', 'click', 'touchstart', 'touchend'].forEach(evt => {
        overlay.addEventListener(evt, (e) => e.stopPropagation());
      });

      const card = document.createElement('div');
      card.style.cssText = 'background:#fff8f5;border-radius:20px;max-width:480px;width:100%;padding:20px;box-shadow:0 12px 32px rgba(0,0,0,0.35);display:flex;flex-direction:column;gap:10px;align-items:center;';

      const title = document.createElement('div');
      title.textContent = 'Ambil Foto Kain Batik (Webcam Fisik)';
      title.style.cssText = 'font-size:18px;font-weight:600;color:#3e2723;';

      const subtitle = document.createElement('div');
      subtitle.textContent = 'Pilih Perangkat Kamera (Camo & OBS sudah diabaikan otomatis):';
      subtitle.style.cssText = 'font-size:12px;color:#5d4037;width:100%;text-align:left;';

      // Dropdown pemilihan kamera (otomatis memilih USB Video Device / kamera fisik laptop)
      const selectEl = document.createElement('select');
      selectEl.style.cssText = 'width:100%;padding:8px 12px;border-radius:10px;border:1px solid #bcaaa4;background:#ffffff;color:#3e2723;font-size:13px;font-weight:600;outline:none;';

      // Urutkan agar kamera fisik berada paling atas dan kamera virtual di bagian bawah
      const sortedDevices = [...videoDevices].sort((a, b) => {
        const va = this.isVirtual(a.label) ? 1 : 0;
        const vb = this.isVirtual(b.label) ? 1 : 0;
        return va - vb;
      });

      sortedDevices.forEach((d, idx) => {
        const opt = document.createElement('option');
        opt.value = d.deviceId;
        const isVirt = this.isVirtual(d.label);
        opt.textContent = (d.label || ('Kamera ' + (idx + 1))) + (isVirt ? ' [Virtual - Diabaikan]' : ' [Webcam Fisik Laptop]');
        if (bestCamera && d.deviceId === bestCamera.deviceId) {
          opt.selected = true;
        }
        selectEl.appendChild(opt);
      });

      const videoWrap = document.createElement('div');
      videoWrap.style.cssText = 'width:100%;aspect-ratio:1/1;background:#000;border-radius:16px;overflow:hidden;position:relative;display:flex;align-items:center;justify-content:center;';

      const video = document.createElement('video');
      video.autoplay = true;
      video.playsInline = true;
      video.muted = true;
      video.srcObject = currentStream;
      video.style.cssText = 'width:100%;height:100%;object-fit:cover;';
      videoWrap.appendChild(video);

      selectEl.addEventListener('change', async () => {
        const newDeviceId = selectEl.value;
        try {
          if (currentStream) {
            currentStream.getTracks().forEach(t => t.stop());
          }
          currentStream = await this.openCameraStream(newDeviceId);
          video.srcObject = currentStream;
          video.play().catch(() => {});
        } catch (e) {
          console.error('Gagal mengganti kamera:', e);
        }
      });

      const btnRow = document.createElement('div');
      btnRow.style.cssText = 'display:flex;gap:12px;width:100%;margin-top:4px;';

      const cancelBtn = document.createElement('button');
      cancelBtn.type = 'button';
      cancelBtn.textContent = 'Batal';
      cancelBtn.style.cssText = 'flex:1;padding:12px 16px;border-radius:999px;border:1px solid #8d6e63;background:transparent;color:#5d4037;font-size:15px;font-weight:600;cursor:pointer;';

      const snapBtn = document.createElement('button');
      snapBtn.type = 'button';
      snapBtn.textContent = 'Jepret Foto';
      snapBtn.style.cssText = 'flex:1;padding:12px 16px;border-radius:999px;border:none;background:#6d4c41;color:#ffffff;font-size:15px;font-weight:600;cursor:pointer;';

      const cleanup = () => {
        try {
          if (currentStream) {
            currentStream.getTracks().forEach(t => t.stop());
          }
        } catch (_) {}
        if (overlay.parentNode) {
          overlay.parentNode.removeChild(overlay);
        }
      };

      cancelBtn.addEventListener('click', () => {
        cleanup();
        resolve(null);
      });

      snapBtn.addEventListener('click', () => {
        try {
          const vw = video.videoWidth || 640;
          const vh = video.videoHeight || 480;
          const scale = Math.min(1, 1024 / Math.max(vw, vh));
          const cw = Math.round(vw * scale);
          const ch = Math.round(vh * scale);
          const canvas = document.createElement('canvas');
          canvas.width = cw;
          canvas.height = ch;
          const ctx = canvas.getContext('2d');
          ctx.drawImage(video, 0, 0, cw, ch);
          cleanup();
          canvas.toBlob(async (blob) => {
            if (!blob) {
              reject(new Error('Gagal mengambil gambar dari kamera.'));
              return;
            }
            const arrayBuffer = await blob.arrayBuffer();
            resolve(new Uint8Array(arrayBuffer));
          }, 'image/jpeg', 0.92);
        } catch (e) {
          cleanup();
          reject(e);
        }
      });

      btnRow.appendChild(cancelBtn);
      btnRow.appendChild(snapBtn);
      card.appendChild(title);
      card.appendChild(subtitle);
      card.appendChild(selectEl);
      card.appendChild(videoWrap);
      card.appendChild(btnRow);
      overlay.appendChild(card);
      document.body.appendChild(overlay);
      video.play().catch(() => {});
    });
  }
};
''';

Future<void> logAvailableWebCameras() async {
  try {
    _jsEval(_kInitCameraJs.toJS);
    final report = (await _jsDiagnoseCameras(false.toJS).toDart).toDart;
    debugPrint(report);
  } catch (e) {
    debugPrint('Gagal mendiagnosis kamera web: $e');
  }
}

Future<Uint8List?> captureWebCameraPhoto() async {
  _jsEval(_kInitCameraJs.toJS);
  final result = await _jsCapturePhoto().toDart;
  final report = (await _jsDiagnoseCameras(false.toJS).toDart).toDart;
  debugPrint(report);
  return result?.toDart;
}
