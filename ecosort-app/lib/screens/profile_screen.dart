import 'dart:ui';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/pickup_prefs_service.dart';
import '../widgets/app_page_route.dart';
import '../widgets/eco_bottom_nav.dart';
import 'admin/admin_home_screen.dart';
import 'learn_screen.dart';
import 'login_screen.dart';
import 'my_reports_screen.dart';
import 'pickup_prefs_screen.dart';
import 'pickup_schedule_screen.dart';
import 'report_issue_screen.dart';
import 'rewards_screen.dart';
import 'scan_screen.dart';

class ProfileScreen extends StatelessWidget {
  final int totalScans;
  final int points;
  final int streak;
  final int correctDisposalsThisWeek;
  final String city;
  final List<String> badges;

  const ProfileScreen({
    super.key,
    required this.totalScans,
    required this.points,
    required this.streak,
    required this.correctDisposalsThisWeek,
    required this.city,
    required this.badges,
  });

  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _primaryContainer = Color(0xFF77F8AB);
  static const _surfaceContainerLow = Color(0xFFEBF3E3);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainer = Color(0xFFE2EBDA);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _tertiary = Color(0xFF874E00);
  static const _tertiaryContainer = Color(0xFFFF9800);
  static const _error = Color(0xFFB31B25);

  void _showInfoSheet(BuildContext context, String title, String description) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.lexend(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                description,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  height: 1.45,
                  color: _onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);
    final level = totalScans ~/ 5;
    final userName = _resolveUserName();

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 56 * s + 16 * s,
              left: 20 * s,
              right: 20 * s,
              bottom: 120 * s + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              children: [
                SizedBox(height: 16 * s),
                _buildHeroSection(s, level, userName),
                SizedBox(height: 28 * s),
                _buildStatsGrid(context, s),
                SizedBox(height: 28 * s),
                _buildBadgesSection(context, s),
                SizedBox(height: 28 * s),
                _buildMenuSection(context, s),
              ],
            ),
          ),
          _buildGlassHeader(context, s),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: EcoBottomNav(
              scale: s,
              activeLabel: 'PROFILE',
              onHome: () => Navigator.of(context).maybePop(),
              onSchedule: () {
                Navigator.of(
                  context,
                ).push(AppPageRoute(child: const PickupScheduleScreen()));
              },
              onScan: () {
                Navigator.of(
                  context,
                ).push(AppPageRoute(child: ScanScreen(city: city)));
              },
              onRewards: () {
                Navigator.of(
                  context,
                ).push(AppPageRoute(child: const RewardsScreen()));
              },
              onProfile: () {},
            ),
          ),
        ],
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
                    'EcoSort',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      fontSize: 20 * s,
                      fontWeight: FontWeight.w700,
                      color: _primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _showInfoSheet(
                    context,
                    'Account Settings',
                    'Profile customisation, city preferences, privacy controls, and connected account options will live here.',
                  ),
                  icon: Icon(
                    Icons.settings_rounded,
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

  Widget _buildHeroSection(double s, int level, String userName) {
    return Column(
      children: [
        SizedBox(
          width: 130 * s,
          height: 130 * s,
          child: CustomPaint(
            painter: _ProgressRingPainter(
              progress: (totalScans % 5) / 5.0,
              strokeWidth: 5 * s,
              gradient: const SweepGradient(
                colors: [_primary, _primaryContainer, _primary],
              ),
            ),
            child: Center(
              child: CircleAvatar(
                radius: 54 * s,
                backgroundColor: _primary,
                child: Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 48 * s,
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 12 * s),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 5 * s),
          decoration: BoxDecoration(
            color: _tertiaryContainer,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            'Level $level',
            style: GoogleFonts.lexend(
              fontSize: 12 * s,
              fontWeight: FontWeight.w600,
              color: _onSurface,
            ),
          ),
        ),
        SizedBox(height: 12 * s),
        Text(
          userName,
          style: GoogleFonts.lexend(
            fontSize: 28 * s,
            fontWeight: FontWeight.w800,
            color: _onSurface,
          ),
        ),
        SizedBox(height: 4 * s),
        Text(
          'Eco-Guardian',
          style: GoogleFonts.lexend(
            fontSize: 16 * s,
            fontWeight: FontWeight.w600,
            color: _primary,
          ),
        ),
      ],
    );
  }

  String _resolveUserName() {
    final user = AuthService.instance.currentUser;
    final displayName = user?.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    final email = user?.email?.trim();
    if (email != null && email.isNotEmpty && email.contains('@')) {
      return email.split('@').first;
    }

    return 'EcoSort User';
  }

  Widget _buildStatsGrid(BuildContext context, double s) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 24 * s, horizontal: 20 * s),
          decoration: BoxDecoration(
            color: _surfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Text(
                '$points',
                style: GoogleFonts.lexend(
                  fontSize: 40 * s,
                  fontWeight: FontWeight.w700,
                  color: _primary,
                ),
              ),
              SizedBox(height: 4 * s),
              Text(
                'TOTAL POINTS',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12 * s,
                  fontWeight: FontWeight.w600,
                  color: _onSurfaceVariant,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12 * s),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _showInfoSheet(
                  context,
                  'Items Scanned',
                  'You have logged $totalScans items so far. This number increases every time you complete a scan and return to the dashboard.',
                ),
                child: Container(
                padding: EdgeInsets.all(18 * s),
                decoration: BoxDecoration(
                  color: _surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(10 * s),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.forest_rounded,
                        color: _primary,
                        size: 22 * s,
                      ),
                    ),
                    SizedBox(height: 14 * s),
                    Text(
                      '$totalScans',
                      style: GoogleFonts.lexend(
                        fontSize: 26 * s,
                        fontWeight: FontWeight.w700,
                        color: _onSurface,
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      'Items Scanned',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12 * s,
                        fontWeight: FontWeight.w500,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                ),
              ),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: GestureDetector(
                onTap: () => _showInfoSheet(
                  context,
                  'Correct This Week',
                  'You matched $correctDisposalsThisWeek items with the scheduled pickup category this week. Keep the streak going for faster badge progress.',
                ),
                child: Container(
                padding: EdgeInsets.all(18 * s),
                decoration: BoxDecoration(
                  color: _surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(10 * s),
                      decoration: BoxDecoration(
                        color: _tertiary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.recycling_rounded,
                        color: _tertiary,
                        size: 22 * s,
                      ),
                    ),
                    SizedBox(height: 14 * s),
                    Text(
                      '$correctDisposalsThisWeek',
                      style: GoogleFonts.lexend(
                        fontSize: 26 * s,
                        fontWeight: FontWeight.w700,
                        color: _onSurface,
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      'Correct This Week',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12 * s,
                        fontWeight: FontWeight.w500,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBadgesSection(BuildContext context, double s) {
    final iconMap = <String, IconData>{
      'eco': Icons.eco_rounded,
      'shield': Icons.shield_rounded,
      'compost': Icons.yard_rounded,
    };
    final defaultEntries = [
      ('Eco Star', Icons.eco_rounded),
      ('Guardian', Icons.shield_rounded),
      ('Composter', Icons.yard_rounded),
    ];

    final displayBadges = List.generate(3, (i) {
      if (i < badges.length) {
        final b = badges[i];
        final icon = iconMap[b.toLowerCase()] ?? defaultEntries[i].$2;
        return (b, icon);
      }
      return defaultEntries[i];
    });

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Eco-Badges',
              style: GoogleFonts.lexend(
                fontSize: 20 * s,
                fontWeight: FontWeight.w700,
                color: _onSurface,
              ),
            ),
            Text(
              'View All',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14 * s,
                fontWeight: FontWeight.w600,
                color: _primary,
              ),
            ),
          ],
        ),
        SizedBox(height: 14 * s),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: displayBadges.map((entry) {
            return GestureDetector(
              onTap: () => _showInfoSheet(
                context,
                entry.$1,
                switch (entry.$1) {
                  'Perfect Sorter' =>
                    'Awarded for consistently matching your scan results to the correct disposal route.',
                  'Consistency King' =>
                    'Unlocked by maintaining a strong day-to-day sorting streak.',
                  'Eco Expert' =>
                    'Given to users who have built deep scanning experience across many items.',
                  _ => 'A starter badge that marks your first steps toward smarter sorting habits.',
                },
              ),
              child: Column(
              children: [
                Container(
                  width: 60 * s,
                  height: 60 * s,
                  decoration: BoxDecoration(
                    color: _surfaceContainerLowest,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(entry.$2, color: _primary, size: 28 * s),
                ),
                SizedBox(height: 8 * s),
                Text(
                  entry.$1,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12 * s,
                    fontWeight: FontWeight.w500,
                    color: _onSurfaceVariant,
                  ),
                ),
              ],
            ));
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMenuSection(BuildContext context, double s) {
    final isAdmin = AdminService.instance.cachedIsAdmin;
    final items = <(IconData, String, Color, bool, VoidCallback)>[
      (
        Icons.person_outline_rounded,
        'Account Settings',
        _onSurface,
        true,
        () => _showInfoSheet(
          context,
          'Account Settings',
          'Manage your profile name, city, privacy choices, and connected account details.',
        ),
      ),
      (
        Icons.notifications_rounded,
        'Pickup Reminders',
        _onSurface,
        true,
        () => Navigator.of(
          context,
        ).push(AppPageRoute(child: const PickupPrefsScreen())),
      ),
      (
        Icons.auto_stories_rounded,
        'Carbon Footprint Guide',
        _onSurface,
        true,
        () => Navigator.of(
          context,
        ).push(AppPageRoute(child: const LearnScreen())),
      ),
      (
        Icons.campaign_rounded,
        'Report an Issue',
        _onSurface,
        true,
        () => Navigator.of(
          context,
        ).push(AppPageRoute(child: const ReportIssueScreen())),
      ),
      (
        Icons.inbox_rounded,
        'My Reports',
        _onSurface,
        true,
        () => Navigator.of(
          context,
        ).push(AppPageRoute(child: const MyReportsScreen())),
      ),
      if (isAdmin)
        (
          Icons.admin_panel_settings_rounded,
          'Admin Tools',
          _primary,
          true,
          () => Navigator.of(
            context,
          ).push(AppPageRoute(child: const AdminHomeScreen())),
        ),
      (
        Icons.logout_rounded,
        'Log Out',
        _error,
        false,
        () => showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Log out?'),
            content: const Text(
              'You will be signed out of your EcoSort account on this device.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.of(dialogContext).pop();

                  try {
                    await AuthService.instance.signOut();
                    AdminService.instance.clear();
                    PickupPrefsService.instance.reset();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      AppPageRoute(child: const LoginScreen()),
                      (route) => false,
                    );
                  } catch (_) {
                    if (!context.mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Could not sign out. Please try again.'),
                      ),
                    );
                  }
                },
                child: const Text('Log Out'),
              ),
            ],
          ),
        ),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final (icon, label, color, showChevron, onTap) = items[i];
          final isLast = i == items.length - 1;
          final bg = i.isEven
              ? _surfaceContainerLow
              : _surfaceContainerLow.withValues(alpha: 0.6);

          return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.vertical(
              top: i == 0 ? const Radius.circular(20) : Radius.zero,
              bottom: isLast ? const Radius.circular(20) : Radius.zero,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? const Radius.circular(20) : Radius.zero,
                  bottom: isLast ? const Radius.circular(20) : Radius.zero,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16 * s,
                  vertical: 16 * s,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: color, size: 22 * s),
                    SizedBox(width: 14 * s),
                    Expanded(
                      child: Text(
                        label,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14 * s,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                    if (showChevron)
                      Icon(
                        Icons.chevron_right_rounded,
                        color: _onSurfaceVariant,
                        size: 22 * s,
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Gradient gradient;

  _ProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.gradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = (size.shortestSide - strokeWidth) / 2;

    final bgPaint = Paint()
      ..color = const Color(0xFFE2EBDA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    if (progress <= 0) return;

    final arcRect = Rect.fromCircle(center: center, radius: radius);
    final sweepAngle = 2 * pi * progress.clamp(0.0, 1.0);

    final fgPaint = Paint()
      ..shader = gradient.createShader(arcRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, -pi / 2, sweepAngle, false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter old) =>
      old.progress != progress || old.strokeWidth != strokeWidth;
}
