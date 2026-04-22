import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/mock_city_data.dart';
import '../services/pickup_prefs_service.dart';

class PickupPrefsScreen extends StatefulWidget {
  const PickupPrefsScreen({super.key});

  @override
  State<PickupPrefsScreen> createState() => _PickupPrefsScreenState();
}

class _PickupPrefsScreenState extends State<PickupPrefsScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainerLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  late PickupPrefs _working;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (!PickupPrefsService.instance.isInitialized) {
      await PickupPrefsService.instance.load();
    }
    if (!mounted) return;
    setState(() {
      _working = PickupPrefsService.instance.prefs;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await PickupPrefsService.instance.update(_working);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Pickup preferences saved.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _primary,
        ),
      );
      Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save preferences. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _toggleCategory(String category, bool enabled) {
    final next = List<String>.from(_working.enabledCategories);
    if (enabled) {
      if (!next.contains(category)) next.add(category);
    } else {
      next.remove(category);
    }
    setState(() {
      _working = _working.copyWith(enabledCategories: next);
    });
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _working.reminderTime,
    );
    if (picked == null) return;
    setState(() {
      _working = _working.copyWith(reminderTime: picked);
    });
  }

  Future<void> _pickQuietStart() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _working.quietHoursStart ?? const TimeOfDay(hour: 22, minute: 0),
    );
    if (picked == null) return;
    setState(() {
      _working = _working.copyWith(quietHoursStart: picked);
    });
  }

  Future<void> _pickQuietEnd() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _working.quietHoursEnd ?? const TimeOfDay(hour: 7, minute: 0),
    );
    if (picked == null) return;
    setState(() {
      _working = _working.copyWith(quietHoursEnd: picked);
    });
  }

  void _clearQuietHours() {
    setState(() {
      _working = _working.copyWith(quietHoursStart: null, quietHoursEnd: null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          if (_loading)
            const Center(child: CircularProgressIndicator(color: _primary))
          else
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20 * s,
                MediaQuery.paddingOf(context).top + 80 * s,
                20 * s,
                120 * s + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _intro(s),
                  SizedBox(height: 20 * s),
                  _categoriesCard(s),
                  SizedBox(height: 16 * s),
                  _timingCard(s),
                  SizedBox(height: 16 * s),
                  _quietHoursCard(s),
                  SizedBox(height: 24 * s),
                  _saveButton(s),
                ],
              ),
            ),
          _buildGlassHeader(context, s),
        ],
      ),
    );
  }

  Widget _intro(double s) {
    return Text(
      'Decide which pickups you want EcoSort to track for you. The '
      'countdown on the schedule screen shows the next pickup for a '
      'category you care about.',
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13 * s,
        height: 1.45,
        color: _onSurfaceVariant,
      ),
    );
  }

  Widget _categoriesCard(double s) {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: EdgeInsets.symmetric(vertical: 8 * s, horizontal: 6 * s),
      child: Column(
        children: [
          _sectionTitle('Categories', s),
          for (final category in kPickupCategories)
            _categoryTile(category, s),
        ],
      ),
    );
  }

  Widget _categoryTile(String category, double s) {
    final enabled = _working.enabledCategories.contains(category);
    final nextDay = nextPickupDayForCategory(category);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 10 * s),
      child: SwitchListTile(
        value: enabled,
        onChanged: (v) => _toggleCategory(category, v),
        activeThumbColor: _primary,
        contentPadding: EdgeInsets.zero,
        title: Text(
          category,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14 * s,
            fontWeight: FontWeight.w600,
            color: _onSurface,
          ),
        ),
        subtitle: Text(
          nextDay == 'Not scheduled'
              ? 'Not on the weekly schedule'
              : 'Next pickup: $nextDay',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12 * s,
            color: _onSurfaceVariant,
          ),
        ),
        secondary: Icon(
          iconForWasteType(category),
          color: colorForWasteType(category),
          size: 24 * s,
        ),
      ),
    );
  }

  Widget _timingCard(double s) {
    final time = _working.reminderTime;
    final timeLabel = MaterialLocalizations.of(context).formatTimeOfDay(time);

    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: EdgeInsets.symmetric(vertical: 8 * s, horizontal: 16 * s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Timing', s),
          SwitchListTile(
            value: _working.remindDayBefore,
            onChanged: (v) => setState(() {
              _working = _working.copyWith(remindDayBefore: v);
            }),
            activeThumbColor: _primary,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Remind me the day before',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14 * s,
                fontWeight: FontWeight.w600,
                color: _onSurface,
              ),
            ),
            subtitle: Text(
              'Otherwise reminders are sent on pickup day.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12 * s,
                color: _onSurfaceVariant,
              ),
            ),
          ),
          const Divider(height: 1, color: _surfaceContainerLow),
          ListTile(
            onTap: _pickReminderTime,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.schedule_rounded, color: _primary, size: 24 * s),
            title: Text(
              'Reminder time',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14 * s,
                fontWeight: FontWeight.w600,
                color: _onSurface,
              ),
            ),
            subtitle: Text(
              timeLabel,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12 * s,
                color: _onSurfaceVariant,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded,
                color: _onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _quietHoursCard(double s) {
    final loc = MaterialLocalizations.of(context);
    final start = _working.quietHoursStart;
    final end = _working.quietHoursEnd;
    final hasQuiet = start != null && end != null;

    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: EdgeInsets.symmetric(vertical: 8 * s, horizontal: 16 * s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Quiet hours (optional)', s),
          ListTile(
            onTap: _pickQuietStart,
            contentPadding: EdgeInsets.zero,
            leading:
                Icon(Icons.nightlight_round, color: _primary, size: 24 * s),
            title: Text(
              'Start',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14 * s,
                fontWeight: FontWeight.w600,
                color: _onSurface,
              ),
            ),
            subtitle: Text(
              start == null ? 'Not set' : loc.formatTimeOfDay(start),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12 * s,
                color: _onSurfaceVariant,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded,
                color: _onSurfaceVariant),
          ),
          const Divider(height: 1, color: _surfaceContainerLow),
          ListTile(
            onTap: _pickQuietEnd,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.wb_sunny_rounded, color: _primary, size: 24 * s),
            title: Text(
              'End',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14 * s,
                fontWeight: FontWeight.w600,
                color: _onSurface,
              ),
            ),
            subtitle: Text(
              end == null ? 'Not set' : loc.formatTimeOfDay(end),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12 * s,
                color: _onSurfaceVariant,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded,
                color: _onSurfaceVariant),
          ),
          if (hasQuiet)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _clearQuietHours,
                child: Text(
                  'Clear quiet hours',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    color: _primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String label, double s) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4 * s, 10 * s, 4 * s, 8 * s),
      child: Text(
        label,
        style: GoogleFonts.lexend(
          fontSize: 14 * s,
          fontWeight: FontWeight.w700,
          color: _onSurface,
        ),
      ),
    );
  }

  Widget _saveButton(double s) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _saving ? null : _save,
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          minimumSize: Size.fromHeight(52 * s),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: _saving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Text(
                'Save preferences',
                style: GoogleFonts.lexend(
                  fontWeight: FontWeight.w700,
                  fontSize: 15 * s,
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
                    'Pickup Reminders',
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
