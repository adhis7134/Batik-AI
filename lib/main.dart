import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'app_theme.dart';
import 'catalog_page.dart';
import 'classifier.dart';
import 'motif_info.dart';
import 'result_page.dart';
import 'web_camera.dart';

void main() => runApp(const BatikApp());

// ════════════════════════════════════════════════════════════════════════════
//  App root
// ════════════════════════════════════════════════════════════════════════════
class BatikApp extends StatelessWidget {
  const BatikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pengenal Motif Batik',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomePage(),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  HomePage
// ════════════════════════════════════════════════════════════════════════════
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final BatikClassifier _classifier = BatikClassifier();
  final ImagePicker _picker = ImagePicker();

  bool _loadingModel = true;
  bool _scanning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      await _classifier.load();
      if (kIsWeb) await logAvailableWebCameras();
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat model: $e');
    }
    if (mounted) setState(() => _loadingModel = false);
  }

  Future<void> _pick(ImageSource source) async {
    if (_scanning || !_classifier.isReady) return;
    try {
      Uint8List? bytes;
      if (kIsWeb && source == ImageSource.camera) {
        bytes = await captureWebCameraPhoto();
      } else {
        final file = await _picker.pickImage(
          source: source,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 92,
        );
        if (file != null) bytes = await file.readAsBytes();
      }
      if (bytes == null) return;
      if (!mounted) return;

      setState(() {
        _scanning = true;
        _error = null;
      });

      final res = await _classifier.classifyBytes(bytes);
      if (!mounted) return;
      setState(() => _scanning = false);

      await Navigator.push<void>(
        context,
        PageRouteBuilder(
          pageBuilder: (_, anim, _) => FadeTransition(
            opacity: anim,
            child: ResultPage(
              classifier: _classifier,
              imageBytes: bytes!,
              result: res,
            ),
          ),
          transitionDuration: const Duration(milliseconds: 380),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _error = 'Terjadi kesalahan: $e';
      });
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: kKrem50,
        body: _loadingModel ? _buildLoading() : _buildHome(),
      ),
    );
  }

  // ── Layar loading ─────────────────────────────────────────────────────────
  Widget _buildLoading() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [kCoklat900, kCoklat700],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BatikLogo(size: 76),
            SizedBox(height: 28),
            Text(
              'Pengenal Motif Batik',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            SizedBox(height: 6),
            Text('Memuat model AI…',
                style: TextStyle(color: kKrem100, fontSize: 14)),
            SizedBox(height: 36),
            SizedBox(
              width: 160,
              child: LinearProgressIndicator(
                color: kEmasLight,
                backgroundColor: Color(0x33FFFFFF),
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Halaman utama ─────────────────────────────────────────────────────────
  Widget _buildHome() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _HeroSection(
            scanning: _scanning,
            error: _error,
            classifierReady: _classifier.isReady,
            onCamera: () => _pick(ImageSource.camera),
            onGallery: () => _pick(ImageSource.gallery),
          ),
        ),
        SliverToBoxAdapter(
          child: _CatalogPreviewSection(labels: _classifier.labels),
        ),
        const SliverToBoxAdapter(child: _TipsSection()),
        const SliverToBoxAdapter(child: _HomeFooter()),
        const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Hero Section
// ════════════════════════════════════════════════════════════════════════════
class _HeroSection extends StatelessWidget {
  final bool scanning;
  final String? error;
  final bool classifierReady;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  const _HeroSection({
    required this.scanning,
    required this.error,
    required this.classifierReady,
    required this.onCamera,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        // Latar gradien + pattern kawung
        Container(
          height: 300 + topPad,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [kCoklat900, Color(0xFF6D4C41)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: CustomPaint(
            painter: _KawungPatternPainter(
                color: Colors.white.withValues(alpha: 0.045)),
            child: const SizedBox.expand(),
          ),
        ),
        // Lekukan putih di bawah
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 32,
            decoration: const BoxDecoration(
              color: kKrem50,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
          ),
        ),
        // Konten
        Padding(
          padding:
              EdgeInsets.fromLTRB(24, topPad + 24, 24, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo + judul
              Row(
                children: [
                  const _BatikLogo(size: 40),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pengenal Motif Batik',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        'Nusantara · AI On-Device',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              // Tagline
              const Text(
                'Kenali motif\nbatik nusantara',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  height: 1.15,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Identifikasi 15 motif batik dari seluruh\nIndonesia hanya dengan satu foto.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 28),
              // Error banner
              if (error != null) ...[
                _ErrorBanner(message: error!),
                const SizedBox(height: 12),
              ],
              // Tombol aksi
              Row(
                children: [
                  Expanded(
                    child: _HeroButton(
                      icon: Icons.photo_camera_rounded,
                      label: scanning ? 'Menganalisis…' : 'Ambil Foto',
                      primary: true,
                      loading: scanning,
                      disabled: !classifierReady,
                      onTap: onCamera,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _HeroButton(
                      icon: Icons.photo_library_rounded,
                      label: 'Dari Galeri',
                      primary: false,
                      loading: false,
                      disabled: scanning || !classifierReady,
                      onTap: onGallery,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Pratinjau Katalog (di home)
// ════════════════════════════════════════════════════════════════════════════
class _CatalogPreviewSection extends StatelessWidget {
  final List<String> labels;

  const _CatalogPreviewSection({required this.labels});

  @override
  Widget build(BuildContext context) {
    final preview = labels.take(7).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 8, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Koleksi Motif Batik',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: kCoklat900,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CatalogPage(labels: labels)),
                ),
                child: const Text(
                  'Lihat Semua →',
                  style: TextStyle(
                      color: kEmas, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 115,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: preview.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              if (i == preview.length) {
                return _MoreMotifCard(
                  remaining: labels.length - preview.length,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => CatalogPage(labels: labels)),
                  ),
                );
              }
              return _MiniMotifCard(
                label: preview[i],
                onTap: () => showMotifDetailSheet(context, preview[i]),
              );
            },
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}

// Kartu motif kecil (horizontal scroll)
class _MiniMotifCard extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MiniMotifCard({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final info = infoFor(label);
    final color = kMotifColors[label] ?? kCoklat700;
    final icon = kMotifIcons[label] ?? Icons.texture_rounded;
    final shortName = info.nama
        .replaceFirst('Batik ', '')
        .replaceFirst('Kain ', '')
        .replaceFirst('Ikat ', '');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kKrem100, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: kCoklat500.withValues(alpha: 0.07),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                shortName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kCoklat900,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Kartu "+N lagi"
class _MoreMotifCard extends StatelessWidget {
  final int remaining;
  final VoidCallback onTap;

  const _MoreMotifCard({required this.remaining, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 90,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [kCoklat900, kCoklat700],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '+$remaining',
              style: const TextStyle(
                color: kEmasLight,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'motif\nlainnya',
              style: TextStyle(color: kKrem100, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Tips Memotret
// ════════════════════════════════════════════════════════════════════════════
class _TipsSection extends StatelessWidget {
  const _TipsSection();

  static const _tips = [
    (Icons.wb_sunny_rounded, 'Cahaya\nCukup',
        'Pastikan kain batik mendapat cahaya yang merata, hindari bayangan.'),
    (Icons.straighten_rounded, 'Foto dari\nAtas',
        'Bidik tegak lurus dari atas agar motif terlihat penuh dan tidak miring.'),
    (Icons.crop_free_rounded, 'Penuhi\nBingkai',
        'Dekatkan kamera agar motif batik memenuhi seluruh area foto.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tips Memotret',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.bold, color: kCoklat900),
          ),
          const SizedBox(height: 12),
          Row(
            children: _tips.asMap().entries.map((e) {
              final idx = e.key;
              final (icon, title, desc) = e.value;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: idx < 2 ? 10 : 0),
                  child: _TipCard(icon: icon, title: title, description: desc),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _TipCard(
      {required this.icon, required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: description,
      preferBelow: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kKrem100, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: kEmas.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: kEmas, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: kCoklat900,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Footer
// ════════════════════════════════════════════════════════════════════════════
class _HomeFooter extends StatelessWidget {
  const _HomeFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Divider(color: kCoklat100),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.memory_rounded, size: 13, color: kCoklat300),
              const SizedBox(width: 5),
              const Text(
                'EfficientNet-Lite0 · 15 kelas · On-Device',
                style: TextStyle(fontSize: 11.5, color: kCoklat500),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Inferensi berjalan sepenuhnya di perangkat, tanpa internet.',
            style: TextStyle(fontSize: 11, color: kCoklat300),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Shared widgets
// ════════════════════════════════════════════════════════════════════════════

/// Tombol di hero section
class _HeroButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool primary;
  final bool loading;
  final bool disabled;
  final VoidCallback onTap;

  const _HeroButton({
    required this.icon,
    required this.label,
    required this.primary,
    required this.loading,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (primary) {
      return ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: kEmas,
          foregroundColor: Colors.white,
          disabledBackgroundColor: kCoklat500.withValues(alpha: 0.4),
          disabledForegroundColor: Colors.white54,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 0,
        ),
        onPressed: disabled ? null : onTap,
        icon: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : Icon(icon, size: 20),
        label: Text(label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      );
    }
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: disabled ? null : onTap,
      icon: Icon(icon, size: 20),
      label: Text(label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }
}

/// Banner error
class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade900.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: Colors.red.shade200.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

/// Logo bulat emas
class _BatikLogo extends StatelessWidget {
  final double size;

  const _BatikLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [kEmasLight, kEmas],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: kEmas.withValues(alpha: 0.4),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Center(
        child: Icon(Icons.texture_rounded,
            color: Colors.white, size: size * 0.52),
      ),
    );
  }
}

/// CustomPainter: pola kawung berulang di background hero
class _KawungPatternPainter extends CustomPainter {
  final Color color;

  const _KawungPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const double r = 20;
    const double stepX = r * 2.4;
    const double stepY = r * 2.4;

    for (double x = -r; x < size.width + r * 2; x += stepX) {
      for (double y = -r; y < size.height + r * 2; y += stepY) {
        // 4 elips kecil melingkari titik pusat (pola kawung)
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(x, y - r * 0.5), width: r, height: r * 1.3),
            paint);
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(x + r * 0.5, y), width: r * 1.3, height: r),
            paint);
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(x, y + r * 0.5), width: r, height: r * 1.3),
            paint);
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(x - r * 0.5, y), width: r * 1.3, height: r),
            paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KawungPatternPainter old) =>
      old.color != color;
}

// ════════════════════════════════════════════════════════════════════════════
//  Bottom sheet detail motif (dipakai di home & catalog)
// ════════════════════════════════════════════════════════════════════════════
void showMotifDetailSheet(BuildContext context, String label) {
  final info = infoFor(label);
  final color = kMotifColors[label] ?? kCoklat700;
  final icon = kMotifIcons[label] ?? Icons.texture_rounded;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: kCoklat100,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: color, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(info.nama,
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: kCoklat900)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.location_on_rounded,
                                    size: 14, color: kEmas),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(info.daerah,
                                      style: const TextStyle(
                                          fontSize: 13, color: kCoklat500)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: kKrem100),
                  const SizedBox(height: 16),
                  const Text('Tentang Motif',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: kCoklat900)),
                  const SizedBox(height: 8),
                  Text(info.deskripsi,
                      style: const TextStyle(
                          fontSize: 14, color: kCoklat700, height: 1.6)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
