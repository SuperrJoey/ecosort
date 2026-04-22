import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/municipal_service.dart';
import '../../services/pickup_prefs_service.dart';

/// Admin-only editor for the active city's `municipal_policies`
/// document. Lets an admin edit both:
///   - the weekday -> category pickup schedule (7 rows)
///   - the category -> instruction disposal rules (5 rows)
class PolicyEditorScreen extends StatefulWidget {
  const PolicyEditorScreen({super.key});

  @override
  State<PolicyEditorScreen> createState() => _PolicyEditorScreenState();
}

class _PolicyEditorScreenState extends State<PolicyEditorScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  /// Sentinel for "this weekday has no pickup at all".
  static const String _noPickup = '__no_pickup__';

  static const List<String> _categoryOptions = [
    _noPickup,
    ...kPickupCategories,
  ];

  late Map<String, String> _schedule; // day -> category (or _noPickup)
  late Map<String, TextEditingController> _ruleControllers;
  bool _saving = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final policy = MunicipalService.instance.policy;

    _schedule = {
      for (final day in kWeekdayNames)
        day: policy.pickupSchedule[day] ?? _noPickup,
    };

    _ruleControllers = {
      for (final category in kPickupCategories)
        category:
            TextEditingController(text: policy.rules[category] ?? ''),
    };
    for (final controller in _ruleControllers.values) {
      controller.addListener(() {
        if (!_dirty) setState(() => _dirty = true);
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _ruleControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final policy = MunicipalService.instance.policy;
      final nextSchedule = <String, String>{};
      _schedule.forEach((day, value) {
        if (value != _noPickup) nextSchedule[day] = value;
      });
      final nextRules = <String, String>{};
      _ruleControllers.forEach((category, controller) {
        final text = controller.text.trim();
        if (text.isNotEmpty) nextRules[category] = text;
      });

      final updated = policy.copyWith(
        pickupSchedule: nextSchedule,
        rules: nextRules,
      );
      await MunicipalService.instance.savePolicy(updated);

      if (!mounted) return;
      setState(() => _dirty = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Municipal policy saved.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _primary,
        ),
      );
      Navigator.of(context).maybePop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Save failed: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);
    final cityId = MunicipalService.instance.currentCity;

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
                _badge(cityId, s),
                SizedBox(height: 16 * s),
                _scheduleCard(s),
                SizedBox(height: 16 * s),
                _rulesCard(s),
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

  Widget _badge(String cityId, double s) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 6 * s),
      decoration: BoxDecoration(
        color: _primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.location_city_rounded, color: _primary, size: 16 * s),
          SizedBox(width: 6 * s),
          Text(
            'City: $cityId',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              fontWeight: FontWeight.w700,
              color: _primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scheduleCard(double s) {
    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Weekly pickup schedule',
            subtitle:
                'Choose which waste category is collected on each weekday.',
            s: s,
          ),
          SizedBox(height: 12 * s),
          for (final day in kWeekdayNames) _dayRow(day, s),
        ],
      ),
    );
  }

  Widget _dayRow(String day, double s) {
    final value = _schedule[day] ?? _noPickup;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6 * s),
      child: Row(
        children: [
          SizedBox(
            width: 96 * s,
            child: Text(
              day,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14 * s,
                fontWeight: FontWeight.w600,
                color: _onSurface,
              ),
            ),
          ),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: value,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12 * s,
                  vertical: 10 * s,
                ),
                filled: true,
                fillColor: const Color(0xFFF4F9F1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              items: [
                for (final option in _categoryOptions)
                  DropdownMenuItem<String>(
                    value: option,
                    child: Text(
                      option == _noPickup ? 'No pickup' : option,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13 * s,
                        color: _onSurface,
                      ),
                    ),
                  ),
              ],
              onChanged: (next) {
                if (next == null) return;
                setState(() {
                  _schedule[day] = next;
                  _dirty = true;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _rulesCard(double s) {
    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            title: 'Disposal rules',
            subtitle:
                'Plain-language guidance shown to users after a scan.',
            s: s,
          ),
          SizedBox(height: 12 * s),
          for (final category in kPickupCategories) _ruleRow(category, s),
        ],
      ),
    );
  }

  Widget _ruleRow(String category, double s) {
    final controller = _ruleControllers[category]!;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8 * s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            category,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13 * s,
              fontWeight: FontWeight.w700,
              color: _onSurface,
            ),
          ),
          SizedBox(height: 6 * s),
          TextField(
            controller: controller,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'e.g. Use green bin. Pickup every Tuesday.',
              hintStyle: GoogleFonts.plusJakartaSans(
                fontSize: 13 * s,
                color: _onSurfaceVariant.withValues(alpha: 0.7),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12 * s,
                vertical: 10 * s,
              ),
              filled: true,
              fillColor: const Color(0xFFF4F9F1),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13 * s,
              color: _onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String subtitle,
    required double s,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.lexend(
            fontSize: 16 * s,
            fontWeight: FontWeight.w700,
            color: _onSurface,
          ),
        ),
        SizedBox(height: 4 * s),
        Text(
          subtitle,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12 * s,
            height: 1.4,
            color: _onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _saveButton(double s) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _saving || !_dirty ? null : _save,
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
                _dirty ? 'Save policy' : 'No changes',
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
                    'Municipal policy',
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
