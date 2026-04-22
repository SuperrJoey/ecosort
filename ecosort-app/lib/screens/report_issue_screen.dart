import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/municipal_service.dart';
import '../services/report_service.dart';
import '../widgets/app_page_route.dart';
import 'my_reports_screen.dart';

class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _primaryContainer = Color(0xFF77F8AB);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _surfaceContainer = Color(0xFFE2EBDA);
  static const _surfaceContainerLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _error = Color(0xFFB31B25);

  static const _wasteCategories = <String>[
    'Plastic Waste',
    'Paper Waste',
    'Organic Waste',
    'E-Waste',
    'Hazardous Waste',
  ];

  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  IssueType _selectedType = IssueType.overflowingBin;
  String? _selectedCategory;
  bool _submitting = false;
  String? _submitError;
  bool _submitted = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      await ReportService.instance.submitReport(
        type: _selectedType,
        description: _descriptionController.text,
        city: MunicipalService.instance.currentCity,
        category: _selectedCategory,
        locationNote: _locationController.text,
      );
      if (!mounted) return;
      setState(() {
        _submitted = true;
        _submitting = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = _friendlyError(error);
        _submitting = false;
      });
    }
  }

  String _friendlyError(Object error) {
    if (error is StateError) return error.message;
    return 'Could not submit your report. Please try again.';
  }

  void _resetForAnother() {
    _formKey.currentState?.reset();
    _descriptionController.clear();
    _locationController.clear();
    setState(() {
      _selectedType = IssueType.overflowingBin;
      _selectedCategory = null;
      _submitError = null;
      _submitted = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(
                top: 56 * s,
                left: 16 * s,
                right: 16 * s,
                bottom: 16 * s,
              ),
              child: _submitted
                  ? _buildSuccessState(context, s)
                  : _buildForm(context, s),
            ),
          ),
          _buildGlassHeader(context, s),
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
                    'Report an Issue',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.lexend(
                      fontSize: 20 * s,
                      fontWeight: FontWeight.w700,
                      color: _primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      AppPageRoute(child: const MyReportsScreen()),
                    );
                  },
                  icon: Icon(
                    Icons.inbox_rounded,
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

  Widget _buildForm(BuildContext context, double s) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: EdgeInsets.only(top: 20 * s, bottom: 40 * s),
        children: [
          _buildHeroBanner(s),
          SizedBox(height: 24 * s),
          _sectionLabel('What happened?', s),
          SizedBox(height: 10 * s),
          _buildTypeChips(s),
          SizedBox(height: 24 * s),
          _sectionLabel('Describe the issue', s),
          SizedBox(height: 10 * s),
          _buildDescriptionField(s),
          SizedBox(height: 24 * s),
          _sectionLabel('Waste type (optional)', s),
          SizedBox(height: 10 * s),
          _buildCategoryChips(s),
          SizedBox(height: 24 * s),
          _sectionLabel('Where is it? (optional)', s),
          SizedBox(height: 10 * s),
          _buildLocationField(s),
          SizedBox(height: 28 * s),
          if (_submitError != null) ...[
            _buildErrorCard(_submitError!, s),
            SizedBox(height: 16 * s),
          ],
          _buildSubmitButton(s),
          SizedBox(height: 12 * s),
          Text(
            'Your report goes to the municipal authority queue along with '
            'your EcoSort account for follow-up.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              color: _onSurfaceVariant,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(double s) {
    return Container(
      padding: EdgeInsets.all(18 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primary, Color(0xFF005C34)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33006A3C),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12 * s),
            decoration: BoxDecoration(
              color: _primaryContainer.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.campaign_rounded,
              color: _primaryContainer,
              size: 26 * s,
            ),
          ),
          SizedBox(width: 14 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Flag it to the authority',
                  style: GoogleFonts.lexend(
                    fontSize: 16 * s,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4 * s),
                Text(
                  'Reports help your city plan routes, fix overflows, '
                  'and act on hazardous spills faster.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12 * s,
                    color: Colors.white.withValues(alpha: 0.85),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, double s) {
    return Text(
      text,
      style: GoogleFonts.lexend(
        fontSize: 15 * s,
        fontWeight: FontWeight.w700,
        color: _onSurface,
      ),
    );
  }

  Widget _buildTypeChips(double s) {
    return Wrap(
      spacing: 10 * s,
      runSpacing: 10 * s,
      children: IssueType.values.map((type) {
        final selected = type == _selectedType;
        return GestureDetector(
          onTap: () => setState(() => _selectedType = type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: 14 * s,
              vertical: 10 * s,
            ),
            decoration: BoxDecoration(
              color: selected ? _primary : _surfaceContainerLowest,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: selected ? _primary : _surfaceContainer,
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _iconForType(type),
                  size: 16 * s,
                  color: selected ? Colors.white : _primary,
                ),
                SizedBox(width: 6 * s),
                Text(
                  type.displayLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13 * s,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : _onSurface,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryChips(double s) {
    return Wrap(
      spacing: 8 * s,
      runSpacing: 8 * s,
      children: _wasteCategories.map((cat) {
        final selected = cat == _selectedCategory;
        return GestureDetector(
          onTap: () => setState(
            () => _selectedCategory = selected ? null : cat,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: 12 * s,
              vertical: 8 * s,
            ),
            decoration: BoxDecoration(
              color: selected ? _primaryContainer : _surfaceContainerLow,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: selected ? _primary : _surfaceContainer,
                width: 1,
              ),
            ),
            child: Text(
              cat,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12 * s,
                fontWeight: FontWeight.w600,
                color: selected ? _primary : _onSurfaceVariant,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDescriptionField(double s) {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _surfaceContainer),
      ),
      child: TextFormField(
        controller: _descriptionController,
        minLines: 4,
        maxLines: 8,
        maxLength: 500,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14 * s,
          color: _onSurface,
          height: 1.4,
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (text.isEmpty) return 'Add a short description.';
          if (text.length < 10) return 'A little more detail helps, please.';
          return null;
        },
        decoration: InputDecoration(
          contentPadding: EdgeInsets.symmetric(
            horizontal: 14 * s,
            vertical: 14 * s,
          ),
          hintText: 'e.g. Bin overflowing near MIT Gate since last evening.',
          hintStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14 * s,
            color: _onSurfaceVariant,
          ),
          border: InputBorder.none,
          counterStyle: GoogleFonts.plusJakartaSans(
            fontSize: 11 * s,
            color: _onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildLocationField(double s) {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _surfaceContainer),
      ),
      child: TextFormField(
        controller: _locationController,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14 * s,
          color: _onSurface,
        ),
        decoration: InputDecoration(
          contentPadding: EdgeInsets.symmetric(
            horizontal: 14 * s,
            vertical: 14 * s,
          ),
          hintText: 'Landmark, street, or block (optional)',
          hintStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14 * s,
            color: _onSurfaceVariant,
          ),
          prefixIcon: Icon(
            Icons.place_outlined,
            color: _primary,
            size: 20 * s,
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildErrorCard(String message, double s) {
    return Container(
      padding: EdgeInsets.all(14 * s),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: _error, size: 20 * s),
          SizedBox(width: 10 * s),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13 * s,
                color: _error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(double s) {
    return SizedBox(
      height: 54 * s,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: _submitting ? null : _submit,
        child: _submitting
            ? SizedBox(
                width: 22 * s,
                height: 22 * s,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : Text(
                'Submit report',
                style: GoogleFonts.lexend(
                  fontSize: 16 * s,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildSuccessState(BuildContext context, double s) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 40 * s),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96 * s,
              height: 96 * s,
              decoration: const BoxDecoration(
                color: _primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 56,
                color: _primary,
              ),
            ),
            SizedBox(height: 24 * s),
            Text(
              'Report submitted',
              style: GoogleFonts.lexend(
                fontSize: 24 * s,
                fontWeight: FontWeight.w800,
                color: _onSurface,
              ),
            ),
            SizedBox(height: 10 * s),
            Text(
              "Thanks for flagging this. We've sent it to the "
              '${MunicipalService.instance.policy.displayName} authority '
              'queue. You can track progress under "My Reports".',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14 * s,
                color: _onSurfaceVariant,
                height: 1.45,
              ),
            ),
            SizedBox(height: 28 * s),
            SizedBox(
              width: double.infinity,
              height: 52 * s,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    AppPageRoute(child: const MyReportsScreen()),
                  );
                },
                child: Text(
                  'View my reports',
                  style: GoogleFonts.lexend(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            SizedBox(height: 12 * s),
            SizedBox(
              width: double.infinity,
              height: 52 * s,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primary,
                  side: const BorderSide(color: _primary, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: _resetForAnother,
                child: Text(
                  'Report another issue',
                  style: GoogleFonts.lexend(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(height: 10 * s),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(
                'Back',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14 * s,
                  fontWeight: FontWeight.w600,
                  color: _onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForType(IssueType type) {
    return switch (type) {
      IssueType.illegalDumping => Icons.block_rounded,
      IssueType.missedPickup => Icons.local_shipping_rounded,
      IssueType.overflowingBin => Icons.delete_sweep_rounded,
      IssueType.hazardousSpill => Icons.warning_amber_rounded,
      IssueType.other => Icons.report_problem_rounded,
    };
  }
}

