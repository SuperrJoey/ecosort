import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/firestore_service.dart';

class ScanDetailScreen extends StatelessWidget {
  const ScanDetailScreen({super.key, required this.scan});

  final SavedScan scan;

  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _primaryDim = Color(0xFF005C34);
  static const _primaryContainer = Color(0xFF77F8AB);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainer = Color(0xFFE2EBDA);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _tertiary = Color(0xFF874E00);

  IconData _iconForCategory(String category) {
    return switch (category) {
      'Plastic Waste' => Icons.local_drink_rounded,
      'Paper Waste' => Icons.description_rounded,
      'Hazardous Waste' => Icons.warning_amber_rounded,
      'Organic Waste' => Icons.eco_rounded,
      'E-Waste' => Icons.memory_rounded,
      _ => Icons.recycling_rounded,
    };
  }

  Color _accentForCategory(String category) {
    return switch (category) {
      'Plastic Waste' => const Color(0xFF874E00),
      'Paper Waste' => const Color(0xFF575E52),
      'Hazardous Waste' => const Color(0xFFB31B25),
      'Organic Waste' => const Color(0xFF006A3C),
      'E-Waste' => const Color(0xFF4A148C),
      _ => _primary,
    };
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = dt.hour == 0
        ? 12
        : dt.hour > 12
            ? dt.hour - 12
            : dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);
    final accent = _accentForCategory(scan.category);
    final icon = _iconForCategory(scan.category);

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16 * s,
              MediaQuery.paddingOf(context).top + 76 * s,
              16 * s,
              32 * s,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(22 * s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_primary, _primaryDim],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33006A3C),
                        blurRadius: 24,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 72 * s,
                        height: 72 * s,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: Colors.white, size: 34 * s),
                      ),
                      SizedBox(width: 16 * s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CATEGORY',
                              style: GoogleFonts.lexend(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 10.5 * s,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 4 * s),
                            Text(
                              scan.category,
                              style: GoogleFonts.lexend(
                                color: Colors.white,
                                fontSize: 22 * s,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 6 * s),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10 * s,
                                vertical: 4 * s,
                              ),
                              decoration: BoxDecoration(
                                color: _primaryContainer.withValues(
                                  alpha: 0.3,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '+${scan.pointsEarned} pts earned',
                                style: GoogleFonts.lexend(
                                  color: Colors.white,
                                  fontSize: 12 * s,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 18 * s),

                // Info tiles
                _infoTile(
                  s: s,
                  icon: Icons.schedule_rounded,
                  label: 'Scanned at',
                  value: _formatDateTime(scan.scannedAt),
                  accent: _tertiary,
                ),
                SizedBox(height: 10 * s),
                if (scan.city.isNotEmpty) ...[
                  _infoTile(
                    s: s,
                    icon: Icons.location_on_rounded,
                    label: 'City',
                    value: scan.city,
                    accent: _primary,
                  ),
                  SizedBox(height: 10 * s),
                ],
                _infoTile(
                  s: s,
                  icon: scan.correctToday
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  label: 'Disposal status',
                  value: scan.correctToday
                      ? 'Correctly sorted today'
                      : 'Counted as a scan only',
                  accent: scan.correctToday ? _primary : _onSurfaceVariant,
                ),
                SizedBox(height: 10 * s),
                if (scan.confidence > 0)
                  _infoTile(
                    s: s,
                    icon: Icons.analytics_rounded,
                    label: 'Model confidence',
                    value: '${(scan.confidence * 100).toStringAsFixed(0)}%',
                    accent: accent,
                  ),

                SizedBox(height: 18 * s),

                // Instructions card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(18 * s),
                  decoration: BoxDecoration(
                    color: _surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36 * s,
                            height: 36 * s,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.menu_book_rounded,
                              color: accent,
                              size: 20 * s,
                            ),
                          ),
                          SizedBox(width: 10 * s),
                          Text(
                            'Disposal Instructions',
                            style: GoogleFonts.lexend(
                              color: _onSurface,
                              fontSize: 16 * s,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12 * s),
                      Text(
                        scan.instruction.isNotEmpty
                            ? scan.instruction
                            : 'Follow your city guidelines for this waste type.',
                        style: GoogleFonts.plusJakartaSans(
                          color: _onSurfaceVariant,
                          fontSize: 14 * s,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Glass header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  color: const Color(0x99EBF3E3),
                  padding: EdgeInsets.fromLTRB(
                    8 * s,
                    MediaQuery.paddingOf(context).top + 8 * s,
                    16 * s,
                    12 * s,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: _onSurface,
                          size: 22 * s,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Scan Details',
                          style: GoogleFonts.lexend(
                            fontSize: 18 * s,
                            fontWeight: FontWeight.w700,
                            color: _primary,
                          ),
                        ),
                      ),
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

  Widget _infoTile({
    required double s,
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 14 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42 * s,
            height: 42 * s,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 20 * s),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    color: _onSurfaceVariant,
                    fontSize: 11.5 * s,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2 * s),
                Text(
                  value,
                  style: GoogleFonts.lexend(
                    color: _onSurface,
                    fontSize: 14.5 * s,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 6 * s,
            height: 32 * s,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }
}

// Helper widget used by home/schedule/history lists to render a scan row.
class ScanActivityTile extends StatelessWidget {
  const ScanActivityTile({
    super.key,
    required this.scan,
    required this.scale,
    this.onTap,
    this.timeLabel,
  });

  final SavedScan scan;
  final double scale;
  final VoidCallback? onTap;
  final String? timeLabel;

  IconData get _icon {
    return switch (scan.category) {
      'Plastic Waste' => Icons.local_drink_rounded,
      'Paper Waste' => Icons.description_rounded,
      'Hazardous Waste' => Icons.warning_amber_rounded,
      'Organic Waste' => Icons.eco_rounded,
      'E-Waste' => Icons.memory_rounded,
      _ => Icons.recycling_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const primary = Color(0xFF006A3C);

    final content = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12 * scale,
        vertical: 11 * scale,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 46 * scale,
            height: 46 * scale,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xFFDCE6D4),
            ),
            child: Icon(_icon, color: primary, size: 22 * scale),
          ),
          SizedBox(width: 10 * scale),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scan.category,
                  style: GoogleFonts.plusJakartaSans(
                    color: onSurface,
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  timeLabel ?? '',
                  style: GoogleFonts.plusJakartaSans(
                    color: onSurfaceVariant,
                    fontSize: 11.5 * scale,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${scan.pointsEarned}',
                style: GoogleFonts.lexend(
                  color: primary,
                  fontSize: 24 * scale,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'PTS',
                style: GoogleFonts.lexend(
                  color: onSurfaceVariant,
                  fontSize: 8.5 * scale,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(width: 4 * scale),
          Icon(
            Icons.chevron_right_rounded,
            color: onSurfaceVariant,
            size: 20 * scale,
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
