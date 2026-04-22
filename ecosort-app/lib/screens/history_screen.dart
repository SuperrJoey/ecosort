import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/firestore_service.dart';
import '../widgets/app_page_route.dart';
import 'scan_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainer = Color(0xFFE2EBDA);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  bool _loading = true;
  List<SavedScan> _scans = const [];
  String _activeFilter = 'All';

  static const _filters = [
    'All',
    'Plastic Waste',
    'Paper Waste',
    'Organic Waste',
    'E-Waste',
    'Hazardous Waste',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final scans = await FirestoreService.instance.fetchAllScans();
      if (!mounted) return;
      setState(() {
        _scans = scans;
        _loading = false;
      });
    } catch (error) {
      debugPrint('History: failed to load scans: $error');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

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
      'Organic Waste' => _primary,
      'E-Waste' => const Color(0xFF4A148C),
      _ => _primary,
    };
  }

  String _formatScanTime(DateTime scannedAt) {
    final now = DateTime.now();
    final isToday = scannedAt.year == now.year &&
        scannedAt.month == now.month &&
        scannedAt.day == now.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = scannedAt.year == yesterday.year &&
        scannedAt.month == yesterday.month &&
        scannedAt.day == yesterday.day;
    final clock = TimeOfDay.fromDateTime(scannedAt).format(context);
    if (isToday) return 'Today, $clock';
    if (isYesterday) return 'Yesterday, $clock';
    return '${scannedAt.day}/${scannedAt.month}/${scannedAt.year}, $clock';
  }

  String _shortFilterLabel(String category) {
    return switch (category) {
      'All' => 'All',
      'Plastic Waste' => 'Plastic',
      'Paper Waste' => 'Paper',
      'Organic Waste' => 'Organic',
      'E-Waste' => 'E-Waste',
      'Hazardous Waste' => 'Hazardous',
      _ => category,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);
    final filtered = _activeFilter == 'All'
        ? _scans
        : _scans.where((scan) => scan.category == _activeFilter).toList();

    final totalPoints = _scans.fold<int>(
      0,
      (sum, scan) => sum + scan.pointsEarned,
    );
    final correctCount = _scans.where((s) => s.correctToday).length;

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          RefreshIndicator(
            color: _primary,
            onRefresh: _load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16 * s,
                MediaQuery.paddingOf(context).top + 76 * s,
                16 * s,
                24 * s,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _summaryRow(
                    s: s,
                    totalScans: _scans.length,
                    totalPoints: totalPoints,
                    correctCount: correctCount,
                  ),
                  SizedBox(height: 18 * s),
                  Text(
                    'Filter by category',
                    style: GoogleFonts.lexend(
                      color: _onSurface,
                      fontSize: 14 * s,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 10 * s),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filters) ...[
                          _filterChip(s: s, value: f),
                          SizedBox(width: 8 * s),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: 18 * s),
                  Text(
                    'All Scans',
                    style: GoogleFonts.lexend(
                      color: _onSurface,
                      fontSize: 22 * s,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 10 * s),
                  if (_loading)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 32 * s),
                      child: const Center(
                        child: CircularProgressIndicator(color: _primary),
                      ),
                    )
                  else if (filtered.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(20 * s),
                      decoration: BoxDecoration(
                        color: _surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inbox_rounded,
                            color: _onSurfaceVariant,
                            size: 36 * s,
                          ),
                          SizedBox(height: 8 * s),
                          Text(
                            _activeFilter == 'All'
                                ? 'No scans yet. Go scan something!'
                                : 'No scans in this category yet.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              color: _onSurfaceVariant,
                              fontSize: 13 * s,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final scan in filtered) ...[
                      _historyRow(s: s, scan: scan),
                      SizedBox(height: 10 * s),
                    ],
                ],
              ),
            ),
          ),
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
                          'Scan History',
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

  Widget _summaryRow({
    required double s,
    required int totalScans,
    required int totalPoints,
    required int correctCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: _statPill(
            s: s,
            value: '$totalScans',
            label: 'Total scans',
            icon: Icons.insights_rounded,
            accent: _primary,
          ),
        ),
        SizedBox(width: 10 * s),
        Expanded(
          child: _statPill(
            s: s,
            value: '$totalPoints',
            label: 'Points',
            icon: Icons.workspace_premium_rounded,
            accent: const Color(0xFF874E00),
          ),
        ),
        SizedBox(width: 10 * s),
        Expanded(
          child: _statPill(
            s: s,
            value: '$correctCount',
            label: 'Correct',
            icon: Icons.check_circle_rounded,
            accent: _primary,
          ),
        ),
      ],
    );
  }

  Widget _statPill({
    required double s,
    required String value,
    required String label,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 14 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32 * s,
            height: 32 * s,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 18 * s),
          ),
          SizedBox(height: 8 * s),
          Text(
            value,
            style: GoogleFonts.lexend(
              color: _onSurface,
              fontSize: 22 * s,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          SizedBox(height: 2 * s),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              color: _onSurfaceVariant,
              fontSize: 11 * s,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({required double s, required String value}) {
    final active = _activeFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _activeFilter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 8 * s),
        decoration: BoxDecoration(
          color: active ? _primary : _surfaceContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          _shortFilterLabel(value),
          style: GoogleFonts.lexend(
            fontSize: 12.5 * s,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : _onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _historyRow({required double s, required SavedScan scan}) {
    final accent = _accentForCategory(scan.category);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.of(context).push(
            AppPageRoute(child: ScanDetailScreen(scan: scan)),
          );
        },
        child: Container(
          padding: EdgeInsets.all(14 * s),
          decoration: BoxDecoration(
            color: _surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 50 * s,
                height: 50 * s,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _iconForCategory(scan.category),
                  color: accent,
                  size: 24 * s,
                ),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scan.category,
                      style: GoogleFonts.lexend(
                        fontSize: 15 * s,
                        fontWeight: FontWeight.w700,
                        color: _onSurface,
                      ),
                    ),
                    SizedBox(height: 3 * s),
                    Text(
                      _formatScanTime(scan.scannedAt),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5 * s,
                        color: _onSurfaceVariant,
                        fontWeight: FontWeight.w500,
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
                      color: _primary,
                      fontSize: 20 * s,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'PTS',
                    style: GoogleFonts.lexend(
                      color: _onSurfaceVariant,
                      fontSize: 8.5 * s,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              SizedBox(width: 4 * s),
              Icon(
                Icons.chevron_right_rounded,
                color: _onSurfaceVariant,
                size: 20 * s,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
