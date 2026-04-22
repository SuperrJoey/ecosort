import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/app_page_route.dart';
import 'learn_screen.dart';

class DailyChallengeScreen extends StatelessWidget {
  const DailyChallengeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F9EA),
      appBar: AppBar(
        title: Text(
          'Daily Challenge',
          style: GoogleFonts.lexend(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16 * s, 8 * s, 16 * s, 24 * s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: EdgeInsets.all(20 * s),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28 * s),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF006A3C), Color(0xFF00A866)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x29006A3C),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10 * s,
                        vertical: 6 * s,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'TODAY ONLY',
                        style: GoogleFonts.lexend(
                          color: Colors.white,
                          fontSize: 10 * s,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(height: 14 * s),
                    Text(
                      'Plastic-Free Lunch Run',
                      style: GoogleFonts.lexend(
                        color: Colors.white,
                        fontSize: 28 * s,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8 * s),
                    Text(
                      'Avoid single-use plastic for one meal and scan one reusable or recyclable item.',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 13.5 * s,
                        height: 1.4,
                      ),
                    ),
                    SizedBox(height: 16 * s),
                    Row(
                      children: [
                        _ChallengeStat(label: 'Reward', value: '+40 pts', scale: s),
                        SizedBox(width: 10 * s),
                        _ChallengeStat(label: 'Bonus', value: 'Eco Badge', scale: s),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 18 * s),
              _ChallengePanel(
                scale: s,
                title: 'How to complete it',
                children: const [
                  'Pick a reusable bottle, container, or paper-based alternative.',
                  'Scan the item in EcoSort to log the action.',
                  'Use the disposal guidance to place it correctly after use.',
                ],
              ),
              SizedBox(height: 14 * s),
              _ChallengePanel(
                scale: s,
                title: 'Why it matters',
                children: const [
                  'Single-use plastics stay in circulation for decades.',
                  'Small daily habits are easier to stick with than one-off efforts.',
                  'Correct sorting keeps recyclable material cleaner and more valuable.',
                ],
              ),
              SizedBox(height: 16 * s),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    AppPageRoute(child: const LearnScreen()),
                  );
                },
                icon: const Icon(Icons.auto_stories_rounded),
                label: Text(
                  'Learn More',
                  style: GoogleFonts.lexend(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF006A3C),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 15 * s),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16 * s),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChallengePanel extends StatelessWidget {
  const _ChallengePanel({
    required this.scale,
    required this.title,
    required this.children,
  });

  final double scale;
  final String title;
  final List<String> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22 * scale),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.lexend(
              fontWeight: FontWeight.w700,
              fontSize: 18 * scale,
            ),
          ),
          SizedBox(height: 10 * scale),
          for (final item in children) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 4 * scale),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: Color(0xFF006A3C),
                  ),
                ),
                SizedBox(width: 8 * scale),
                Expanded(
                  child: Text(
                    item,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5 * scale,
                      height: 1.4,
                      color: const Color(0xFF364036),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10 * scale),
          ],
        ],
      ),
    );
  }
}

class _ChallengeStat extends StatelessWidget {
  const _ChallengeStat({
    required this.label,
    required this.value,
    required this.scale,
  });

  final String label;
  final String value;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(12 * scale),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(18 * scale),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 11 * scale,
              ),
            ),
            SizedBox(height: 4 * scale),
            Text(
              value,
              style: GoogleFonts.lexend(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16 * scale,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
