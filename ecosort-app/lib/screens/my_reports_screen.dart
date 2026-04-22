import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/report_service.dart';
import '../widgets/app_page_route.dart';
import 'report_issue_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _primaryContainer = Color(0xFF77F8AB);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainer = Color(0xFFE2EBDA);
  static const _surfaceContainerLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _tertiary = Color(0xFF874E00);

  late Future<List<IssueReport>> _future;

  @override
  void initState() {
    super.initState();
    _future = ReportService.instance.fetchMyReports();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = ReportService.instance.fetchMyReports();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          RefreshIndicator(
            color: _primary,
            onRefresh: _refresh,
            child: FutureBuilder<List<IssueReport>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return ListView(
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top + 80 * s,
                    ),
                    children: [
                      SizedBox(height: 120 * s),
                      const Center(
                        child: CircularProgressIndicator(color: _primary),
                      ),
                    ],
                  );
                }
                if (snap.hasError) {
                  return _buildErrorState(context, s, snap.error.toString());
                }
                final reports = snap.data ?? const <IssueReport>[];
                if (reports.isEmpty) {
                  return _buildEmptyState(context, s);
                }
                return _buildList(context, s, reports);
              },
            ),
          ),
          _buildGlassHeader(context, s),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await Navigator.of(context).push(
            AppPageRoute(child: const ReportIssueScreen()),
          );
          if (!mounted) return;
          await _refresh();
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'New report',
          style: GoogleFonts.lexend(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildGlassHeader(BuildContext context, double s) {
    final top = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            color: const Color(0x99EBF3E3),
            padding: EdgeInsets.only(
              top: top + 8 * s,
              bottom: 10 * s,
              left: 8 * s,
              right: 8 * s,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: _primary,
                    size: 24 * s,
                  ),
                ),
                Expanded(
                  child: Text(
                    'My Reports',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      fontSize: 20 * s,
                      fontWeight: FontWeight.w700,
                      color: _primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _refresh,
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: _primary,
                    size: 24 * s,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, double s) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 100 * s,
        left: 24 * s,
        right: 24 * s,
        bottom: 120 * s,
      ),
      children: [
        SizedBox(height: 40 * s),
        Center(
          child: Container(
            width: 110 * s,
            height: 110 * s,
            decoration: BoxDecoration(
              color: _primaryContainer.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_rounded,
              size: 56,
              color: _primary,
            ),
          ),
        ),
        SizedBox(height: 20 * s),
        Text(
          'No reports yet',
          textAlign: TextAlign.center,
          style: GoogleFonts.lexend(
            fontSize: 22 * s,
            fontWeight: FontWeight.w800,
            color: _onSurface,
          ),
        ),
        SizedBox(height: 8 * s),
        Text(
          'When you flag an overflowing bin, a missed pickup, or illegal '
          "dumping, we'll track the authority's response here.",
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14 * s,
            color: _onSurfaceVariant,
            height: 1.45,
          ),
        ),
        SizedBox(height: 24 * s),
        SizedBox(
          height: 52 * s,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            onPressed: () async {
              await Navigator.of(context).push(
                AppPageRoute(child: const ReportIssueScreen()),
              );
              if (!mounted) return;
              await _refresh();
            },
            child: Text(
              'File your first report',
              style: GoogleFonts.lexend(
                fontSize: 15 * s,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, double s, String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 120 * s,
        left: 24 * s,
        right: 24 * s,
      ),
      children: [
        Icon(Icons.cloud_off_rounded, size: 56 * s, color: _onSurfaceVariant),
        SizedBox(height: 12 * s),
        Text(
          "Couldn't load your reports",
          textAlign: TextAlign.center,
          style: GoogleFonts.lexend(
            fontSize: 18 * s,
            fontWeight: FontWeight.w700,
            color: _onSurface,
          ),
        ),
        SizedBox(height: 6 * s),
        Text(
          'Pull down to retry.',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13 * s,
            color: _onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildList(
    BuildContext context,
    double s,
    List<IssueReport> reports,
  ) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 80 * s,
        left: 16 * s,
        right: 16 * s,
        bottom: 120 * s,
      ),
      itemCount: reports.length,
      separatorBuilder: (_, _) => SizedBox(height: 12 * s),
      itemBuilder: (context, i) => _buildReportCard(reports[i], s),
    );
  }

  Widget _buildReportCard(IssueReport report, double s) {
    final statusColor = _colorForStatus(report.status);
    final typeIcon = _iconForType(report.type);

    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _surfaceContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10 * s),
                decoration: BoxDecoration(
                  color: _primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(typeIcon, size: 22 * s, color: _primary),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.type.displayLabel,
                      style: GoogleFonts.lexend(
                        fontSize: 15 * s,
                        fontWeight: FontWeight.w700,
                        color: _onSurface,
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      _formatDateTime(report.reportedAt),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12 * s,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * s,
                  vertical: 5 * s,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  report.status.displayLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11 * s,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12 * s),
          Text(
            report.description,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13 * s,
              height: 1.4,
              color: _onSurface,
            ),
          ),
          if (report.locationNote != null || report.category != null) ...[
            SizedBox(height: 12 * s),
            Wrap(
              spacing: 8 * s,
              runSpacing: 6 * s,
              children: [
                if (report.locationNote != null)
                  _metaChip(
                    icon: Icons.place_outlined,
                    label: report.locationNote!,
                    s: s,
                  ),
                if (report.category != null)
                  _metaChip(
                    icon: Icons.category_outlined,
                    label: report.category!,
                    s: s,
                  ),
                _metaChip(
                  icon: Icons.location_city_rounded,
                  label: report.city,
                  s: s,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _metaChip({
    required IconData icon,
    required String label,
    required double s,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 5 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLow,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13 * s, color: _onSurfaceVariant),
          SizedBox(width: 5 * s),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11 * s,
              fontWeight: FontWeight.w600,
              color: _onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Color _colorForStatus(ReportStatus status) {
    return switch (status) {
      ReportStatus.pending => _tertiary,
      ReportStatus.acknowledged => _primary,
      ReportStatus.resolved => const Color(0xFF1E7A34),
    };
  }

  IconData _iconForType(IssueType type) {
    return switch (type) {
      IssueType.illegalDumping => Icons.block_rounded,
      IssueType.missedPickup => Icons.local_shipping_rounded,
      IssueType.overflowingBin => Icons.delete_sweep_rounded,
      IssueType.hazardousSpill => Icons.warning_amber_rounded,
      IssueType.other => Icons.report_problem_rounded,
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
}
