import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  bool _loading = true;
  ImpactSnapshot? _impact;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final impact = await FirestoreService.instance.fetchImpactSnapshot();
      if (!mounted) return;
      setState(() {
        _impact = impact;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Community: failed to load impact: $error');
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _resolveUserName() {
    final user = AuthService.instance.currentUser;
    final displayName = user?.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) return displayName;
    final email = user?.email?.trim();
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'You';
  }

  String _formatKg(double value) {
    if (value >= 100) return value.toStringAsFixed(0);
    if (value >= 10) return value.toStringAsFixed(1);
    return value.toStringAsFixed(2);
  }

  String _formatTreesInt(double value) {
    return value.toStringAsFixed(value >= 10 ? 0 : 1);
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);
    const background = Color(0xFFF2F9EA);
    const primary = Color(0xFF006A3C);
    const primaryContainer = Color(0xFF77F8AB);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const surfaceContainer = Color(0xFFE2EBDA);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const tertiaryContainer = Color(0xFFFF9800);
    const secondary = Color(0xFF72554B);
    const secondaryContainer = Color(0xFFF6CFC2);
    const onPrimaryContainer = Color(0xFF005D34);

    final impact = _impact;

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          RefreshIndicator(
            color: primary,
            onRefresh: _load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding:
                  EdgeInsets.fromLTRB(16 * s, 100 * s, 16 * s, 32 * s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'My Impact',
                        style: GoogleFonts.lexend(
                          fontSize: 24 * s,
                          fontWeight: FontWeight.w800,
                          color: onSurface,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12 * s,
                          vertical: 5 * s,
                        ),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7 * s,
                              height: 7 * s,
                              decoration: const BoxDecoration(
                                color: primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 6 * s),
                            Text(
                              'Live Updates',
                              style: GoogleFonts.lexend(
                                fontSize: 13 * s,
                                fontWeight: FontWeight.w600,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 18 * s),

                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(color: primary),
                      ),
                    )
                  else ...[
                    // CO2 card (large)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(22 * s),
                      decoration: BoxDecoration(
                        color: surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            right: -30,
                            top: -20,
                            child: Container(
                              width: 120 * s,
                              height: 120 * s,
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.05),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'YOUR CARBON OFFSET',
                                style: GoogleFonts.lexend(
                                  fontSize: 10 * s,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.4,
                                  color: onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: 8 * s),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${_formatKg(impact!.co2SavedKg)} ',
                                      style: GoogleFonts.lexend(
                                        fontSize: 40 * s,
                                        fontWeight: FontWeight.w900,
                                        color: primary,
                                        height: 1.1,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'kg CO₂',
                                      style: GoogleFonts.lexend(
                                        fontSize: 16 * s,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 10 * s),
                              Text(
                                'Based on ${impact.totalScans} scans across ${impact.categoryCounts.length} categories.',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12 * s,
                                  fontWeight: FontWeight.w500,
                                  color: onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12 * s),

                    // Trees equivalent + Points row
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 20 * s,
                              horizontal: 16 * s,
                            ),
                            decoration: BoxDecoration(
                              color: surfaceContainer,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48 * s,
                                  height: 48 * s,
                                  decoration: const BoxDecoration(
                                    color: tertiaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.forest_rounded,
                                    color: Colors.white,
                                    size: 26 * s,
                                  ),
                                ),
                                SizedBox(width: 12 * s),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _formatTreesInt(
                                          impact.treesEquivalent,
                                        ),
                                        style: GoogleFonts.lexend(
                                          fontSize: 26 * s,
                                          fontWeight: FontWeight.w900,
                                          color: onSurface,
                                          height: 1.1,
                                        ),
                                      ),
                                      Text(
                                        'Trees equivalent',
                                        style: GoogleFonts.lexend(
                                          fontSize: 11 * s,
                                          fontWeight: FontWeight.w500,
                                          color: onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 10 * s),
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              vertical: 20 * s,
                              horizontal: 16 * s,
                            ),
                            decoration: BoxDecoration(
                              color: surfaceContainer,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48 * s,
                                  height: 48 * s,
                                  decoration: BoxDecoration(
                                    color: primaryContainer.withValues(
                                      alpha: 0.6,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.workspace_premium_rounded,
                                    color: primary,
                                    size: 26 * s,
                                  ),
                                ),
                                SizedBox(width: 12 * s),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${impact.totalPoints}',
                                        style: GoogleFonts.lexend(
                                          fontSize: 26 * s,
                                          fontWeight: FontWeight.w900,
                                          color: onSurface,
                                          height: 1.1,
                                        ),
                                      ),
                                      Text(
                                        'Points earned',
                                        style: GoogleFonts.lexend(
                                          fontSize: 11 * s,
                                          fontWeight: FontWeight.w500,
                                          color: onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 28 * s),

                    // Milestones
                    Text(
                      'Your Milestones',
                      style: GoogleFonts.lexend(
                        fontSize: 20 * s,
                        fontWeight: FontWeight.w700,
                        color: onSurface,
                      ),
                    ),
                    SizedBox(height: 14 * s),

                    SizedBox(
                      height: 230 * s,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        children: [
                          _milestoneCard(
                            s: s,
                            icon: Icons.recycling_rounded,
                            level: _levelFor(impact.plasticKg, 50),
                            title: 'Plastic Purist',
                            description: 'Recycle 50 kg of plastic waste',
                            current: impact.plasticKg,
                            goal: 50,
                            unit: 'kg',
                            percent:
                                (impact.plasticKg / 50).clamp(0, 1).toDouble(),
                          ),
                          SizedBox(width: 12 * s),
                          _milestoneCard(
                            s: s,
                            icon: Icons.description_rounded,
                            level: _levelFor(impact.paperKg, 40),
                            title: 'Paper Saver',
                            description: 'Recycle 40 kg of paper',
                            current: impact.paperKg,
                            goal: 40,
                            unit: 'kg',
                            percent:
                                (impact.paperKg / 40).clamp(0, 1).toDouble(),
                          ),
                          SizedBox(width: 12 * s),
                          _milestoneCard(
                            s: s,
                            icon: Icons.eco_rounded,
                            level: _levelFor(impact.organicKg, 30),
                            title: 'Compost Champ',
                            description: 'Compost 30 kg of organic waste',
                            current: impact.organicKg,
                            goal: 30,
                            unit: 'kg',
                            percent:
                                (impact.organicKg / 30).clamp(0, 1).toDouble(),
                          ),
                          SizedBox(width: 12 * s),
                          _milestoneCard(
                            s: s,
                            icon: Icons.memory_rounded,
                            level: _levelFor(impact.eWasteKg, 10),
                            title: 'E-Waste Warrior',
                            description: 'Divert 10 kg of e-waste',
                            current: impact.eWasteKg,
                            goal: 10,
                            unit: 'kg',
                            percent:
                                (impact.eWasteKg / 10).clamp(0, 1).toDouble(),
                          ),
                          SizedBox(width: 4 * s),
                        ],
                      ),
                    ),
                    SizedBox(height: 28 * s),

                    // Next Badge progress
                    Container(
                      padding: EdgeInsets.all(18 * s),
                      decoration: BoxDecoration(
                        color: surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44 * s,
                                height: 44 * s,
                                decoration: BoxDecoration(
                                  color: tertiaryContainer.withValues(
                                    alpha: 0.2,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.emoji_events_rounded,
                                  color: tertiary,
                                  size: 24 * s,
                                ),
                              ),
                              SizedBox(width: 12 * s),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Next: ${impact.nextBadge.name}',
                                      style: GoogleFonts.lexend(
                                        fontSize: 16 * s,
                                        fontWeight: FontWeight.w800,
                                        color: onSurface,
                                      ),
                                    ),
                                    SizedBox(height: 2 * s),
                                    Text(
                                      impact.nextBadge.pointsToGo > 0
                                          ? '${impact.nextBadge.pointsToGo} pts to go'
                                          : 'Top tier reached',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12 * s,
                                        color: onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${(impact.nextBadge.progress * 100).round()}%',
                                style: GoogleFonts.lexend(
                                  fontSize: 18 * s,
                                  fontWeight: FontWeight.w800,
                                  color: tertiary,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12 * s),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 10 * s,
                              color: surfaceContainer,
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: impact.nextBadge.progress,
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
                    SizedBox(height: 28 * s),

                    _EcoWarriorsSection(
                      s: s,
                      youName: _resolveUserName(),
                      youPoints: impact.totalPoints,
                    ),
                    SizedBox(height: 20 * s),
                  ],
                ],
              ),
            ),
          ),

          // Glass header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  color: const Color(0x99EBF3E3),
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + 8 * s,
                    bottom: 12 * s,
                    left: 12 * s,
                    right: 16 * s,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40 * s,
                          height: 40 * s,
                          decoration: BoxDecoration(
                            color: surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 20 * s,
                            color: onSurface,
                          ),
                        ),
                      ),
                      SizedBox(width: 12 * s),
                      Expanded(
                        child: Text(
                          'My Impact',
                          style: GoogleFonts.lexend(
                            fontSize: 20 * s,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                      Container(
                        width: 38 * s,
                        height: 38 * s,
                        decoration: const BoxDecoration(
                          color: primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.person_rounded,
                          size: 20 * s,
                          color: onPrimaryContainer,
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

  int _levelFor(double current, double goal) {
    final ratio = goal <= 0 ? 0 : current / goal;
    if (ratio >= 1) return 5;
    if (ratio >= 0.75) return 4;
    if (ratio >= 0.5) return 3;
    if (ratio >= 0.25) return 2;
    return 1;
  }

  static Widget _milestoneCard({
    required double s,
    required IconData icon,
    required int level,
    required String title,
    required String description,
    required double current,
    required double goal,
    required String unit,
    required double percent,
  }) {
    const primaryContainer = Color(0xFF77F8AB);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const surfaceContainerHigh = Color(0xFFDCE6D4);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const tertiaryContainer = Color(0xFFFF9800);
    const secondaryContainer = Color(0xFFF6CFC2);
    const secondary = Color(0xFF72554B);
    const onPrimaryContainer = Color(0xFF005D34);

    final percentLabel = '${(percent * 100).round()}%';
    final currentLabel = current == current.roundToDouble()
        ? '${current.round()}'
        : current.toStringAsFixed(1);

    return Container(
      width: 240 * s,
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42 * s,
                height: 42 * s,
                decoration: BoxDecoration(
                  color: primaryContainer.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22 * s, color: onPrimaryContainer),
              ),
              SizedBox(width: 10 * s),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * s,
                  vertical: 4 * s,
                ),
                decoration: BoxDecoration(
                  color: secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Level $level',
                  style: GoogleFonts.lexend(
                    fontSize: 11 * s,
                    fontWeight: FontWeight.w600,
                    color: secondary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 14 * s),
          Text(
            title,
            style: GoogleFonts.lexend(
              fontSize: 15 * s,
              fontWeight: FontWeight.w700,
              color: onSurface,
            ),
          ),
          SizedBox(height: 3 * s),
          Text(
            description,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              fontWeight: FontWeight.w500,
              color: onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Container(
            height: 8 * s,
            decoration: BoxDecoration(
              color: surfaceContainerHigh,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: percent,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      colors: [tertiary, tertiaryContainer],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: tertiaryContainer.withValues(alpha: 0.45),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 8 * s),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$currentLabel / ${goal.round()}$unit',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12 * s,
                  fontWeight: FontWeight.w600,
                  color: onSurfaceVariant,
                ),
              ),
              Text(
                percentLabel,
                style: GoogleFonts.lexend(
                  fontSize: 12 * s,
                  fontWeight: FontWeight.w700,
                  color: tertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EcoWarriorsSection extends StatefulWidget {
  final double s;
  final String youName;
  final int youPoints;
  const _EcoWarriorsSection({
    required this.s,
    required this.youName,
    required this.youPoints,
  });

  @override
  State<_EcoWarriorsSection> createState() => _EcoWarriorsSectionState();
}

class _EcoWarriorsSectionState extends State<_EcoWarriorsSection> {
  int _activeTab = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    const primary = Color(0xFF006A3C);
    const surfaceContainerHigh = Color(0xFFDCE6D4);
    const surfaceContainer = Color(0xFFE2EBDA);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);
    const tertiary = Color(0xFF874E00);
    const tertiaryContainer = Color(0xFFFF9800);
    const primaryContainer = Color(0xFF77F8AB);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Eco-Warriors',
              style: GoogleFonts.lexend(
                fontSize: 20 * s,
                fontWeight: FontWeight.w700,
                color: onSurface,
              ),
            ),
            Container(
              padding: EdgeInsets.all(3 * s),
              decoration: BoxDecoration(
                color: surfaceContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _togglePill('Weekly', 0, s),
                  _togglePill('All-time', 1, s),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 20 * s),

        SizedBox(
          height: 200 * s,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _podiumEntry(
                  s: s,
                  rank: 2,
                  name: 'Milo K.',
                  points: '2,840 pts',
                  avatarBg: const Color(0xFFBBDEFB),
                  avatarIcon: Icons.person_rounded,
                  avatarIconColor: const Color(0xFF1565C0),
                  borderColor: surfaceContainerHigh,
                  pointsColor: primary,
                  size: 68 * s,
                  topPadding: 30 * s,
                ),
              ),
              Expanded(
                child: _podiumEntry(
                  s: s,
                  rank: 1,
                  name: 'Sasha Bloom',
                  points: '3,120 pts',
                  avatarBg: const Color(0xFFFFE0B2),
                  avatarIcon: Icons.person_rounded,
                  avatarIconColor: tertiary,
                  borderColor: tertiaryContainer,
                  pointsColor: tertiary,
                  size: 82 * s,
                  topPadding: 0,
                  showStar: true,
                ),
              ),
              Expanded(
                child: _podiumEntry(
                  s: s,
                  rank: 3,
                  name: 'Leo T.',
                  points: '2,410 pts',
                  avatarBg: const Color(0xFFC8E6C9),
                  avatarIcon: Icons.person_rounded,
                  avatarIconColor: const Color(0xFF2E7D32),
                  borderColor: surfaceContainerHigh,
                  pointsColor: primary,
                  size: 68 * s,
                  topPadding: 30 * s,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20 * s),

        // You row
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 14 * s),
          decoration: BoxDecoration(
            color: primaryContainer.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: primary.withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32 * s,
                child: Text(
                  '#—',
                  style: GoogleFonts.lexend(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
              ),
              Container(
                width: 38 * s,
                height: 38 * s,
                decoration: const BoxDecoration(
                  color: primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person_rounded, size: 20 * s, color: primary),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You (${widget.youName})',
                      style: GoogleFonts.lexend(
                        fontSize: 14 * s,
                        fontWeight: FontWeight.w700,
                        color: onSurface,
                      ),
                    ),
                    Text(
                      '${widget.youPoints} points',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12 * s,
                        fontWeight: FontWeight.w500,
                        color: onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * s,
                  vertical: 4 * s,
                ),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'This week',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11 * s,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 10 * s),

        _leaderboardRow(
          s: s,
          rank: '#4',
          name: 'Zoe West',
          points: '2,385',
          avatarBg: const Color(0xFFF3E5F5),
          avatarIconColor: const Color(0xFF7B1FA2),
        ),
        SizedBox(height: 10 * s),
        _leaderboardRow(
          s: s,
          rank: '#5',
          name: 'Liam G.',
          points: '2,110',
          avatarBg: const Color(0xFFE0F2F1),
          avatarIconColor: const Color(0xFF00695C),
        ),
      ],
    );
  }

  Widget _togglePill(String label, int index, double s) {
    final active = _activeTab == index;
    const primary = Color(0xFF006A3C);
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const onSurfaceVariant = Color(0xFF575E52);

    return GestureDetector(
      onTap: () => setState(() => _activeTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 7 * s),
        decoration: BoxDecoration(
          color: active ? surfaceContainerLowest : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.lexend(
            fontSize: 13 * s,
            fontWeight: FontWeight.w600,
            color: active ? primary : onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _podiumEntry({
    required double s,
    required int rank,
    required String name,
    required String points,
    required Color avatarBg,
    required IconData avatarIcon,
    required Color avatarIconColor,
    required Color borderColor,
    required Color pointsColor,
    required double size,
    required double topPadding,
    bool showStar = false,
  }) {
    const onSurface = Color(0xFF2A3127);
    const tertiaryContainer = Color(0xFFFF9800);

    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showStar)
            Icon(Icons.star_rounded, color: tertiaryContainer, size: 26 * s),
          if (showStar) SizedBox(height: 4 * s),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: avatarBg,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 3 * s),
            ),
            child: Icon(avatarIcon, size: size * 0.45, color: avatarIconColor),
          ),
          SizedBox(height: 8 * s),
          Text(
            name,
            style: GoogleFonts.lexend(
              fontSize: 13 * s,
              fontWeight: FontWeight.w900,
              color: onSurface,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 2 * s),
          Text(
            points,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              fontWeight: FontWeight.w600,
              color: pointsColor,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _leaderboardRow({
    required double s,
    required String rank,
    required String name,
    required String points,
    required Color avatarBg,
    required Color avatarIconColor,
  }) {
    const surfaceContainerLowest = Color(0xFFFFFFFF);
    const onSurface = Color(0xFF2A3127);
    const onSurfaceVariant = Color(0xFF575E52);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 14 * s),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32 * s,
            child: Text(
              rank,
              style: GoogleFonts.lexend(
                fontSize: 15 * s,
                fontWeight: FontWeight.w800,
                color: onSurfaceVariant,
              ),
            ),
          ),
          Container(
            width: 38 * s,
            height: 38 * s,
            decoration: BoxDecoration(color: avatarBg, shape: BoxShape.circle),
            child: Icon(
              Icons.person_rounded,
              size: 20 * s,
              color: avatarIconColor,
            ),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Text(
              name,
              style: GoogleFonts.lexend(
                fontSize: 14 * s,
                fontWeight: FontWeight.w700,
                color: onSurface,
              ),
            ),
          ),
          Text(
            points,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13 * s,
              fontWeight: FontWeight.w600,
              color: onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
