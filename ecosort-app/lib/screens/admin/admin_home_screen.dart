import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/admin_service.dart';
import '../../widgets/app_page_route.dart';
import 'admin_reports_screen.dart';
import 'policy_editor_screen.dart';

/// Landing page for signed-in admins. Hidden from the profile menu
/// unless [AdminService.isAdmin] resolves to true.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20 * s,
              MediaQuery.paddingOf(context).top + 80 * s,
              20 * s,
              40 * s + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Admin tools',
                  style: GoogleFonts.lexend(
                    fontSize: 24 * s,
                    fontWeight: FontWeight.w800,
                    color: _onSurface,
                  ),
                ),
                SizedBox(height: 6 * s),
                Text(
                  'You are signed in with admin privileges. Changes you '
                  'make here apply to every EcoSort user.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13 * s,
                    height: 1.45,
                    color: _onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 24 * s),
                _tile(
                  context: context,
                  scale: s,
                  icon: Icons.event_note_rounded,
                  title: 'Municipal policy',
                  subtitle:
                      'Edit the weekly pickup schedule and disposal rules '
                      'for the active city.',
                  onTap: () => Navigator.of(context).push(
                    AppPageRoute(child: const PolicyEditorScreen()),
                  ),
                ),
                SizedBox(height: 14 * s),
                _tile(
                  context: context,
                  scale: s,
                  icon: Icons.inbox_rounded,
                  title: 'Issue reports',
                  subtitle:
                      'Review citizen-submitted reports and update their '
                      'status (acknowledged / resolved).',
                  onTap: () => Navigator.of(context).push(
                    AppPageRoute(child: const AdminReportsScreen()),
                  ),
                ),
              ],
            ),
          ),
          _buildGlassHeader(context, s),
        ],
      ),
    );
  }

  Widget _tile({
    required BuildContext context,
    required double scale,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: EdgeInsets.all(18 * scale),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12 * scale),
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: _primary, size: 22 * scale),
              ),
              SizedBox(width: 14 * scale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.lexend(
                        fontSize: 15 * scale,
                        fontWeight: FontWeight.w700,
                        color: _onSurface,
                      ),
                    ),
                    SizedBox(height: 4 * scale),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12 * scale,
                        height: 1.4,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: _onSurfaceVariant,
                size: 22 * scale,
              ),
            ],
          ),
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
                    'Admin',
                    style: GoogleFonts.lexend(
                      fontSize: 18 * s,
                      fontWeight: FontWeight.w700,
                      color: _primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
