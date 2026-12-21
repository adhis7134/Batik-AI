import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'classifier.dart';
import 'motif_info.dart';

// ════════════════════════════════════════════════════════════════════════════
//  ResultPage — halaman hasil identifikasi motif batik
// ════════════════════════════════════════════════════════════════════════════
class ResultPage extends StatefulWidget {
  final BatikClassifier classifier;
  final Uint8List imageBytes;
  final InferenceResult result;

  const ResultPage({
    super.key,
    required this.classifier,
    required this.imageBytes,
    required this.result,
  });

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage>
    with SingleTickerProviderStateMixin {
  bool _benchmarkBusy = false;
  late final AnimationController _slideCtrl;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut));
    _fadeAnim = CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut);
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  Future<void> _runBenchmark() async {
    if (_benchmarkBusy) return;
    setState(() => _benchmarkBusy = true);
    try {
      final r = await widget.classifier.benchmark();
      if (!mounted) return;
      setState(() => _benchmarkBusy = false);
      await showDialog<void>(
        context: context,
        builder: (_) => _BenchmarkDialog(result: r),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _benchmarkBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Uji kecepatan gagal: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNotBatik = !widget.result.isBatik || widget.result.top.isEmpty;
    final top = isNotBatik ? null : widget.result.top.first;
    final info = top == null ? null : infoFor(top.label);

    return Scaffold(
      backgroundColor: kKrem50,
      body: CustomScrollView(
        slivers: [
          // ── App bar ───────────────────────────────────────────────────────
          SliverAppBar(
            pinned: true,
            backgroundColor: kCoklat900,
            foregroundColor: Colors.white,
            title: const Text(
              'Hasil Identifikasi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.camera_alt_rounded,
                      color: kEmasLight, size: 18),
                  label: const Text('Scan Lagi',
                      style: TextStyle(
                          color: kEmasLight,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ),
              ),
            ],
          ),

          // ── Konten ────────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildImageCard(),
                      const SizedBox(height: 16),
                      if (isNotBatik) ...[
                        _buildNotBatikCard(),
                        const SizedBox(height: 12),
                        _buildNotBatikTipsCard(),
                        const SizedBox(height: 12),
                        _buildPerformanceCard(),
                      ] else ...[
                        _buildMainResultCard(top!, info!),
                        const SizedBox(height: 12),
                        _buildDescriptionCard(info),
                        const SizedBox(height: 12),
                        _buildTopPredictionsCard(),
                        const SizedBox(height: 12),
                        _buildPerformanceCard(),
                      ],
                      const SizedBox(height: 24),
                      _buildScanAgainButton(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Foto hasil scan ───────────────────────────────────────────────────────
  Widget _buildImageCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: kCoklat500.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 1,
          child: Image.memory(widget.imageBytes, fit: BoxFit.cover),
        ),
      ),
    );
  }

  // ── Card penolakan Gatekeeper (bukan motif batik) ─────────────────────────
  Widget _buildNotBatikCard() {
    final batikPct = widget.result.batikProbability * 100;
    final thPct = kGateThreshold * 100;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5D2121), Color(0xFF8C3333)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5D2121).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25), width: 1),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.block_rounded,
                        color: Color(0xFFFFCDD2), size: 13),
                    SizedBox(width: 4),
                    Text('Ditolak Gatekeeper',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Skor Batik · ${batikPct.toStringAsFixed(0)}%',
                  style: const TextStyle(
                      color: Color(0xFFFFCDD2),
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3), width: 1.5),
                ),
                child: const Icon(Icons.do_not_disturb_alt_rounded,
                    color: Color(0xFFFFCDD2), size: 28),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Objek Bukan Motif Batik',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        height: 1.15,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Sistem tidak mendeteksi corak kain batik pada gambar ini.',
                      style: TextStyle(color: Color(0xFFFFEBEE), fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Probabilitas batik (ambang ≥ ${thPct.toStringAsFixed(0)}%)',
                style: const TextStyle(color: Color(0xFFFFEBEE), fontSize: 12),
              ),
              Text(
                '${batikPct.toStringAsFixed(1)}%',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: widget.result.batikProbability.clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFFFF8A80)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Saran saat objek ditolak Gatekeeper ───────────────────────────────────
  Widget _buildNotBatikTipsCard() {
    return const _ResultCard(
      icon: Icons.tips_and_updates_rounded,
      title: 'Saran Pengambilan Gambar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• Pastikan objek yang dipindai adalah kain atau pakaian bermotif batik, bukan kain polos, wajah, atau benda sekitar.\n'
            '• Arahkan kamera lebih dekat hingga corak batik mengisi penuh bagian tengah bingkai.\n'
            '• Gunakan pencahayaan yang cukup dan hindari foto buram atau pantulan layar.',
            style: TextStyle(fontSize: 13.5, color: kCoklat700, height: 1.65),
          ),
        ],
      ),
    );
  }

  // ── Card utama hasil ──────────────────────────────────────────────────────
  Widget _buildMainResultCard(Prediction top, MotifInfo info) {
    final pct = top.score * 100;
    final isLow = top.score < 0.5;
    final color = kMotifColors[top.label] ?? kCoklat700;
    final motifIcon = kMotifIcons[top.label] ?? Icons.texture_rounded;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kCoklat900, Color(0xFF6D4C41)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: kCoklat900.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label & badge
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2), width: 1),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome_rounded,
                        color: kEmasLight, size: 13),
                    SizedBox(width: 4),
                    Text('Teridentifikasi',
                        style: TextStyle(
                            color: kKrem100,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const Spacer(),
              _ConfidenceBadge(score: top.score),
            ],
          ),
          const SizedBox(height: 16),
          // Ikon motif + nama
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: color.withValues(alpha: 0.4), width: 1.5),
                ),
                child: Icon(motifIcon, color: kEmasLight, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.nama,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            color: kEmasLight, size: 13),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(info.daerah,
                              style: const TextStyle(
                                  color: kKrem100, fontSize: 13)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Progress bar keyakinan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tingkat keyakinan',
                  style: TextStyle(color: kKrem100, fontSize: 12)),
              Text('${pct.toStringAsFixed(1)}%',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: top.score,
              minHeight: 9,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor: const AlwaysStoppedAnimation<Color>(kEmasLight),
            ),
          ),
          if (isLow) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: Colors.orange.withValues(alpha: 0.35)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.orange, size: 15),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Keyakinan rendah. Coba foto lebih dekat, terang, dan penuhi bingkai.',
                      style: TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Deskripsi motif ───────────────────────────────────────────────────────
  Widget _buildDescriptionCard(MotifInfo info) {
    return _ResultCard(
      icon: Icons.menu_book_rounded,
      title: 'Tentang Motif Ini',
      child: Text(
        info.deskripsi,
        style: const TextStyle(fontSize: 14, color: kCoklat700, height: 1.65),
      ),
    );
  }

  // ── 3 Prediksi teratas ────────────────────────────────────────────────────
  Widget _buildTopPredictionsCard() {
    return _ResultCard(
      icon: Icons.leaderboard_rounded,
      title: '3 Prediksi Teratas',
      child: Column(
        children: widget.result.top.asMap().entries.map((e) {
          final rank = e.key + 1;
          final pred = e.value;
          return Padding(
            padding: EdgeInsets.only(bottom: rank < 3 ? 12 : 0),
            child: _PredictionRow(rank: rank, pred: pred),
          );
        }).toList(),
      ),
    );
  }

  // ── Performa model ────────────────────────────────────────────────────────
  Widget _buildPerformanceCard() {
    final r = widget.result;
    return _ResultCard(
      icon: Icons.speed_rounded,
      title: 'Performa Model',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _StatChip(
                label: 'Inferensi',
                value: '${(r.inferenceMicros / 1000).toStringAsFixed(1)} ms',
              ),
              const SizedBox(width: 10),
              _StatChip(
                label: 'Pra-proses',
                value: '${r.preprocessMillis} ms',
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: kCoklat700,
              side: const BorderSide(color: kCoklat200),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: _benchmarkBusy ? null : _runBenchmark,
            icon: _benchmarkBusy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: kCoklat500),
                  )
                : const Icon(Icons.timer_outlined, size: 18),
            label: Text(_benchmarkBusy ? 'Menguji…' : 'Uji Kecepatan (50 kali)'),
          ),
        ],
      ),
    );
  }

  // ── Tombol scan lagi ──────────────────────────────────────────────────────
  Widget _buildScanAgainButton() {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: kCoklat900,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(vertical: 16),
        elevation: 0,
      ),
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.camera_alt_rounded, size: 20),
      label: const Text(
        'Scan Batik Lagi',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Shared widgets (ResultPage)
// ════════════════════════════════════════════════════════════════════════════

/// Card wrapper dengan icon + title
class _ResultCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _ResultCard(
      {required this.icon, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kKrem100, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: kCoklat500.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: kEmas.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: kEmas, size: 16),
              ),
              const SizedBox(width: 10),
              Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kCoklat900)),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: kKrem100, height: 1),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// Baris prediksi teratas
class _PredictionRow extends StatelessWidget {
  final int rank;
  final Prediction pred;

  const _PredictionRow({required this.rank, required this.pred});

  @override
  Widget build(BuildContext context) {
    final info = infoFor(pred.label);
    final score = pred.score;
    final color = rank == 1 ? kEmas : (rank == 2 ? kCoklat300 : kCoklat200);

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: rank == 1 ? 1 : 0.4),
            border: rank == 1 ? null : Border.all(color: color, width: 1.5),
          ),
          child: Center(
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: rank == 1 ? Colors.white : kCoklat500,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 4,
          child: Text(
            info.nama.replaceFirst('Batik ', '').replaceFirst('Kain ', ''),
            style: const TextStyle(
                fontSize: 13, color: kCoklat900, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          flex: 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: score,
              minHeight: 7,
              backgroundColor: kKrem100,
              valueColor: AlwaysStoppedAnimation<Color>(
                rank == 1 ? kEmas : kCoklat200,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 46,
          child: Text(
            '${(score * 100).toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 12,
              color: rank == 1 ? kCoklat900 : kCoklat300,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

/// Chip statistik kecepatan
class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: kKrem50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kKrem100, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 11, color: kCoklat300)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: kCoklat900)),
          ],
        ),
      ),
    );
  }
}

/// Badge keyakinan (Tinggi / Sedang / Rendah)
class _ConfidenceBadge extends StatelessWidget {
  final double score;

  const _ConfidenceBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final (label, color) = score >= 0.75
        ? ('Tinggi', const Color(0xFF43A047))
        : score >= 0.5
            ? ('Sedang', Colors.orange)
            : ('Rendah', Colors.redAccent);
    final pct = score * 100;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        '$label · ${pct.toStringAsFixed(0)}%',
        style: TextStyle(
            color: color, fontSize: 11.5, fontWeight: FontWeight.bold),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Dialog benchmark
// ════════════════════════════════════════════════════════════════════════════
class _BenchmarkDialog extends StatelessWidget {
  final BenchmarkResult result;

  const _BenchmarkDialog({required this.result});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: kEmas.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10)),
                  child:
                      const Icon(Icons.timer_outlined, color: kEmas, size: 18),
                ),
                const SizedBox(width: 10),
                const Text('Uji Kecepatan',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: kCoklat900)),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: kKrem100),
            const SizedBox(height: 10),
            _row('Jumlah uji', '${result.runs}×'),
            _row('Rata-rata', '${result.meanMs.toStringAsFixed(2)} ms'),
            _row('Median', '${result.medianMs.toStringAsFixed(2)} ms'),
            _row('Tercepat', '${result.minMs.toStringAsFixed(2)} ms'),
            _row('Terlambat', '${result.maxMs.toStringAsFixed(2)} ms'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kCoklat700,
                      side: const BorderSide(color: kCoklat200),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: result.toText())),
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('Salin'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kCoklat900,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: kCoklat500)),
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  color: kCoklat900,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}