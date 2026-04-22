import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/mock_city_data.dart';
import '../services/firestore_service.dart';
import '../services/inbox_service.dart';
import '../widgets/app_page_route.dart';
import '../widgets/eco_bottom_nav.dart';
import 'community_screen.dart';
import 'daily_challenge_screen.dart';
import 'history_screen.dart';
import 'inbox_screen.dart';
import 'pickup_schedule_screen.dart';
import 'profile_screen.dart';
import 'report_issue_screen.dart';
import 'rewards_screen.dart';
import 'scan_detail_screen.dart';
import 'scan_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _totalScans = 0;
  int _points = 0;
  int _streak = 0;
  int _correctDisposalsThisWeek = 0;
  double _co2SavedKg = 0;
  double _treesEquivalent = 0;
  NextBadge _nextBadge = const NextBadge(
    name: 'Eco Sprout',
    currentPoints: 0,
    targetPoints: 100,
  );
  List<SavedScan> _recentScans = const [];
  bool _welcomeDismissed = false;
  bool _snapshotLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadDashboardSnapshot();
  }

  List<String> _buildBadges() {
    final badges = <String>[];
    if (_correctDisposalsThisWeek > 0) badges.add('Perfect Sorter');
    if (_streak >= 5) badges.add('Consistency King');
    if (_totalScans >= 50) badges.add('Eco Expert');
    if (badges.isEmpty) badges.add('Eco Beginner');
    return badges;
  }

  Future<void> _loadDashboardSnapshot() async {
    // Keep the inbox badge fresh whenever we refresh the home surface.
    unawaited(InboxService.instance.refreshUnreadCount());
    try {
      final snapshot =
          await FirestoreService.instance.fetchDashboardSnapshot();
      if (!mounted) return;
      setState(() {
        _totalScans = snapshot.totalScans;
        _points = snapshot.totalPoints;
        _streak = snapshot.streak;
        _correctDisposalsThisWeek = snapshot.correctDisposalsThisWeek;
        _co2SavedKg = snapshot.co2SavedKg;
        _treesEquivalent = snapshot.treesEquivalent;
        _nextBadge = snapshot.nextBadge;
        _recentScans = snapshot.recentScans;
        _snapshotLoaded = true;
      });
    } catch (error) {
      debugPrint('Home: failed to load dashboard snapshot: $error');
      if (!mounted) return;
      setState(() => _snapshotLoaded = true);
    }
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

  Future<void> _launchScan() async {
    await Navigator.of(context).push<Map<String, dynamic>>(
      AppPageRoute(child: const ScanScreen(city: currentCity)),
    );
    if (!mounted) return;
    await _loadDashboardSnapshot();
  }

  Future<void> _openScanDetail(SavedScan scan) async {
    await Navigator.of(context).push(
      AppPageRoute(child: ScanDetailScreen(scan: scan)),
    );
  }

  Future<void> _openInbox() async {
    await Navigator.of(context).push(
      AppPageRoute(child: const InboxScreen()),
    );
    if (!mounted) return;
    await InboxService.instance.refreshUnreadCount();
  }

  String _formatKg(double value) {
    if (value >= 100) return value.toStringAsFixed(0);
    if (value >= 10) return value.toStringAsFixed(1);
    return value.toStringAsFixed(2);
  }

  String _formatTrees(double value) {
    if (value >= 10) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);
    const background = Color(0xFFF2F9EA);
    const primary = Color(0xFF006A3C);
    const primaryDim = Color(0xFF005C34);
    const primaryContainer = Color(0xFF77F8AB);
    const surfaceContainerLow = Color(0xFFEBF3E3);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const surfaceContainerHigh = Color(0xFFDCE6D4);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const tertiaryContainer = Color(0xFFFF9800);
    const secondary = Color(0xFF72554B);

    final nextBadgeProgress = _nextBadge.progress;
    final nextBadgePointsToGo = _nextBadge.pointsToGo;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          RefreshIndicator(
            color: primary,
            onRefresh: _loadDashboardSnapshot,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16 * s,
                92 * s,
                16 * s,
                116 * s + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_snapshotLoaded &&
                      !_welcomeDismissed &&
                      _totalScans == 0) ...[
                    _WelcomeBubble(
                      s: s,
                      onDismiss: () =>
                          setState(() => _welcomeDismissed = true),
                      onStartScan: _launchScan,
                    ),
                    SizedBox(height: 16 * s),
                  ],
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(18 * s),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [primary, primaryDim],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33006A3C),
                          blurRadius: 24,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -62,
                          bottom: -70,
                          child: Container(
                            width: 168,
                            height: 168,
                            decoration: const BoxDecoration(
                              color: Color(0x3377F8AB),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL IMPACT SAVED',
                              style: GoogleFonts.lexend(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 10.5 * s,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${_formatKg(_co2SavedKg)}kg',
                                  style: GoogleFonts.lexend(
                                    color: Colors.white,
                                    fontSize: 44 * s,
                                    height: 0.95,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(width: 5 * s),
                                Padding(
                                  padding: EdgeInsets.only(bottom: 7 * s),
                                  child: Text(
                                    'CO2 Saved',
                                    style: GoogleFonts.lexend(
                                      color: const Color(0xFFCBFFD8),
                                      fontSize: 19 * s,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16 * s),
                            GestureDetector(
                              onTap: () async {
                                await Navigator.of(context).push(
                                  AppPageRoute(child: const CommunityScreen()),
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12 * s,
                                  vertical: 10 * s,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38 * s,
                                      height: 38 * s,
                                      decoration: const BoxDecoration(
                                        color: tertiaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.park_rounded,
                                        size: 20 * s,
                                        color: const Color(0xFF4A2800),
                                      ),
                                    ),
                                    SizedBox(width: 10 * s),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Equivalent to',
                                          style: GoogleFonts.plusJakartaSans(
                                            color: Colors.white.withValues(
                                              alpha: 0.78,
                                            ),
                                            fontSize: 11 * s,
                                          ),
                                        ),
                                        Text(
                                          '${_formatTrees(_treesEquivalent)} New Trees',
                                          style: GoogleFonts.lexend(
                                            color: Colors.white,
                                            fontSize: 17 * s,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20 * s,
                                      color: Colors.white.withValues(
                                        alpha: 0.65,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 18 * s),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _launchScan,
                          child: Container(
                            height: 150 * s,
                            padding: EdgeInsets.all(16 * s),
                            decoration: BoxDecoration(
                              color: surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 52 * s,
                                      height: 52 * s,
                                      decoration: const BoxDecoration(
                                        color: Color(0x4D77F8AB),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.qr_code_scanner_rounded,
                                        color: primary,
                                        size: 26 * s,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10 * s,
                                        vertical: 4 * s,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0x33FF9800),
                                        borderRadius:
                                            BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        '+10 PTS',
                                        style: GoogleFonts.lexend(
                                          color: tertiary,
                                          fontSize: 10 * s,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  'Scan Waste',
                                  style: GoogleFonts.lexend(
                                    color: onSurface,
                                    fontSize: 25 * s,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 3 * s),
                                Text(
                                  'Identify items for recycling',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: onSurfaceVariant,
                                    fontSize: 13 * s,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12 * s),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              AppPageRoute(
                                child: const DailyChallengeScreen(),
                              ),
                            );
                          },
                          child: _SmallActionCard(
                            icon: Icons.auto_awesome_rounded,
                            iconColor: tertiary,
                            title: 'Daily\nChallenge',
                            subtitle: 'Plastic-free lunch run',
                            backgroundColor: surfaceContainerLow,
                            scale: s,
                          ),
                        ),
                      ),
                      SizedBox(width: 12 * s),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              AppPageRoute(child: const CommunityScreen()),
                            );
                          },
                          child: _SmallActionCard(
                            icon: Icons.analytics_rounded,
                            iconColor: secondary,
                            title: 'My Impact',
                            subtitle: 'View detailed stats',
                            backgroundColor: surfaceContainerLow,
                            scale: s,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12 * s),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        AppPageRoute(child: const ReportIssueScreen()),
                      );
                    },
                    child: Container(
                      padding: EdgeInsets.all(16 * s),
                      decoration: BoxDecoration(
                        color: surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: primaryContainer.withValues(alpha: 0.6),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(12 * s),
                            decoration: BoxDecoration(
                              color: primaryContainer.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.campaign_rounded,
                              color: primary,
                              size: 22 * s,
                            ),
                          ),
                          SizedBox(width: 14 * s),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Report an Issue',
                                  style: GoogleFonts.lexend(
                                    color: onSurface,
                                    fontSize: 17 * s,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 2 * s),
                                Text(
                                  'Missed pickup, overflowing bin, illegal dumping',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: onSurfaceVariant,
                                    fontSize: 12 * s,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: onSurfaceVariant,
                            size: 22 * s,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 18 * s),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      children: [
                        Text(
                          'Recent Activity',
                          style: GoogleFonts.lexend(
                            color: onSurface,
                            fontSize: 28 * s,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () async {
                            await Navigator.of(context).push(
                              AppPageRoute(child: const HistoryScreen()),
                            );
                            if (!mounted) return;
                            await _loadDashboardSnapshot();
                          },
                          child: Text(
                            'See All',
                            style: GoogleFonts.lexend(
                              color: primary,
                              fontSize: 15 * s,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10 * s),
                  if (_recentScans.isEmpty)
                    Container(
                      padding: EdgeInsets.all(16 * s),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'No scans yet. Complete a scan to see activity here.',
                        style: GoogleFonts.plusJakartaSans(
                          color: onSurfaceVariant,
                          fontSize: 13 * s,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else ...[
                    for (final scan in _recentScans) ...[
                      _ActivityTile(
                        title: scan.category,
                        time: _formatScanTime(scan.scannedAt),
                        points: '+${scan.pointsEarned}',
                        pointsColor: primary,
                        scale: s,
                        onTap: () => _openScanDetail(scan),
                        leading: Container(
                          width: 46 * s,
                          height: 46 * s,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: const Color(0xFFDCE6D4),
                          ),
                          child: Icon(
                            _iconForCategory(scan.category),
                            color: primary,
                            size: 22 * s,
                          ),
                        ),
                      ),
                      SizedBox(height: 9 * s),
                    ],
                  ],
                  SizedBox(height: 16 * s),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0x66FFFFFF),
                          border: Border.all(color: const Color(0x33FFFFFF)),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: EdgeInsets.all(16 * s),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Next Reward',
                                      style: GoogleFonts.lexend(
                                        color: onSurface,
                                        fontSize: 25 * s,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 2 * s),
                                    Text(
                                      nextBadgePointsToGo > 0
                                          ? '$nextBadgePointsToGo pts until ${_nextBadge.name} Badge'
                                          : 'Max ${_nextBadge.name} tier reached!',
                                      style: GoogleFonts.plusJakartaSans(
                                        color: onSurfaceVariant,
                                        fontSize: 13 * s,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                Container(
                                  width: 46 * s,
                                  height: 46 * s,
                                  decoration: BoxDecoration(
                                    color: surfaceContainerLowest,
                                    shape: BoxShape.circle,
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x19000000),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.workspace_premium_rounded,
                                    color: tertiary,
                                    size: 21 * s,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 14 * s),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                height: 8 * s,
                                color: surfaceContainerHigh,
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: nextBadgeProgress,
                                  child: const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Color(0xFF874E00),
                                          Color(0xFFFF9800),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  color: const Color(0x99EBF3E3),
                  padding:
                      EdgeInsets.fromLTRB(16 * s, 42 * s, 16 * s, 12 * s),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            AppPageRoute(
                              child: ProfileScreen(
                                totalScans: _totalScans,
                                points: _points,
                                city: currentCity,
                                streak: _streak,
                                correctDisposalsThisWeek:
                                    _correctDisposalsThisWeek,
                                badges: _buildBadges(),
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 36 * s,
                              height: 36 * s,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: primaryContainer,
                                  width: 2,
                                ),
                                image: const DecorationImage(
                                  image: NetworkImage(
                                    'https://lh3.googleusercontent.com/aida-public/AB6AXuCwZW762GaISibFyaHDKTi6u1XK2u9KZubRLIcuuvvyblu45Qz9-jheCO-4SfOm_pOEyQYkIPNtd5a3Wsd9SAw8OeU9idXdaGLzQUOqWOVEiJuh9_ar7i4utjUHZc7srccClQCXrRW8e80DiDQChp1yD3iFNM7WmXqjWpLB8V6L4Uegh_WoPR1jwiwTfY-r5I_T5BKcm55MfJsnGjq_gH6JVCfXg42xvCZpT1RU_Eugd0S_F5TwHu5KqmMC5IexJk313BM6PTgK3fJS',
                                  ),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            SizedBox(width: 8 * s),
                            Text(
                              'EcoSort',
                              style: GoogleFonts.lexend(
                                color: const Color(0xFF006A3C),
                                fontSize: 22 * s,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12 * s,
                          vertical: 6 * s,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x6677F8AB),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.workspace_premium_rounded,
                              color: primary,
                              size: 15 * s,
                            ),
                            SizedBox(width: 5 * s),
                            Text(
                              '${_points.toString().replaceAllMapped(RegExp(r"(\d)(?=(\d{3})+$)"), (m) => "${m[1]},")} pts',
                              style: GoogleFonts.lexend(
                                color: const Color(0xFF006A3C),
                                fontSize: 15 * s,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 6 * s),
                      ListenableBuilder(
                        listenable: InboxService.instance,
                        builder: (context, _) {
                          final unread = InboxService.instance.unreadCount;
                          return GestureDetector(
                            onTap: _openInbox,
                            child: Container(
                              width: 36 * s,
                              height: 36 * s,
                              decoration: BoxDecoration(
                                color: const Color(0x6677F8AB),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Icon(
                                    unread > 0
                                        ? Icons.notifications_active_rounded
                                        : Icons.notifications_none_rounded,
                                    color: primary,
                                    size: 18 * s,
                                  ),
                                  if (unread > 0)
                                    Positioned(
                                      right: -2 * s,
                                      top: -2 * s,
                                      child: Container(
                                        constraints: BoxConstraints(
                                          minWidth: 16 * s,
                                          minHeight: 16 * s,
                                        ),
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 4 * s),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFB31B25),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                              color: const Color(0xFFE7F7D6),
                                              width: 1.2),
                                        ),
                                        child: Center(
                                          child: Text(
                                            unread > 9 ? '9+' : '$unread',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 9 * s,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: EcoBottomNav(
              scale: s,
              activeLabel: 'HOME',
              onHome: () {},
              onSchedule: () async {
                await Navigator.of(context).push(
                  AppPageRoute(child: const PickupScheduleScreen()),
                );
                if (!mounted) return;
                await _loadDashboardSnapshot();
              },
              onScan: _launchScan,
              onRewards: () {
                Navigator.of(
                  context,
                ).push(AppPageRoute(child: const RewardsScreen()));
              },
              onProfile: () {
                Navigator.of(context).push(
                  AppPageRoute(
                    child: ProfileScreen(
                      totalScans: _totalScans,
                      points: _points,
                      city: currentCity,
                      streak: _streak,
                      correctDisposalsThisWeek: _correctDisposalsThisWeek,
                      badges: _buildBadges(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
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
}

class _SmallActionCard extends StatelessWidget {
  const _SmallActionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    this.scale = 1,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color backgroundColor;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118 * scale,
      padding: EdgeInsets.all(14 * scale),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20 * scale),
          const Spacer(),
          Text(
            title,
            style: GoogleFonts.lexend(
              color: const Color(0xFF2A3127),
              fontSize: 22 * scale,
              fontWeight: FontWeight.w700,
              height: 0.95,
            ),
          ),
          SizedBox(height: 2 * scale),
          Text(
            subtitle,
            style: GoogleFonts.plusJakartaSans(
              color: const Color(0xFF575E52),
              fontSize: 12 * scale,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.title,
    required this.time,
    required this.points,
    required this.pointsColor,
    this.imageUrl,
    this.leading,
    this.onTap,
    this.scale = 1,
  });

  final String title;
  final String time;
  final String points;
  final Color pointsColor;
  final String? imageUrl;
  final Widget? leading;
  final VoidCallback? onTap;
  final double scale;

  @override
  Widget build(BuildContext context) {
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
          leading ??
              Container(
                width: 46 * scale,
                height: 46 * scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFDCE6D4),
                  image: imageUrl == null
                      ? null
                      : DecorationImage(
                          image: NetworkImage(imageUrl!),
                          fit: BoxFit.cover,
                        ),
                ),
              ),
          SizedBox(width: 10 * scale),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF2A3127),
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  time,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF575E52),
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
                points,
                style: GoogleFonts.lexend(
                  color: pointsColor,
                  fontSize: 24 * scale,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'PTS',
                style: GoogleFonts.lexend(
                  color: const Color(0xFF575E52),
                  fontSize: 8.5 * scale,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (onTap != null) ...[
            SizedBox(width: 4 * scale),
            Icon(
              Icons.chevron_right_rounded,
              color: const Color(0xFF575E52),
              size: 20 * scale,
            ),
          ],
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

class _WelcomeBubble extends StatelessWidget {
  const _WelcomeBubble({
    required this.s,
    required this.onDismiss,
    required this.onStartScan,
  });

  final double s;
  final VoidCallback onDismiss;
  final VoidCallback onStartScan;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF006A3C);
    const primaryContainer = Color(0xFF77F8AB);
    const tertiary = Color(0xFF874E00);
    const tertiaryContainer = Color(0xFFFF9800);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);

    final tips = <(IconData, String, String)>[
      (
        Icons.qr_code_scanner_rounded,
        'Scan an item',
        'Open the scanner and point at any waste item.',
      ),
      (
        Icons.recycling_rounded,
        'Sort it right',
        'Follow the disposal tip to match your pickup day.',
      ),
      (
        Icons.workspace_premium_rounded,
        'Earn Bloom Points',
        'Every correct scan stacks up real CO₂ saved + rewards.',
      ),
    ];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF6E5), Color(0xFFE6F7EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: primary.withValues(alpha: 0.15),
          width: 0.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A006A3C),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(18 * s, 16 * s, 10 * s, 18 * s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40 * s,
                height: 40 * s,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [tertiary, tertiaryContainer],
                  ),
                ),
                child: Icon(
                  Icons.waving_hand_rounded,
                  color: Colors.white,
                  size: 22 * s,
                ),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8 * s,
                        vertical: 3 * s,
                      ),
                      decoration: BoxDecoration(
                        color: tertiaryContainer.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'FIRST TIME HERE?',
                        style: GoogleFonts.lexend(
                          color: tertiary,
                          fontSize: 9.5 * s,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(height: 6 * s),
                    Text(
                      'Welcome to EcoSort!',
                      style: GoogleFonts.lexend(
                        fontSize: 18 * s,
                        fontWeight: FontWeight.w800,
                        color: onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDismiss,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.all(6 * s),
                  child: Container(
                    width: 28 * s,
                    height: 28 * s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16 * s,
                      color: onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10 * s),
          Padding(
            padding: EdgeInsets.only(right: 8 * s),
            child: Text(
              'Here\'s a quick 3-step guide so you can start saving CO₂ from your very first scan.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5 * s,
                color: onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
          SizedBox(height: 14 * s),
          for (var i = 0; i < tips.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32 * s,
                  height: 32 * s,
                  margin: EdgeInsets.only(top: 2 * s),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(tips[i].$1, color: primary, size: 17 * s),
                ),
                SizedBox(width: 10 * s),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: 8 * s),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${tips[i].$2}',
                          style: GoogleFonts.lexend(
                            fontSize: 13 * s,
                            fontWeight: FontWeight.w700,
                            color: onSurface,
                          ),
                        ),
                        SizedBox(height: 2 * s),
                        Text(
                          tips[i].$3,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5 * s,
                            color: onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (i != tips.length - 1) SizedBox(height: 10 * s),
          ],
          SizedBox(height: 14 * s),
          Padding(
            padding: EdgeInsets.only(right: 8 * s),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      onDismiss();
                      onStartScan();
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 12 * s),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [primary, primaryContainer],
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'Start my first scan',
                          style: GoogleFonts.lexend(
                            color: const Color(0xFF004827),
                            fontSize: 13 * s,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10 * s),
                GestureDetector(
                  onTap: onDismiss,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14 * s,
                      vertical: 12 * s,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    child: Text(
                      'Maybe later',
                      style: GoogleFonts.lexend(
                        color: onSurfaceVariant,
                        fontSize: 13 * s,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
