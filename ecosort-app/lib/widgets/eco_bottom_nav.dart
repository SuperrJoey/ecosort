import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EcoBottomNav extends StatelessWidget {
  const EcoBottomNav({
    super.key,
    required this.scale,
    required this.activeLabel,
    required this.onHome,
    required this.onSchedule,
    required this.onScan,
    required this.onRewards,
    required this.onProfile,
  });

  final double scale;
  final String activeLabel;
  final VoidCallback onHome;
  final VoidCallback onSchedule;
  final VoidCallback onScan;
  final VoidCallback onRewards;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(46)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xF2F2F9EA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(46)),
            border: Border(
              top: BorderSide(color: Color(0x26006A3C), width: 0.6),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 24,
                offset: Offset(0, -6),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(
            18 * scale,
            10 * scale,
            18 * scale,
            16 * scale + safeBottom,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _EcoBottomNavItem(
                icon: Icons.home_rounded,
                label: 'HOME',
                active: activeLabel == 'HOME',
                onTap: onHome,
                scale: scale,
              ),
              _EcoBottomNavItem(
                icon: Icons.calendar_month_rounded,
                label: 'SCHEDULE',
                active: activeLabel == 'SCHEDULE',
                onTap: onSchedule,
                scale: scale,
              ),
              _EcoBottomNavItem(
                icon: Icons.qr_code_scanner_rounded,
                label: 'SCAN',
                active: activeLabel == 'SCAN',
                onTap: onScan,
                scale: scale,
              ),
              _EcoBottomNavItem(
                icon: Icons.workspace_premium_rounded,
                label: 'REWARDS',
                active: activeLabel == 'REWARDS',
                onTap: onRewards,
                scale: scale,
              ),
              _EcoBottomNavItem(
                icon: Icons.person_rounded,
                label: 'PROFILE',
                active: activeLabel == 'PROFILE',
                onTap: onProfile,
                scale: scale,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EcoBottomNavItem extends StatelessWidget {
  const _EcoBottomNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.active,
    required this.scale,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final activeWidget = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 11 * scale,
        vertical: 7 * scale,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: const LinearGradient(
          colors: [Color(0xFF006A3C), Color(0xFF68EA9E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18 * scale),
          SizedBox(height: 1 * scale),
          Text(
            label,
            style: GoogleFonts.lexend(
              color: Colors.white,
              fontSize: 8.5 * scale,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    final inactiveWidget = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0x99006A3C), size: 18 * scale),
        SizedBox(height: 2 * scale),
        Text(
          label,
          style: GoogleFonts.lexend(
            color: const Color(0x99006A3C),
            fontSize: 8.5 * scale,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: active ? activeWidget : inactiveWidget,
    );
  }
}
