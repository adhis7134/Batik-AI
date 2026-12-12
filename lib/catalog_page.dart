import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'motif_info.dart';
import 'main.dart' show showMotifDetailSheet;
// ════════════════════════════════════════════════════════════════════════════
//  CatalogPage — daftar 15 motif batik lengkap
// ════════════════════════════════════════════════════════════════════════════
class CatalogPage extends StatefulWidget {
  final List<String> labels;

  const CatalogPage({super.key, required this.labels});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  String _query = '';

  List<String> get _filtered => widget.labels
      .where((l) =>
          infoFor(l).nama.toLowerCase().contains(_query.toLowerCase()) ||
          infoFor(l).daerah.toLowerCase().contains(_query.toLowerCase()) ||
          l.contains(_query.toLowerCase()))
      .toList();

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: kKrem50,
      body: CustomScrollView(
        slivers: [
          // ── App bar ───────────────────────────────────────────────────────
          SliverAppBar(
            pinned: true,
            expandedHeight: 140,
            backgroundColor: kCoklat900,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              title: const Text(
                'Katalog Motif Batik',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [kCoklat900, Color(0xFF6D4C41)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  CustomPaint(
                    painter: _CatalogHeaderPainter(
                        color: Colors.white.withValues(alpha: 0.04)),
                  ),
                ],
              ),
            ),
          ),

          // ── Search bar ────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(fontSize: 14, color: kCoklat900),
                decoration: InputDecoration(
                  hintText: 'Cari motif atau daerah asal…',
                  hintStyle: const TextStyle(color: kCoklat300, fontSize: 14),
                  prefixIcon:
                      const Icon(Icons.search_rounded, color: kCoklat300),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded,
                              color: kCoklat300, size: 18),
                          onPressed: () => setState(() => _query = ''),
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kKrem100, width: 1.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kKrem100, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kEmas, width: 1.5),
                  ),
                ),
              ),
            ),
          ),

          // ── Jumlah hasil ──────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                '${filtered.length} motif ditemukan',
                style: const TextStyle(fontSize: 12, color: kCoklat300),
              ),
            ),
          ),

          // ── Grid motif ────────────────────────────────────────────────────
          filtered.isEmpty
              ? const SliverFillRemaining(
                  child: _EmptySearchState(),
                )
              : SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _MotifGridCard(
                        label: filtered[index],
                        onTap: () =>
                            showMotifDetailSheet(context, filtered[index]),
                      ),
                      childCount: filtered.length,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.1,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

// ── Kartu motif di grid katalog ───────────────────────────────────────────
class _MotifGridCard extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MotifGridCard({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final info = infoFor(label);
    final color = kMotifColors[label] ?? kCoklat700;
    final icon = kMotifIcons[label] ?? Icons.texture_rounded;
    final shortName = info.nama
        .replaceFirst('Batik ', '')
        .replaceFirst('Kain ', '');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kKrem100, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: kCoklat500.withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ikon di lingkaran berwarna
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.15),
                    color.withValues(alpha: 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                    color: color.withValues(alpha: 0.25), width: 1.5),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                shortName,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: kCoklat900,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                info.daerah,
                style: const TextStyle(fontSize: 11, color: kCoklat300),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Lihat detail',
                style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty state ────────────────────────────────────────────────────────────
class _EmptySearchState extends StatelessWidget {
  const _EmptySearchState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 56, color: kCoklat200),
          SizedBox(height: 12),
          Text(
            'Motif tidak ditemukan',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: kCoklat500),
          ),
          SizedBox(height: 6),
          Text(
            'Coba kata kunci lain',
            style: TextStyle(fontSize: 13, color: kCoklat300),
          ),
        ],
      ),
    );
  }
}

// ── Painter sederhana untuk header katalog ─────────────────────────────────
class _CatalogHeaderPainter extends CustomPainter {
  final Color color;

  const _CatalogHeaderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const r = 16.0;
    const stepX = r * 2.6;
    const stepY = r * 2.6;

    for (double x = -r; x < size.width + r * 2; x += stepX) {
      for (double y = -r; y < size.height + r * 2; y += stepY) {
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
  bool shouldRepaint(covariant _CatalogHeaderPainter old) =>
      old.color != color;
}
