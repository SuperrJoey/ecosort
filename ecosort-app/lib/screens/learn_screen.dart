import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _primaryContainer = Color(0xFF77F8AB);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainerLow = Color(0xFFEBF3E3);
  static const _surfaceContainerHigh = Color(0xFFDCE6D4);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _tertiary = Color(0xFF874E00);

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16 * s,
              MediaQuery.paddingOf(context).top + 72 * s,
              16 * s,
              28 * s + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heroBanner(s),
                SizedBox(height: 22 * s),
                _sectionTitle('How EcoSort Works', s),
                SizedBox(height: 12 * s),
                _howItWorks(s),
                SizedBox(height: 28 * s),
                _sectionTitle('Your Carbon Footprint', s),
                SizedBox(height: 6 * s),
                Text(
                  'Every item you sort correctly is tracked as CO₂ saved from landfill or incineration. Scan more — save more.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13 * s,
                    color: _onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: 14 * s),
                _carbonGrid(s),
                SizedBox(height: 28 * s),
                _sectionTitle('Waste Categories', s),
                SizedBox(height: 12 * s),
                for (final topic in _topics) ...[
                  _TopicCard(s: s, topic: topic),
                  SizedBox(height: 12 * s),
                ],
                SizedBox(height: 10 * s),
                _sectionTitle('Everyday Tips', s),
                SizedBox(height: 12 * s),
                _tipCard(
                  s,
                  Icons.water_drop_rounded,
                  'Rinse before recycling',
                  'Food residue contaminates entire recycling batches. A quick rinse saves the load.',
                ),
                SizedBox(height: 10 * s),
                _tipCard(
                  s,
                  Icons.coffee_rounded,
                  'Skip single-use',
                  'Carry a reusable bottle or cup. One reusable bottle replaces ~1,460 disposables per year.',
                ),
                SizedBox(height: 10 * s),
                _tipCard(
                  s,
                  Icons.bolt_rounded,
                  'E-waste = never bin',
                  'Batteries and electronics release heavy metals. Use the E-waste category and drop-off centers.',
                ),
                SizedBox(height: 10 * s),
                _tipCard(
                  s,
                  Icons.local_florist_rounded,
                  'Compost kitchen scraps',
                  'Food scraps in landfills emit methane — 25x worse than CO₂. Composting returns nutrients to soil.',
                ),
                SizedBox(height: 22 * s),
                _sectionTitle('Earn & Redeem', s),
                SizedBox(height: 12 * s),
                _rewardsCard(s),
              ],
            ),
          ),
          _glassHeader(context, s),
        ],
      ),
    );
  }

  Widget _glassHeader(BuildContext context, double s) {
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
              right: 16 * s,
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
                Icon(Icons.eco_rounded, color: _primary, size: 22 * s),
                SizedBox(width: 6 * s),
                Text(
                  'EcoSort Guide',
                  style: GoogleFonts.lexend(
                    color: _primary,
                    fontSize: 20 * s,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroBanner(double s) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [_primary, Color(0xFF005C34)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -28,
            right: -28,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _primaryContainer.withValues(alpha: 0.18),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * s,
                  vertical: 4 * s,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'CARBON FOOTPRINT GUIDE',
                  style: GoogleFonts.lexend(
                    color: Colors.white,
                    fontSize: 10 * s,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              SizedBox(height: 14 * s),
              Text(
                'Smarter sorting,\nlighter footprint.',
                style: GoogleFonts.lexend(
                  color: Colors.white,
                  fontSize: 24 * s,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              SizedBox(height: 10 * s),
              Text(
                'Learn how each scan turns into real CO₂ saved, trees equivalent, and Bloom Points you can redeem.',
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13 * s,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String label, double s) {
    return Text(
      label,
      style: GoogleFonts.lexend(
        fontSize: 18 * s,
        fontWeight: FontWeight.w800,
        color: _onSurface,
      ),
    );
  }

  Widget _howItWorks(double s) {
    final steps = [
      (
        Icons.camera_alt_rounded,
        '1. Scan',
        'Point the camera at any item. Our AI identifies its category instantly.',
      ),
      (
        Icons.recycling_rounded,
        '2. Sort',
        'Follow the disposal tip shown after every scan, tuned to your city schedule.',
      ),
      (
        Icons.trending_up_rounded,
        '3. Track',
        'Your CO₂, trees-equivalent and streak update on Home and My Impact.',
      ),
      (
        Icons.workspace_premium_rounded,
        '4. Redeem',
        'Bloom Points unlock marketplace rewards — plant trees, gear, lifestyle perks.',
      ),
    ];

    return Column(
      children: [
        for (final step in steps) ...[
          Container(
            padding: EdgeInsets.all(14 * s),
            decoration: BoxDecoration(
              color: _surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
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
                  width: 46 * s,
                  height: 46 * s,
                  decoration: BoxDecoration(
                    color: _primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(step.$1, color: _primary, size: 22 * s),
                ),
                SizedBox(width: 14 * s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.$2,
                        style: GoogleFonts.lexend(
                          fontSize: 15 * s,
                          fontWeight: FontWeight.w700,
                          color: _onSurface,
                        ),
                      ),
                      SizedBox(height: 3 * s),
                      Text(
                        step.$3,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12 * s,
                          color: _onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10 * s),
        ],
      ],
    );
  }

  Widget _carbonGrid(double s) {
    return Row(
      children: [
        Expanded(
          child: _statTile(
            s,
            icon: Icons.cloud_off_rounded,
            value: '0.3–1.2 kg',
            label: 'CO₂ saved per correct scan',
            color: _primary,
          ),
        ),
        SizedBox(width: 10 * s),
        Expanded(
          child: _statTile(
            s,
            icon: Icons.forest_rounded,
            value: '21 kg / yr',
            label: 'CO₂ absorbed per tree',
            color: _tertiary,
          ),
        ),
      ],
    );
  }

  Widget _statTile(
    double s, {
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(14 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8 * s),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18 * s),
          ),
          SizedBox(height: 10 * s),
          Text(
            value,
            style: GoogleFonts.lexend(
              fontSize: 16 * s,
              fontWeight: FontWeight.w800,
              color: _onSurface,
            ),
          ),
          SizedBox(height: 2 * s),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11 * s,
              color: _onSurfaceVariant,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tipCard(double s, IconData icon, String title, String body) {
    return Container(
      padding: EdgeInsets.all(14 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _primary.withValues(alpha: 0.08),
          width: 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40 * s,
            height: 40 * s,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _primary, size: 20 * s),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.lexend(
                    fontSize: 14 * s,
                    fontWeight: FontWeight.w700,
                    color: _onSurface,
                  ),
                ),
                SizedBox(height: 3 * s),
                Text(
                  body,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12 * s,
                    color: _onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rewardsCard(double s) {
    final tiers = [
      ('Eco Sprout', '100 pts', 'Starter badge for your first week.'),
      ('Eco Warrior', '500 pts', 'Unlocks local perks and yoga sessions.'),
      ('Eco Expert', '1,500 pts', 'Premium gear & engraved bottle rewards.'),
      ('Eco Legend', '3,000 pts', 'Fund community planting projects.'),
    ];

    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Badge tiers',
            style: GoogleFonts.lexend(
              fontSize: 15 * s,
              fontWeight: FontWeight.w700,
              color: _onSurface,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            'Earn Bloom Points with every scan, streak and correct sort.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              color: _onSurfaceVariant,
            ),
          ),
          SizedBox(height: 14 * s),
          for (var i = 0; i < tiers.length; i++) ...[
            Row(
              children: [
                Container(
                  width: 36 * s,
                  height: 36 * s,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _primary.withValues(alpha: 0.15 + i * 0.2),
                        _primaryContainer,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: _primary,
                    size: 18 * s,
                  ),
                ),
                SizedBox(width: 12 * s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tiers[i].$1,
                        style: GoogleFonts.lexend(
                          fontSize: 13 * s,
                          fontWeight: FontWeight.w700,
                          color: _onSurface,
                        ),
                      ),
                      Text(
                        tiers[i].$3,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11 * s,
                          color: _onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8 * s),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10 * s,
                    vertical: 4 * s,
                  ),
                  decoration: BoxDecoration(
                    color: _surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tiers[i].$2,
                    style: GoogleFonts.lexend(
                      fontSize: 11 * s,
                      fontWeight: FontWeight.w700,
                      color: _tertiary,
                    ),
                  ),
                ),
              ],
            ),
            if (i != tiers.length - 1) SizedBox(height: 10 * s),
          ],
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.s, required this.topic});

  final double s;
  final _Topic topic;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: LearnScreen._surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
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
                  color: topic.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(topic.icon, color: topic.color, size: 22 * s),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title,
                      style: GoogleFonts.lexend(
                        fontSize: 15 * s,
                        fontWeight: FontWeight.w800,
                        color: LearnScreen._onSurface,
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      topic.subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11 * s,
                        color: LearnScreen._onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12 * s),
          _infoRow(
            Icons.info_outline_rounded,
            'What it is',
            topic.what,
            s,
          ),
          SizedBox(height: 8 * s),
          _infoRow(
            Icons.recycling_rounded,
            'How to dispose',
            topic.dispose,
            s,
          ),
          SizedBox(height: 8 * s),
          _infoRow(
            Icons.public_rounded,
            'Environmental impact',
            topic.impact,
            s,
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String body, double s) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16 * s, color: LearnScreen._primary),
        SizedBox(width: 8 * s),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: GoogleFonts.lexend(
                    fontSize: 12 * s,
                    fontWeight: FontWeight.w700,
                    color: LearnScreen._onSurface,
                  ),
                ),
                TextSpan(
                  text: body,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12 * s,
                    color: LearnScreen._onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Topic {
  const _Topic({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.what,
    required this.dispose,
    required this.impact,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String what;
  final String dispose;
  final String impact;
}

const List<_Topic> _topics = [
  _Topic(
    title: 'Plastic Waste',
    subtitle: 'Bottles, wrappers, containers',
    icon: Icons.local_drink_rounded,
    color: Color(0xFF874E00),
    what: 'Single-use packaging like PET bottles, wrappers, and food containers.',
    dispose:
        'Rinse, crush flat, and place in the dry-recycling bin on plastic pickup day.',
    impact:
        'Takes 100+ years to decompose and fragments into microplastics polluting water.',
  ),
  _Topic(
    title: 'Paper Waste',
    subtitle: 'Cardboard, newspapers, office paper',
    icon: Icons.description_rounded,
    color: Color(0xFF575E52),
    what: 'Cardboard, magazines, newspapers, and clean office paper.',
    dispose:
        'Keep dry, flatten cardboard boxes, and bundle with paper-only waste.',
    impact:
        'Recycling 1 ton of paper saves ~17 trees and ~26,000 litres of water.',
  ),
  _Topic(
    title: 'Organic Waste',
    subtitle: 'Food scraps, garden trimmings',
    icon: Icons.eco_rounded,
    color: Color(0xFF2E7D32),
    what: 'Kitchen peels, leftovers, tea bags, garden clippings.',
    dispose:
        'Use a compost bin or the wet-waste collection on organic pickup day.',
    impact:
        'In landfills it releases methane — 25× more potent than CO₂.',
  ),
  _Topic(
    title: 'E-Waste',
    subtitle: 'Electronics, batteries, cables',
    icon: Icons.memory_rounded,
    color: Color(0xFF4A148C),
    what: 'Old phones, chargers, cables, earphones, batteries, small gadgets.',
    dispose:
        'Never mix with regular bins. Drop at certified e-waste collection points.',
    impact:
        'Contains lead, mercury and arsenic that contaminate soil & groundwater.',
  ),
  _Topic(
    title: 'Hazardous Waste',
    subtitle: 'Chemicals, medical, paints',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFB31B25),
    what: 'Cleaners, paints, pesticides, expired medicines, medical sharps.',
    dispose:
        'Seal separately and hand over at designated hazardous waste facilities.',
    impact:
        'Even small amounts can poison entire water supplies and ecosystems.',
  ),
];
