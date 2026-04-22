import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/mock_city_data.dart';
import '../../services/admin_service.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/municipal_service.dart';
import '../../services/pickup_prefs_service.dart';
import '../../services/report_service.dart';
import '../../widgets/app_page_route.dart';
import '../login_screen.dart';
import 'admin_collection_day_screen.dart';
import 'admin_reports_screen.dart';
import 'policy_editor_screen.dart';

/// Operational control panel for admins. Replaces the consumer home
/// screen for users with the `admin: true` custom claim. Aggregates
/// scan volume from every user, shows upcoming municipal pickups, and
/// exposes shortcuts to the policy editor and reports inbox.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _primaryDark = Color(0xFF004F2A);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainerLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _tertiary = Color(0xFF874E00);
  static const _error = Color(0xFFB31B25);

  AdminOperationalSnapshot? _ops;
  Map<ReportStatus, int> _reportCounts = const {};
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadEverything();
  }

  Future<void> _loadEverything() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        FirestoreService.instance.fetchAdminOperationalSnapshot(),
        ReportService.instance.fetchAllReports(),
      ]);
      if (!mounted) return;
      final snap = results[0] as AdminOperationalSnapshot;
      final reports = results[1] as List<IssueReport>;

      final counts = <ReportStatus, int>{
        for (final s in ReportStatus.values) s: 0,
      };
      for (final r in reports) {
        counts[r.status] = (counts[r.status] ?? 0) + 1;
      }

      setState(() {
        _ops = snap;
        _reportCounts = counts;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out of admin?'),
        content: const Text(
          'You will be returned to the login screen. Your admin role '
          'remains until it is revoked server-side.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (shouldLogout != true) return;

    try {
      await AuthService.instance.signOut();
    } catch (_) {
      // Non-fatal; we'll still route away.
    }
    AdminService.instance.clear();
    PickupPrefsService.instance.reset();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      AppPageRoute(child: const LoginScreen()),
      (route) => false,
    );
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
            onRefresh: _loadEverything,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20 * s,
                MediaQuery.paddingOf(context).top + 80 * s,
                20 * s,
                40 * s + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _heroCard(s),
                SizedBox(height: 16 * s),
                if (_loading)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 60 * s),
                    child: const Center(
                      child: CircularProgressIndicator(color: _primary),
                    ),
                  )
                else if (_errorMessage != null)
                  _errorBanner(s, _errorMessage!)
                else ...[
                  _weekOverviewCard(s),
                  SizedBox(height: 16 * s),
                  _categoryBreakdownCard(s),
                  SizedBox(height: 16 * s),
                  _upcomingPickupsCard(s),
                  SizedBox(height: 16 * s),
                  _reportsSummaryCard(s),
                  SizedBox(height: 16 * s),
                  _quickActionsCard(s),
                ],
              ],
            ),
          ),
          _buildGlassHeader(context, s),
        ],
      ),
    );
  }

  // -------------------------- HERO --------------------------

  Widget _heroCard(double s) {
    final now = DateTime.now();
    final weekdayIndex = (now.weekday - 1).clamp(0, 6);
    final weekday = kWeekdayNames[weekdayIndex];
    final schedule = MunicipalService.instance.weeklyPickupSchedule;
    final todayCategory = schedule[weekday] ?? 'No pickup';
    final todayScansForCategory = _ops?.scansToday(todayCategory) ?? 0;
    final city = MunicipalService.instance.currentCity;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          AppPageRoute(
            child: AdminCollectionDayScreen(
              day: DateTime(now.year, now.month, now.day),
              category: schedule[weekday],
            ),
          ),
        ),
        borderRadius: BorderRadius.circular(28),
        child: Container(
      padding: EdgeInsets.all(20 * s),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primary, _primaryDark],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 10 * s, vertical: 4 * s),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_city_rounded,
                        size: 14 * s, color: Colors.white),
                    SizedBox(width: 4 * s),
                    Text(
                      city,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11 * s,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '$weekday · ${_formatMonthDay(now)}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12 * s,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          SizedBox(height: 18 * s),
          Text(
            "Today's pickup",
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.78),
              letterSpacing: 1.2,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            todayCategory,
            style: GoogleFonts.lexend(
              fontSize: 28 * s,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 10 * s),
          Row(
            children: [
              _heroMetric(
                label: 'Scanned today',
                value: _ops == null
                    ? '--'
                    : '${_ops!.totalScansToday}',
                s: s,
              ),
              SizedBox(width: 12 * s),
              _heroMetric(
                label: '$todayCategory today',
                value: '$todayScansForCategory',
                s: s,
              ),
            ],
          ),
          SizedBox(height: 12 * s),
          Row(
            children: [
              Icon(Icons.local_shipping_rounded,
                  color: Colors.white.withValues(alpha: 0.85),
                  size: 14 * s),
              SizedBox(width: 6 * s),
              Text(
                'Tap to open collection plan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11 * s,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.9),
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Icon(Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.9),
                  size: 16 * s),
            ],
          ),
        ],
      ),
        ),
      ),
    );
  }

  Widget _heroMetric({
    required String label,
    required String value,
    required double s,
  }) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 10 * s),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.lexend(
                fontSize: 22 * s,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10 * s,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.85),
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------- WEEK OVERVIEW --------------------------

  Widget _weekOverviewCard(double s) {
    final ops = _ops!;
    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('This week', s),
          SizedBox(height: 10 * s),
          Row(
            children: [
              _metricTile(
                label: 'Total scans',
                value: '${ops.totalScansThisWeek}',
                icon: Icons.qr_code_scanner_rounded,
                color: _primary,
                s: s,
              ),
              SizedBox(width: 10 * s),
              _metricTile(
                label: 'Active citizens',
                value: '${ops.activeCitizensThisWeek}',
                icon: Icons.people_alt_rounded,
                color: _tertiary,
                s: s,
              ),
            ],
          ),
          SizedBox(height: 10 * s),
          Row(
            children: [
              _metricTile(
                label: 'Est. material',
                value:
                    '${ops.totalEstimatedKgThisWeek.toStringAsFixed(1)} kg',
                icon: Icons.scale_rounded,
                color: _primary,
                s: s,
              ),
              SizedBox(width: 10 * s),
              _metricTile(
                label: 'CO\u2082 saved',
                value:
                    '${ops.totalCo2SavedKgThisWeek.toStringAsFixed(1)} kg',
                icon: Icons.forest_rounded,
                color: _tertiary,
                s: s,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required double s,
  }) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(14 * s),
        decoration: BoxDecoration(
          color: _surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(8 * s),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 18 * s),
            ),
            SizedBox(height: 10 * s),
            Text(
              value,
              style: GoogleFonts.lexend(
                fontSize: 20 * s,
                fontWeight: FontWeight.w800,
                color: _onSurface,
              ),
            ),
            SizedBox(height: 2 * s),
            Text(
              label.toUpperCase(),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10 * s,
                fontWeight: FontWeight.w700,
                color: _onSurfaceVariant,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------- CATEGORY BREAKDOWN --------------------------

  Widget _categoryBreakdownCard(double s) {
    final ops = _ops!;
    final total = ops.totalScansThisWeek;

    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Volume by category (week)', s),
          SizedBox(height: 4 * s),
          Text(
            'Expected pickup load per waste stream, aggregated from '
            'every citizen scan so far this week.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              height: 1.4,
              color: _onSurfaceVariant,
            ),
          ),
          SizedBox(height: 12 * s),
          for (final category in kPickupCategories)
            _categoryRow(category, ops, total, s),
        ],
      ),
    );
  }

  Widget _categoryRow(
    String category,
    AdminOperationalSnapshot ops,
    int total,
    double s,
  ) {
    final week = ops.scansThisWeek(category);
    final today = ops.scansToday(category);
    final fraction = total == 0 ? 0.0 : week / total;
    final color = colorForWasteType(category);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6 * s),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8 * s),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(iconForWasteType(category),
                color: color, size: 18 * s),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13 * s,
                          fontWeight: FontWeight.w700,
                          color: _onSurface,
                        ),
                      ),
                    ),
                    Text(
                      '$week',
                      style: GoogleFonts.lexend(
                        fontSize: 16 * s,
                        fontWeight: FontWeight.w800,
                        color: _onSurface,
                      ),
                    ),
                    SizedBox(width: 4 * s),
                    Text(
                      today > 0 ? '(+$today today)' : '(0 today)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11 * s,
                        fontWeight: FontWeight.w600,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4 * s),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 6 * s,
                    backgroundColor: _surfaceContainerLow,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------- UPCOMING PICKUPS --------------------------

  Widget _upcomingPickupsCard(double s) {
    final schedule = MunicipalService.instance.weeklyPickupSchedule;
    final ops = _ops!;
    final now = DateTime.now();
    final cards = <Widget>[];

    for (var i = 0; i < 7; i++) {
      final date = now.add(Duration(days: i));
      final weekdayIndex = (date.weekday - 1).clamp(0, 6);
      final weekday = kWeekdayNames[weekdayIndex];
      final category = schedule[weekday];
      if (category == null) continue;

      final weekly = ops.scansThisWeek(category);
      final isToday = i == 0;
      final color = colorForWasteType(category);

      cards.add(
        Padding(
          padding: EdgeInsets.only(right: 10 * s),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                AppPageRoute(
                  child: AdminCollectionDayScreen(
                    day: DateTime(date.year, date.month, date.day),
                    category: category,
                  ),
                ),
              ),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 170 * s,
                padding: EdgeInsets.all(14 * s),
                decoration: BoxDecoration(
                  color: isToday
                      ? color.withValues(alpha: 0.12)
                      : _surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isToday ? color : Colors.transparent,
                    width: 1.2,
                  ),
                ),
                child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(iconForWasteType(category),
                      color: color, size: 18 * s),
                  SizedBox(width: 6 * s),
                  Expanded(
                    child: Text(
                      isToday ? 'Today' : weekday,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11 * s,
                        fontWeight: FontWeight.w700,
                        color: _onSurfaceVariant,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10 * s),
              Text(
                category,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.lexend(
                  fontSize: 14 * s,
                  fontWeight: FontWeight.w700,
                  color: _onSurface,
                ),
              ),
              SizedBox(height: 6 * s),
              Text(
                _formatMonthDay(date),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11 * s,
                  fontWeight: FontWeight.w600,
                  color: _onSurfaceVariant,
                ),
              ),
              SizedBox(height: 10 * s),
              Text(
                '$weekly scans logged',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11 * s,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              Text(
                'in this category',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10 * s,
                  color: _onSurfaceVariant,
                ),
              ),
            ],
          ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.fromLTRB(16 * s, 16 * s, 0, 16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(right: 16 * s),
            child: _sectionTitle('Upcoming schedule', s),
          ),
          SizedBox(height: 10 * s),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: cards),
          ),
        ],
      ),
    );
  }

  // -------------------------- REPORTS SUMMARY --------------------------

  Widget _reportsSummaryCard(double s) {
    final pending = _reportCounts[ReportStatus.pending] ?? 0;
    final ack = _reportCounts[ReportStatus.acknowledged] ?? 0;
    final resolved = _reportCounts[ReportStatus.resolved] ?? 0;
    final total = pending + ack + resolved;

    return Material(
      color: _surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          AppPageRoute(child: const AdminReportsScreen()),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: EdgeInsets.all(16 * s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.inbox_rounded, color: _primary, size: 20 * s),
                  SizedBox(width: 8 * s),
                  Text(
                    'Issue reports',
                    style: GoogleFonts.lexend(
                      fontSize: 16 * s,
                      fontWeight: FontWeight.w700,
                      color: _onSurface,
                    ),
                  ),
                  const Spacer(),
                  if (pending > 0)
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 10 * s, vertical: 3 * s),
                      decoration: BoxDecoration(
                        color: _error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$pending new',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11 * s,
                          fontWeight: FontWeight.w700,
                          color: _error,
                        ),
                      ),
                    ),
                  SizedBox(width: 6 * s),
                  Icon(Icons.chevron_right_rounded,
                      color: _onSurfaceVariant, size: 22 * s),
                ],
              ),
              SizedBox(height: 10 * s),
              Text(
                '$total total · $pending pending · $ack acknowledged · '
                '$resolved resolved',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12 * s,
                  color: _onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------- QUICK ACTIONS --------------------------

  Widget _quickActionsCard(double s) {
    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Quick actions', s),
          SizedBox(height: 10 * s),
          _actionRow(
            icon: Icons.local_shipping_rounded,
            title: "Today's collection plan",
            subtitle:
                'Every citizen pickup queued for today, grouped by waste.',
            onTap: () {
              final now = DateTime.now();
              final schedule =
                  MunicipalService.instance.weeklyPickupSchedule;
              final weekdayIndex = (now.weekday - 1).clamp(0, 6);
              final weekday = kWeekdayNames[weekdayIndex];
              Navigator.of(context).push(
                AppPageRoute(
                  child: AdminCollectionDayScreen(
                    day: DateTime(now.year, now.month, now.day),
                    category: schedule[weekday],
                  ),
                ),
              );
            },
            s: s,
          ),
          _divider(s),
          _actionRow(
            icon: Icons.event_note_rounded,
            title: 'Edit municipal policy',
            subtitle:
                'Change the weekly pickup schedule and disposal rules.',
            onTap: () => Navigator.of(context).push(
              AppPageRoute(child: const PolicyEditorScreen()),
            ),
            s: s,
          ),
          _divider(s),
          _actionRow(
            icon: Icons.inbox_rounded,
            title: 'Open reports inbox',
            subtitle: 'Triage citizen-submitted issue reports.',
            onTap: () => Navigator.of(context).push(
              AppPageRoute(child: const AdminReportsScreen()),
            ),
            s: s,
          ),
          _divider(s),
          _actionRow(
            icon: Icons.refresh_rounded,
            title: 'Refresh snapshot',
            subtitle: 'Re-aggregate every user\'s scans.',
            onTap: _loadEverything,
            s: s,
          ),
        ],
      ),
    );
  }

  Widget _actionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required double s,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10 * s),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10 * s),
              decoration: BoxDecoration(
                color: _primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _primary, size: 18 * s),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13 * s,
                      fontWeight: FontWeight.w700,
                      color: _onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11 * s,
                      color: _onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: _onSurfaceVariant, size: 20 * s),
          ],
        ),
      ),
    );
  }

  Widget _divider(double s) => Divider(
        height: 1,
        color: _surfaceContainerLow,
        thickness: 1,
      );

  // -------------------------- MISC --------------------------

  Widget _sectionTitle(String label, double s) {
    return Text(
      label,
      style: GoogleFonts.lexend(
        fontSize: 16 * s,
        fontWeight: FontWeight.w800,
        color: _onSurface,
      ),
    );
  }

  Widget _errorBanner(double s, String message) {
    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded,
                  color: _error, size: 20 * s),
              SizedBox(width: 8 * s),
              Text(
                'Could not load dashboard',
                style: GoogleFonts.lexend(
                  fontSize: 14 * s,
                  fontWeight: FontWeight.w700,
                  color: _error,
                ),
              ),
            ],
          ),
          SizedBox(height: 6 * s),
          Text(
            message,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              color: _onSurfaceVariant,
            ),
          ),
          SizedBox(height: 10 * s),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _loadEverything,
              style: FilledButton.styleFrom(
                backgroundColor: _error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatMonthDay(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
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
              left: 16 * s,
              right: 8 * s,
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8 * s),
                  decoration: BoxDecoration(
                    color: _primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.admin_panel_settings_rounded,
                      color: Colors.white, size: 18 * s),
                ),
                SizedBox(width: 10 * s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'EcoSort · Admin',
                        style: GoogleFonts.lexend(
                          fontSize: 16 * s,
                          fontWeight: FontWeight.w800,
                          color: _primary,
                        ),
                      ),
                      Text(
                        'Operations console',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11 * s,
                          color: _onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _loadEverything,
                  icon: Icon(Icons.refresh_rounded,
                      color: _primary, size: 22 * s),
                ),
                IconButton(
                  tooltip: 'Log out',
                  onPressed: _confirmLogout,
                  icon: Icon(Icons.logout_rounded,
                      color: _error, size: 22 * s),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
