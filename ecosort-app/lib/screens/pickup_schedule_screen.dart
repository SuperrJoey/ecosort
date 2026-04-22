import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/mock_city_data.dart';
import '../services/firestore_service.dart';
import '../services/pickup_prefs_service.dart';
import '../widgets/app_page_route.dart';
import '../widgets/eco_bottom_nav.dart';
import 'my_pickups_screen.dart';
import 'profile_screen.dart';
import 'rewards_screen.dart';
import 'scan_detail_screen.dart';
import 'scan_screen.dart';

class PickupScheduleScreen extends StatefulWidget {
  const PickupScheduleScreen({super.key});

  @override
  State<PickupScheduleScreen> createState() => _PickupScheduleScreenState();
}

class _PickupScheduleScreenState extends State<PickupScheduleScreen> {
  List<SavedScan> _recentScans = const [];

  @override
  void initState() {
    super.initState();
    _loadRecentScans();
    _ensurePrefsLoaded();
    PickupPrefsService.instance.addListener(_onPrefsChanged);
  }

  @override
  void dispose() {
    PickupPrefsService.instance.removeListener(_onPrefsChanged);
    super.dispose();
  }

  Future<void> _ensurePrefsLoaded() async {
    if (!PickupPrefsService.instance.isInitialized) {
      await PickupPrefsService.instance.load();
      if (mounted) setState(() {});
    }
  }

  void _onPrefsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadRecentScans() async {
    try {
      final snapshot = await FirestoreService.instance.fetchDashboardSnapshot();
      if (!mounted) return;
      setState(() {
        _recentScans = snapshot.recentScans;
      });
    } catch (_) {
      // Ignore errors and keep UI usable with empty state.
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

  String _tagForCategory(String category) {
    return switch (category) {
      'Plastic Waste' => 'Plastic',
      'Paper Waste' => 'Paper',
      'Hazardous Waste' => 'Hazardous',
      'Organic Waste' => 'Organic',
      'E-Waste' => 'E-Waste',
      _ => category,
    };
  }

  Color _tagColorForCategory(String category) {
    return switch (category) {
      'Plastic Waste' => const Color(0xFF874E00),
      'Paper Waste' => const Color(0xFF575E52),
      'Hazardous Waste' => const Color(0xFFB31B25),
      'Organic Waste' => const Color(0xFF72554B),
      'E-Waste' => const Color(0xFF4A148C),
      _ => const Color(0xFF575E52),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    const background = Color(0xFFF2F9EA);
    const primary = Color(0xFF006A3C);
    const primaryDim = Color(0xFF005C34);
    const primaryContainer = Color(0xFF77F8AB);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const surfaceContainerHigh = Color(0xFFDCE6D4);
    const surfaceContainer = Color(0xFFE2EBDA);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);

    final now = DateTime.now();

    final nextPickup = PickupPrefsService.instance.nextRelevantPickup(
      weeklyPickupSchedule,
      from: now,
    );
    final countdown = nextPickup?.countdownFrom(now) ?? Duration.zero;
    final cDays = nextPickup == null ? 0 : countdown.inDays;
    final cHours = nextPickup == null ? 0 : countdown.inHours % 24;
    final hasUpcoming = nextPickup != null;

    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const weekdayFull = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const weekdayAbbrev = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    final pickupLabel = nextPickup == null
        ? 'No upcoming pickup for your categories'
        : 'Coming ${nextPickup.weekdayName}, '
            '${monthNames[nextPickup.pickupAt.month - 1]} '
            '${nextPickup.pickupAt.day} '
            '(${nextPickup.category})';

    final monday = now.subtract(Duration(days: now.weekday - 1));
    final dayCards = List.generate(6, (i) {
      final date = monday.add(Duration(days: i));
      final dayName = weekdayFull[date.weekday - 1];
      final waste = weeklyPickupSchedule[dayName] ?? 'No pickup';
      final isToday = date.day == now.day &&
          date.month == now.month &&
          date.year == now.year;
      final isNextPickup = nextPickup != null &&
          date.day == nextPickup.pickupAt.day &&
          date.month == nextPickup.pickupAt.month &&
          date.year == nextPickup.pickupAt.year &&
          !isToday;
      return (
        abbrev: weekdayAbbrev[i],
        dateNum: date.day,
        isToday: isToday,
        isNextPickup: isNextPickup,
        wasteType: waste,
      );
    });

    final history = _recentScans;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          // ── Scrollable content ──
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16 * s,
              MediaQuery.paddingOf(context).top + 84 * s,
              16 * s,
              116 * s + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Hero Countdown Card ──
                ClipRRect(
                  borderRadius: BorderRadius.circular(24 * s),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24 * s),
                      gradient: const LinearGradient(
                        colors: [primary, primaryDim],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -30 * s,
                          right: -30 * s,
                          child: Container(
                            width: 130 * s,
                            height: 130 * s,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primaryContainer.withValues(alpha: 0.20),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.all(22 * s),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NEXT PICKUP',
                                style: GoogleFonts.lexend(
                                  fontSize: 11 * s,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.80),
                                  letterSpacing: 2.0,
                                ),
                              ),
                              SizedBox(height: 14 * s),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    cDays.toString().padLeft(2, '0'),
                                    style: GoogleFonts.lexend(
                                      fontSize: 44 * s,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.0,
                                    ),
                                  ),
                                  SizedBox(width: 5 * s),
                                  Padding(
                                    padding: EdgeInsets.only(bottom: 6 * s),
                                    child: Text(
                                      'days',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14 * s,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white.withValues(
                                          alpha: 0.80,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 18 * s),
                                  Text(
                                    cHours.toString().padLeft(2, '0'),
                                    style: GoogleFonts.lexend(
                                      fontSize: 44 * s,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      height: 1.0,
                                    ),
                                  ),
                                  SizedBox(width: 5 * s),
                                  Padding(
                                    padding: EdgeInsets.only(bottom: 6 * s),
                                    child: Text(
                                      'hrs',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14 * s,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white.withValues(
                                          alpha: 0.80,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 18 * s),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(40 * s),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 8,
                                    sigmaY: 8,
                                  ),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14 * s,
                                      vertical: 8 * s,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        40 * s,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.recycling_rounded,
                                          color: primaryContainer,
                                          size: 16 * s,
                                        ),
                                        SizedBox(width: 8 * s),
                                        Flexible(
                                          child: Text(
                                            hasUpcoming
                                                ? '$pickupLabel • 8:30 AM'
                                                : pickupLabel,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12 * s,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white.withValues(
                                                alpha: 0.90,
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
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 26 * s),

                // ── Weekly Schedule Header ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Weekly Schedule',
                      style: GoogleFonts.lexend(
                        fontSize: 17 * s,
                        fontWeight: FontWeight.w700,
                        color: onSurface,
                      ),
                    ),
                    Text(
                      'View Calendar',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13 * s,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 14 * s),

                // ── Day Cards (horizontal scroll) ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [
                      for (final card in dayCards) _DayCard(s: s, data: card),
                    ],
                  ),
                ),

                SizedBox(height: 26 * s),

                // ── Recent Scans Header + Toggle ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Scans',
                      style: GoogleFonts.lexend(
                        fontSize: 17 * s,
                        fontWeight: FontWeight.w700,
                        color: onSurface,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: surfaceContainer,
                        borderRadius: BorderRadius.circular(24 * s),
                      ),
                      padding: EdgeInsets.all(3 * s),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14 * s,
                              vertical: 6 * s,
                            ),
                            decoration: BoxDecoration(
                              color: primary,
                              borderRadius: BorderRadius.circular(20 * s),
                            ),
                            child: Text(
                              'All',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12 * s,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14 * s,
                              vertical: 6 * s,
                            ),
                            child: Text(
                              'Plastic',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12 * s,
                                fontWeight: FontWeight.w600,
                                color: onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 14 * s),

                // ── History List ──
                if (history.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14 * s),
                    decoration: BoxDecoration(
                      color: surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20 * s),
                    ),
                    child: Text(
                      'No recent scans yet. Scan an item to see it here.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12 * s,
                        color: onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  for (final scan in history) ...[
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20 * s),
                        onTap: () {
                          Navigator.of(context).push(
                            AppPageRoute(
                              child: ScanDetailScreen(scan: scan),
                            ),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.all(14 * s),
                          decoration: BoxDecoration(
                            color: surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(20 * s),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52 * s,
                                height: 52 * s,
                                decoration: BoxDecoration(
                                  color: surfaceContainer,
                                  borderRadius: BorderRadius.circular(12 * s),
                                ),
                                child: Icon(
                                  _iconForCategory(scan.category),
                                  color: onSurfaceVariant,
                                  size: 24 * s,
                                ),
                              ),
                              SizedBox(width: 12 * s),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            scan.category,
                                            style: GoogleFonts.lexend(
                                              fontSize: 14 * s,
                                              fontWeight: FontWeight.w700,
                                              color: onSurface,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '+${scan.pointsEarned}',
                                          style: GoogleFonts.lexend(
                                            fontSize: 14 * s,
                                            fontWeight: FontWeight.w700,
                                            color: primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 5 * s),
                                    Row(
                                      children: [
                                        Text(
                                          _formatScanTime(scan.scannedAt),
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11 * s,
                                            color: onSurfaceVariant,
                                          ),
                                        ),
                                        SizedBox(width: 8 * s),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8 * s,
                                            vertical: 3 * s,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _tagColorForCategory(
                                              scan.category,
                                            ).withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(8 * s),
                                          ),
                                          child: Text(
                                            _tagForCategory(scan.category),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10 * s,
                                              fontWeight: FontWeight.w600,
                                              color: _tagColorForCategory(
                                                scan.category,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: onSurfaceVariant,
                                size: 20 * s,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 10 * s),
                  ],
              ],
            ),
          ),

          // ── Glass Header ──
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
                    12 * s,
                    12 * s,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: onSurface,
                          size: 22 * s,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'EcoSort',
                          style: GoogleFonts.lexend(
                            fontSize: 18 * s,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'My pickups',
                        onPressed: () => Navigator.of(context).push(
                          AppPageRoute(child: const MyPickupsScreen()),
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: surfaceContainerHigh,
                          shape: const CircleBorder(),
                        ),
                        icon: Icon(
                          Icons.local_shipping_rounded,
                          color: primary,
                          size: 20 * s,
                        ),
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
              activeLabel: 'SCHEDULE',
              onHome: () => Navigator.of(context).maybePop(),
              onSchedule: () {},
              onScan: () async {
                final result = await Navigator.of(context).push<Map<String, dynamic>>(
                  AppPageRoute(child: const ScanScreen(city: currentCity)),
                );
                if (result != null && result['scanned'] == true) {
                  _loadRecentScans();
                }
              },
              onRewards: () {
                Navigator.of(
                  context,
                ).push(AppPageRoute(child: const RewardsScreen()));
              },
              onProfile: () async {
                try {
                  final snapshot = await FirestoreService.instance
                      .fetchDashboardSnapshot();
                  if (!mounted) return;
                  final badges = <String>[];
                  if (snapshot.correctDisposalsThisWeek > 0) {
                    badges.add('Perfect Sorter');
                  }
                  if (snapshot.streak >= 5) badges.add('Consistency King');
                  if (snapshot.totalScans >= 50) badges.add('Eco Expert');
                  if (badges.isEmpty) badges.add('Eco Beginner');
                  Navigator.of(context).push(
                    AppPageRoute(
                      child: ProfileScreen(
                        totalScans: snapshot.totalScans,
                        points: snapshot.totalPoints,
                        streak: snapshot.streak,
                        correctDisposalsThisWeek:
                            snapshot.correctDisposalsThisWeek,
                        city: currentCity,
                        badges: badges,
                      ),
                    ),
                  );
                } catch (error) {
                  debugPrint(
                    'Schedule: failed to load profile snapshot: $error',
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Day Card Widget ──

class _DayCard extends StatelessWidget {
  const _DayCard({required this.s, required this.data});

  final double s;
  final ({
    String abbrev,
    int dateNum,
    bool isToday,
    bool isNextPickup,
    String wasteType,
  })
  data;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF006A3C);
    const primaryContainer = Color(0xFF77F8AB);
    const surfaceContainerLow = Color(0xFFEBF3E3);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const outlineVariant = Color(0xFFA8AFA2);

    Color bg;
    BoxBorder? border;
    Widget indicator;
    List<BoxShadow>? shadow;

    if (data.isToday) {
      bg = surfaceContainerLowest;
      shadow = [
        BoxShadow(
          color: onSurface.withValues(alpha: 0.07),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];
      indicator = Container(
        width: 6 * s,
        height: 6 * s,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: primary),
      );
    } else if (data.isNextPickup) {
      bg = primaryContainer.withValues(alpha: 0.30);
      border = Border.all(color: primary, width: 1.5);
      indicator = Icon(
        Icons.local_shipping_rounded,
        size: 14 * s,
        color: primary,
      );
    } else {
      bg = surfaceContainerLow;
      final isSpecial =
          data.wasteType.contains('Hazardous') ||
          data.wasteType.contains('E-Waste');
      indicator = Container(
        width: 6 * s,
        height: 6 * s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSpecial ? tertiary : outlineVariant,
        ),
      );
    }

    return Container(
      constraints: BoxConstraints(minWidth: 66 * s),
      margin: EdgeInsets.only(right: 8 * s),
      padding: EdgeInsets.symmetric(vertical: 12 * s, horizontal: 12 * s),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16 * s),
        border: border,
        boxShadow: shadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            data.abbrev,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10 * s,
              fontWeight: FontWeight.w700,
              color: data.isToday ? primary : onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: 6 * s),
          Text(
            '${data.dateNum}',
            style: GoogleFonts.lexend(
              fontSize: 18 * s,
              fontWeight: FontWeight.w700,
              color: data.isToday || data.isNextPickup ? primary : onSurface,
            ),
          ),
          SizedBox(height: 8 * s),
          indicator,
        ],
      ),
    );
  }
}
