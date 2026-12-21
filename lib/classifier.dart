import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;

import 'tflite_runner.dart';

/// Ukuran input model (piksel). Harus sama dengan saat pelatihan.
const int kInputSize = 224;

/// Ambang batas minimal P(batik) dari model Gatekeeper (0.60 = 60%).
/// Bisa diubah kapan saja (misal 0.50 agar lebih longgar, atau 0.65 lebih ketat).
const double kGateThreshold = 0.60;

class Prediction {
  final String label;
  final double score; // probabilitas 0..1
  const Prediction(this.label, this.score);
}

class InferenceResult {
  final List<Prediction> top; // tiga teratas (kosong jika bukan batik)
  final int inferenceMicros; // waktu invoke() model, mikrodetik
  final int preprocessMillis; // waktu praproses gambar, milidetik
  final bool isBatik; // true jika lolos Gatekeeper
  final double batikProbability; // skor P(batik) dari Gatekeeper (0..1)

  const InferenceResult(
    this.top,
    this.inferenceMicros,
    this.preprocessMillis, {
    this.isBatik = true,
    this.batikProbability = 1.0,
  });
}

class BenchmarkResult {
  final int runs;
  final double meanMs;
  final double medianMs;
  final double minMs;
  final double maxMs;
  const BenchmarkResult(
      this.runs, this.meanMs, this.medianMs, this.minMs, this.maxMs);

  String toText() => 'Waktu inferensi ($runs kali, setelah pemanasan)\n'
      'Rata-rata : ${meanMs.toStringAsFixed(2)} ms\n'
      'Median    : ${medianMs.toStringAsFixed(2)} ms\n'
      'Tercepat  : ${minMs.toStringAsFixed(2)} ms\n'
      'Terlambat : ${maxMs.toStringAsFixed(2)} ms';
}

/// Praproses: putar sesuai EXIF -> potong tengah jadi persegi -> resize 224x224
/// (interpolasi "linear" agar identik dengan Bilinear Resize saat pelatihan PyTorch)
/// -> piksel RGB 0..255 (float32). Normalisasi mean/std dan softmax
/// sudah ada DI DALAM model (.tflite), jadi tidak dilakukan di sini.
Float32List preprocessImageBytes(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException(
        'Gambar tidak dapat dibaca (format tidak didukung).');
  }
  var image = img.bakeOrientation(decoded);
  final side = math.min(image.width, image.height);
  image = img.copyCrop(
    image,
    x: (image.width - side) ~/ 2,
    y: (image.height - side) ~/ 2,
    width: side,
    height: side,
  );
  image = img.copyResize(
    image,
    width: kInputSize,
    height: kInputSize,
    interpolation: img.Interpolation.linear,
  );
  if (image.numChannels != 3) {
    image = image.convert(numChannels: 3);
  }
  final out = Float32List(kInputSize * kInputSize * 3);
  var i = 0;
  for (var y = 0; y < kInputSize; y++) {
    for (var x = 0; x < kInputSize; x++) {
      final p = image.getPixel(x, y);
      out[i++] = p.r.toDouble();
      out[i++] = p.g.toDouble();
      out[i++] = p.b.toDouble();
    }
  }
  return out;
}

class BatikClassifier {
  final TfliteRunner _gateRunner = TfliteRunner();
  final TfliteRunner _runner = TfliteRunner();
  List<String> labels = [];
  List<String> gateLabels = [];
  int _batikGateIndex = 0;
  Float32List? _lastInput;

  bool get isReady => _runner.isReady && _gateRunner.isReady;
  bool get hasInput => _lastInput != null;

  Future<void> load() async {
    // 1. Muat model utama (15 motif batik - tidak diubah)
    final labelText = await rootBundle.loadString('assets/labels.txt');
    labels = labelText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final data = await rootBundle.load('assets/model_batik.tflite');
    final bytes =
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

    await _runner.load(
      modelBytes: bytes,
      inputSize: kInputSize,
      numClasses: labels.length,
    );

    // 2. Muat model Gatekeeper (Batik vs Bukan Batik)
    final gateLabelText = await rootBundle.loadString('assets/gate_labels.txt');
    gateLabels = gateLabelText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final idx = gateLabels.indexOf('batik');
    _batikGateIndex = idx >= 0 ? idx : 0;

    final gateData = await rootBundle.load('assets/batik_gate.tflite');
    final gateBytes = gateData.buffer
        .asUint8List(gateData.offsetInBytes, gateData.lengthInBytes);

    await _gateRunner.load(
      modelBytes: gateBytes,
      inputSize: kInputSize,
      numClasses: gateLabels.length,
    );
  }

  List<double> _runInference(Float32List input) {
    return _runner.run(input, kInputSize, labels.length);
  }

  Future<InferenceResult> classifyBytes(Uint8List imageBytes) async {
    final sw = Stopwatch()..start();
    final input = await compute(preprocessImageBytes, imageBytes);
    final preMs = sw.elapsedMilliseconds;
    _lastInput = input;

    final t = Stopwatch()..start();

    // Tahap 1: Cek Gatekeeper (apakah objek ini batik atau bukan?)
    final gateProbs = _gateRunner.run(input, kInputSize, gateLabels.length);
    final batikProb = gateProbs[_batikGateIndex];
    if (batikProb < kGateThreshold) {
      t.stop();
      return InferenceResult(
        const [],
        t.elapsedMicroseconds,
        preMs,
        isBatik: false,
        batikProbability: batikProb,
      );
    }

    // Tahap 2: Lolos Gatekeeper -> klasifikasi ke 15 motif batik
    final probs = _runInference(input);
    t.stop();

    final order = List<int>.generate(probs.length, (i) => i)
      ..sort((a, b) => probs[b].compareTo(probs[a]));
    final top =
        order.take(3).map((i) => Prediction(labels[i], probs[i])).toList();
    return InferenceResult(
      top,
      t.elapsedMicroseconds,
      preMs,
      isBatik: true,
      batikProbability: batikProb,
    );
  }

  /// Ukur kecepatan inferensi model 15 motif pada gambar terakhir (50 kali).
  Future<BenchmarkResult> benchmark({int warmup = 5, int runs = 50}) async {
    final input = _lastInput;
    if (input == null) throw StateError('Belum ada gambar untuk diuji.');

    for (var i = 0; i < warmup; i++) {
      _runInference(input);
    }
    final times = <double>[];
    for (var i = 0; i < runs; i++) {
      final t = Stopwatch()..start();
      _runInference(input);
      t.stop();
      times.add(t.elapsedMicroseconds / 1000.0);
      if (i % 5 == 4) {
        await Future<void>.delayed(Duration.zero); // beri napas ke UI
      }
    }
    final sorted = [...times]..sort();
    final mean = times.reduce((a, b) => a + b) / times.length;
    final median = sorted.length.isOdd
        ? sorted[sorted.length ~/ 2]
        : (sorted[sorted.length ~/ 2 - 1] + sorted[sorted.length ~/ 2]) / 2;
    return BenchmarkResult(runs, mean, median, sorted.first, sorted.last);
  }

  void dispose() {
    _gateRunner.dispose();
    _runner.dispose();
  }
}