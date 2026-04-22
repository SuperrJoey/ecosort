import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/mock_city_data.dart';
import '../services/firestore_service.dart';
import '../widgets/app_page_route.dart';
import '../widgets/eco_bottom_nav.dart';
import 'pickup_schedule_screen.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  bool _loading = true;
  ImpactSnapshot? _impact;
  DashboardSnapshot? _dashboard;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final impact = await FirestoreService.instance.fetchImpactSnapshot();
      final dashboard =
          await FirestoreService.instance.fetchDashboardSnapshot();
      if (!mounted) return;
      setState(() {
        _impact = impact;
        _dashboard = dashboard;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Rewards: failed to load impact: $error');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _formatKg(double kg) {
    if (kg >= 10) return '${kg.toStringAsFixed(0)} kg';
    return '${kg.toStringAsFixed(1)} kg';
  }

  String _formatGrams(double kg) {
    final g = (kg * 1000).round();
    if (g >= 1000) return '${(g / 1000).toStringAsFixed(1)} kg';
    return '${g}g';
  }

  void _showRewardInfo(
    BuildContext context, {
    required String title,
    required String points,
    required String description,
    required String ctaLabel,
    required bool affordable,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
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
                  color: const Color(0xFF2A3127),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                points,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF874E00),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                description,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  height: 1.45,
                  color: const Color(0xFF575E52),
                ),
              ),
              if (!affordable) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x33B31B25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'You need more Bloom Points to unlock this reward.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFB31B25),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: affordable
                    ? () {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('$ctaLabel request saved for $title.'),
                          ),
                        );
                      }
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF006A3C),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFB0BFA8),
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  affordable ? ctaLabel : 'Not enough points',
                  style: GoogleFonts.lexend(fontWeight: FontWeight.w700),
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

    const background = Color(0xFFF2F9EA);
    const primary = Color(0xFF006A3C);
    const primaryContainer = Color(0xFF77F8AB);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const surfaceContainerHigh = Color(0xFFDCE6D4);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const tertiaryContainer = Color(0xFFFF9800);
    const onPrimaryFixed = Color(0xFF004827);

    final categories = ['Featured', 'Eco-Gear', 'Lifestyle', 'Impact', 'Food'];

    final impact = _impact;
    final dashboard = _dashboard;
    final points = impact?.totalPoints ?? 0;
    final nextBadge = impact?.nextBadge;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _load,
            color: primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16 * s,
                MediaQuery.paddingOf(context).top + 72 * s,
                16 * s,
                120 * s + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Hero Card ──
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20 * s),
                    decoration: BoxDecoration(
                      color: surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0F000000),
                          blurRadius: 20,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10 * s,
                            vertical: 4 * s,
                          ),
                          decoration: BoxDecoration(
                            color: tertiaryContainer.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            (nextBadge?.name ?? 'Eco Sprout').toUpperCase(),
                            style: GoogleFonts.lexend(
                              color: tertiary,
                              fontSize: 10 * s,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                        SizedBox(height: 12 * s),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: '$points ',
                                style: GoogleFonts.lexend(
                                  color: onSurface,
                                  fontSize: 28 * s,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(
                                text: 'Bloom Points',
                                style: GoogleFonts.lexend(
                                  color: primary,
                                  fontSize: 28 * s,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 6 * s),
                        Text(
                          nextBadge == null
                              ? 'Start scanning to earn Bloom Points'
                              : (nextBadge.pointsToGo > 0
                                  ? '${nextBadge.pointsToGo} pts to unlock ${nextBadge.name}'
                                  : 'Top badge tier reached — nice!'),
                          style: GoogleFonts.plusJakartaSans(
                            color: onSurfaceVariant,
                            fontSize: 13 * s,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 16 * s),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            height: 8 * s,
                            child: Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                FractionallySizedBox(
                                  widthFactor: nextBadge?.progress ?? 0,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      gradient: const LinearGradient(
                                        colors: [tertiary, tertiaryContainer],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 24 * s),

                  // ── Marketplace Header ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Marketplace',
                        style: GoogleFonts.lexend(
                          color: onSurface,
                          fontSize: 20 * s,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'View All',
                        style: GoogleFonts.plusJakartaSans(
                          color: primary,
                          fontSize: 13 * s,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 12 * s),

                  // ── Category Pills ──
                  SizedBox(
                    height: 36 * s,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, index) => SizedBox(width: 8 * s),
                      itemBuilder: (_, i) {
                        final active = i == 0;
                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16 * s,
                            vertical: 8 * s,
                          ),
                          decoration: BoxDecoration(
                            color: active ? primary : surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            categories[i],
                            style: GoogleFonts.plusJakartaSans(
                              color: active ? Colors.white : onSurfaceVariant,
                              fontSize: 13 * s,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  SizedBox(height: 16 * s),

                  // ── Card 1: Plant 10 Native Trees ──
                  _MarketplaceCard(
                    s: s,
                    icon: Icons.forest_rounded,
                    iconBg: const Color(0xFF2E7D32),
                    tag: 'Impact Project',
                    title: 'Plant 10 Native Trees',
                    pointsValue: 1000,
                    userPoints: points,
                    cta: _rewardCtaButton(
                      s: s,
                      label: points >= 1000 ? 'Redeem Now' : 'Locked',
                      enabled: points >= 1000,
                      onTap: () => _showRewardInfo(
                        context,
                        title: 'Plant 10 Native Trees',
                        points: '1,000 pts',
                        description:
                            'Redeeming this reward funds a community planting initiative and adds an impact entry to your rewards history.',
                        ctaLabel: 'Redeem Now',
                        affordable: points >= 1000,
                      ),
                      background: const LinearGradient(
                        colors: [primary, primaryContainer],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      color: onPrimaryFixed,
                    ),
                  ),

                  SizedBox(height: 14 * s),

                  // ── Cards 2 & 3 side by side ──
                  Row(
                    children: [
                      Expanded(
                        child: _MarketplaceCardSmall(
                          s: s,
                          icon: Icons.water_drop_rounded,
                          iconBg: const Color(0xFF0288D1),
                          tag: 'Eco-Gear',
                          title: 'Signature Earth Bottle',
                          pointsValue: 2500,
                          userPoints: points,
                          onTap: () => _showRewardInfo(
                            context,
                            title: 'Signature Earth Bottle',
                            points: '2,500 pts',
                            description:
                                'A premium reusable bottle reward with insulated steel and EcoSort member engraving.',
                            ctaLabel: 'View Claim Steps',
                            affordable: points >= 2500,
                          ),
                        ),
                      ),
                      SizedBox(width: 12 * s),
                      Expanded(
                        child: _MarketplaceCardSmall(
                          s: s,
                          icon: Icons.self_improvement_rounded,
                          iconBg: const Color(0xFF7B1FA2),
                          tag: 'Lifestyle',
                          title: 'Local Yoga Session',
                          pointsValue: 500,
                          userPoints: points,
                          onTap: () => _showRewardInfo(
                            context,
                            title: 'Local Yoga Session',
                            points: '500 pts',
                            description:
                                'Redeem a community wellness pass sponsored by a local eco-conscious studio.',
                            ctaLabel: 'View Claim Steps',
                            affordable: points >= 500,
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 14 * s),

                  // ── Card 4: Horizontal layout ──
                  Container(
                    padding: EdgeInsets.all(14 * s),
                    decoration: BoxDecoration(
                      color: surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52 * s,
                          height: 52 * s,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE65100),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.local_grocery_store_rounded,
                            color: Colors.white,
                            size: 26 * s,
                          ),
                        ),
                        SizedBox(width: 12 * s),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Weekly Organic Box',
                                style: GoogleFonts.lexend(
                                  color: onSurface,
                                  fontSize: 14 * s,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2 * s),
                              Text(
                                '750 pts',
                                style: GoogleFonts.plusJakartaSans(
                                  color: tertiary,
                                  fontSize: 13 * s,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _showRewardInfo(
                            context,
                            title: 'Weekly Organic Box',
                            points: '750 pts',
                            description:
                                'Reserve a fresh local produce box with your points. Collection details appear after confirmation.',
                            ctaLabel: 'Claim Reward',
                            affordable: points >= 750,
                          ),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16 * s,
                              vertical: 8 * s,
                            ),
                            decoration: BoxDecoration(
                              color: points >= 750
                                  ? primary
                                  : const Color(0xFFB0BFA8),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              points >= 750 ? 'Claim' : 'Locked',
                              style: GoogleFonts.lexend(
                                color: Colors.white,
                                fontSize: 12 * s,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 24 * s),

                  // ── Community Impact (real data) ──
                  Text(
                    'Your Impact',
                    style: GoogleFonts.lexend(
                      color: onSurface,
                      fontSize: 20 * s,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 12 * s),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(18 * s),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B5E20),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _ImpactStat(
                                s: s,
                                value: impact == null
                                    ? '—'
                                    : _formatKg(impact.co2SavedKg),
                                label: 'CO₂ Offset',
                              ),
                            ),
                            SizedBox(width: 12 * s),
                            Expanded(
                              child: _ImpactStat(
                                s: s,
                                value: impact == null
                                    ? '—'
                                    : impact.treesEquivalent
                                        .toStringAsFixed(1),
                                label: 'Trees equiv.',
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 14 * s),
                        Row(
                          children: [
                            Expanded(
                              child: _ImpactStat(
                                s: s,
                                value: impact == null
                                    ? '—'
                                    : _formatGrams(impact.plasticKg),
                                label: 'Plastic Saved',
                              ),
                            ),
                            SizedBox(width: 12 * s),
                            Expanded(
                              child: _ImpactStat(
                                s: s,
                                value: impact == null
                                    ? '—'
                                    : '${impact.totalScans} scans',
                                label: 'Items Sorted',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 16 * s),
                  if (_loading)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 16 * s),
                      child: const Center(
                        child: CircularProgressIndicator(color: primary),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Glass Header ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  color: const Color(0x99EBF3E3),
                  padding: EdgeInsets.fromLTRB(12 * s, 42 * s, 16 * s, 12 * s),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36 * s,
                          height: 36 * s,
                          decoration: BoxDecoration(
                            color: surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: onSurface,
                            size: 20 * s,
                          ),
                        ),
                      ),
                      SizedBox(width: 10 * s),
                      Icon(Icons.eco_rounded, color: primary, size: 22 * s),
                      SizedBox(width: 6 * s),
                      Text(
                        'EcoSort',
                        style: GoogleFonts.lexend(
                          color: primary,
                          fontSize: 20 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 36 * s,
                        height: 36 * s,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: surfaceContainerHigh,
                          border: Border.all(color: primaryContainer, width: 2),
                        ),
                        child: Icon(
                          Icons.person_rounded,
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
              activeLabel: 'REWARDS',
              onHome: () => Navigator.of(context).maybePop(),
              onSchedule: () {
                Navigator.of(
                  context,
                ).push(AppPageRoute(child: const PickupScheduleScreen()));
              },
              onScan: () {
                Navigator.of(
                  context,
                ).push(AppPageRoute(child: const ScanScreen(city: currentCity)));
              },
              onRewards: () {},
              onProfile: () async {
                final snap = dashboard ??
                    await FirestoreService.instance.fetchDashboardSnapshot();
                if (!mounted) return;
                final badges = <String>[];
                if (snap.correctDisposalsThisWeek > 0) {
                  badges.add('Perfect Sorter');
                }
                if (snap.streak >= 5) badges.add('Consistency King');
                if (snap.totalScans >= 50) badges.add('Eco Expert');
                if (badges.isEmpty) badges.add('Eco Beginner');
                Navigator.of(context).push(
                  AppPageRoute(
                    child: ProfileScreen(
                      totalScans: snap.totalScans,
                      points: snap.totalPoints,
                      streak: snap.streak,
                      correctDisposalsThisWeek: snap.correctDisposalsThisWeek,
                      city: currentCity,
                      badges: badges,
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

  Widget _rewardCtaButton({
    required double s,
    required String label,
    required bool enabled,
    required VoidCallback onTap,
    required LinearGradient background,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 12 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: enabled ? background : null,
          color: enabled ? null : const Color(0xFFB0BFA8),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.lexend(
              color: enabled ? color : Colors.white,
              fontSize: 14 * s,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _MarketplaceCard extends StatelessWidget {
  const _MarketplaceCard({
    required this.s,
    required this.icon,
    required this.iconBg,
    required this.tag,
    required this.title,
    required this.pointsValue,
    required this.userPoints,
    required this.cta,
  });

  final double s;
  final IconData icon;
  final Color iconBg;
  final String tag;
  final String title;
  final int pointsValue;
  final int userPoints;
  final Widget cta;

  @override
  Widget build(BuildContext context) {
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const surfaceContainerLowest = Color(0xFFFFFFFF);

    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 110 * s,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 48 * s),
          ),
          SizedBox(height: 12 * s),
          Text(
            tag,
            style: GoogleFonts.plusJakartaSans(
              color: onSurfaceVariant,
              fontSize: 11 * s,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            title,
            style: GoogleFonts.lexend(
              color: onSurface,
              fontSize: 17 * s,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4 * s),
          Row(
            children: [
              Text(
                '$pointsValue pts',
                style: GoogleFonts.plusJakartaSans(
                  color: tertiary,
                  fontSize: 14 * s,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (userPoints < pointsValue)
                Text(
                  '${pointsValue - userPoints} more',
                  style: GoogleFonts.plusJakartaSans(
                    color: onSurfaceVariant,
                    fontSize: 12 * s,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          SizedBox(height: 14 * s),
          cta,
        ],
      ),
    );
  }
}

class _MarketplaceCardSmall extends StatelessWidget {
  const _MarketplaceCardSmall({
    required this.s,
    required this.icon,
    required this.iconBg,
    required this.tag,
    required this.title,
    required this.pointsValue,
    required this.userPoints,
    required this.onTap,
  });

  final double s;
  final IconData icon;
  final Color iconBg;
  final String tag;
  final String title;
  final int pointsValue;
  final int userPoints;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const surfaceContainerHigh = Color(0xFFDCE6D4);

    final unlocked = userPoints >= pointsValue;

    return Container(
      padding: EdgeInsets.all(12 * s),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: 80 * s,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 36 * s),
          ),
          SizedBox(height: 10 * s),
          Text(
            tag,
            style: GoogleFonts.plusJakartaSans(
              color: onSurfaceVariant,
              fontSize: 10 * s,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 3 * s),
          Text(
            title,
            style: GoogleFonts.lexend(
              color: onSurface,
              fontSize: 13 * s,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 3 * s),
          Text(
            '$pointsValue pts',
            style: GoogleFonts.plusJakartaSans(
              color: tertiary,
              fontSize: 12 * s,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 10 * s),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 8 * s),
              decoration: BoxDecoration(
                color: surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  unlocked ? 'Details' : 'Locked',
                  style: GoogleFonts.lexend(
                    color: onSurface,
                    fontSize: 12 * s,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImpactStat extends StatelessWidget {
  const _ImpactStat({
    required this.s,
    required this.value,
    required this.label,
  });

  final double s;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12 * s, horizontal: 10 * s),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.lexend(
              color: Colors.white,
              fontSize: 20 * s,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              color: const Color(0xFFA5D6A7),
              fontSize: 11 * s,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
