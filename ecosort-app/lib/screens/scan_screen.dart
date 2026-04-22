import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../data/mock_city_data.dart';
import '../models/classification_result.dart';
import '../services/classifier_service.dart';
import '../services/firestore_service.dart';
import '../widgets/add_to_pickup_sheet.dart';
import '../widgets/category_badge.dart';

const Map<String, String> _labelToCategory = {
  'plastic': 'Plastic Waste',
  'paper': 'Paper Waste',
  'hazardous': 'Hazardous Waste',
  'organic': 'Organic Waste',
  'e-waste': 'E-Waste',
};

typedef _CandidateCategory = ({String category, double confidence});

const double _ambiguityMarginThreshold = 0.12;

String _toCategory(String label) {
  return _labelToCategory[label.toLowerCase()] ?? label;
}

String _confidenceTone(double confidence, bool needsConfirmation) {
  if (needsConfirmation) return 'Needs confirmation';
  if (confidence >= 0.85) return 'Very sure';
  if (confidence >= 0.65) return 'Likely match';
  return 'Low confidence';
}

class ScanScreen extends StatefulWidget {
  final String city;

  const ScanScreen({super.key, required this.city});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final ClassifierService _classifier = ClassifierService();
  File? _selectedImage;
  ClassificationResult? _result;
  String? _cityInstruction;
  String? _nextPickupMessage;
  int _pointsEarned = 0;
  bool _correctToday = false;
  String? _errorMessage;
  bool _isUploading = false;
  bool _showSuccess = false;
  bool _isSaving = false;
  double? _topConfidence;
  bool _needsConfirmation = false;
  List<_CandidateCategory> _candidateCategories = const [];

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _imagePicker.pickImage(source: source);
      if (file == null) return;
      setState(() {
        _selectedImage = File(file.path);
        _result = null;
        _cityInstruction = null;
        _nextPickupMessage = null;
        _pointsEarned = 0;
        _correctToday = false;
        _errorMessage = null;
        _showSuccess = false;
        _topConfidence = null;
        _needsConfirmation = false;
        _candidateCategories = const [];
      });
    } catch (_) {
      setState(() {
        _errorMessage = 'Failed to pick image. Please try again.';
      });
    }
  }

  Future<void> _uploadAndClassify() async {
    if (_selectedImage == null) {
      setState(() {
        _errorMessage = 'Please select an image first.';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _result = null;
      _cityInstruction = null;
      _nextPickupMessage = null;
      _pointsEarned = 0;
      _correctToday = false;
      _errorMessage = null;
      _showSuccess = false;
      _topConfidence = null;
      _needsConfirmation = false;
      _candidateCategories = const [];
    });

    try {
      final prediction = await _classifier.classify(_selectedImage!);
      final sortedCandidates = prediction.scores.entries
          .map(
            (entry) => (
              category: _toCategory(entry.key),
              confidence: entry.value,
            ),
          )
          .toList()
        ..sort((a, b) => b.confidence.compareTo(a.confidence));

      final candidateCategories = <_CandidateCategory>[];
      for (final candidate in sortedCandidates) {
        final alreadyIncluded = candidateCategories.any(
          (existing) => existing.category == candidate.category,
        );
        if (!alreadyIncluded) {
          candidateCategories.add(candidate);
        }
        if (candidateCategories.length == 2) break;
      }

      final fallbackCategory = _toCategory(prediction.label);
      final primaryCandidate = candidateCategories.isNotEmpty
          ? candidateCategories.first
          : (
              category: fallbackCategory,
              confidence: prediction.confidence,
            );
      final secondaryCandidate = candidateCategories.length > 1
          ? candidateCategories[1]
          : null;
      final needsConfirmation = secondaryCandidate != null &&
          (primaryCandidate.confidence - secondaryCandidate.confidence) <
              _ambiguityMarginThreshold;

      _applyResolvedCategory(
        category: primaryCandidate.category,
        confidence: primaryCandidate.confidence,
        candidateCategories: candidateCategories.isNotEmpty
            ? candidateCategories
            : [primaryCandidate],
        needsConfirmation: needsConfirmation,
      );

      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      setState(() {
        _showSuccess = true;
      });
    } catch (error) {
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  void _applyResolvedCategory({
    required String category,
    required double confidence,
    required List<_CandidateCategory> candidateCategories,
    required bool needsConfirmation,
  }) {
    final instructions = needsConfirmation
        ? 'Top matches are close. Please confirm the right category.'
        : 'Confidence: ${(confidence * 100).toStringAsFixed(1)}%';
    final result = ClassificationResult(
      category: category,
      instructions: instructions,
    );
    final cityInstruction = instructionForCity(
      city: widget.city,
      category: result.category,
      fallback: result.instructions,
    );
    final nextPickupDay = nextPickupDayForCategory(result.category);
    final todayCategory = pickupForToday();
    final isCorrectToday = todayCategory == result.category;
    final pointsEarned = isCorrectToday ? 15 : 10;

    if (!mounted) return;
    setState(() {
      _result = result;
      _cityInstruction = cityInstruction;
      _nextPickupMessage = 'Next pickup for this waste: $nextPickupDay';
      _pointsEarned = pointsEarned;
      _correctToday = isCorrectToday;
      _topConfidence = confidence;
      _needsConfirmation = needsConfirmation;
      _candidateCategories = candidateCategories;
    });
  }

  Future<void> _handleDoneTap() async {
    if (_result == null || _isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await FirestoreService.instance.saveScan(
        category: _result!.category,
        pointsEarned: _pointsEarned,
        correctToday: _correctToday,
        city: widget.city,
        instruction: _cityInstruction ?? _result!.instructions,
        confidence: _topConfidence ?? 0,
      );
    } catch (error) {
      // Keep terminal-visible logs for sync failures instead of UI banners.
      debugPrint('Firestore sync failed while saving scan: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop({
      'scanned': true,
      'pointsEarned': _pointsEarned,
      'correctToday': _correctToday,
      'category': _result!.category,
      'confidence': _topConfidence,
    });
  }

  Future<void> _handleAddToPickupTap() async {
    final category = _result?.category;
    if (category == null) return;
    final instruction = _cityInstruction ?? _result!.instructions;
    final item = await showAddToPickupSheet(
      context,
      category: category,
      instruction: instruction,
    );
    if (!mounted || item == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Added ${item.quantityLabel} of ${item.category} to your next '
          'pickup.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.84, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F9EA),
      appBar: AppBar(
        title: Text(
          'Scan Waste',
          style: GoogleFonts.lexend(fontWeight: FontWeight.w700),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: -120,
              right: -70,
              child: Container(
                width: 260,
                height: 260,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x3377F8AB),
                ),
              ),
            ),
            Positioned(
              top: 200,
              left: -80,
              child: Container(
                width: 210,
                height: 210,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x1A006A3C),
                ),
              ),
            ),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16 * s, 8 * s, 16 * s, 20 * s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeroCard(city: widget.city, scale: s),
                  SizedBox(height: 14 * s),
                  _ImagePickerActions(
                    scale: s,
                    onGallery: () => _pickImage(ImageSource.gallery),
                    onCamera: () => _pickImage(ImageSource.camera),
                  ),
                  SizedBox(height: 12 * s),
                  _ImagePreviewCard(selectedImage: _selectedImage, scale: s),
                  SizedBox(height: 12 * s),
                  FilledButton.icon(
                    onPressed: _isUploading ? null : _uploadAndClassify,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      _isUploading ? 'Classifying...' : 'Classify This Waste',
                      style: GoogleFonts.lexend(fontWeight: FontWeight.w600),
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
                  SizedBox(height: 10 * s),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _isUploading
                        ? Container(
                            key: const ValueKey('loading-state'),
                            padding: EdgeInsets.all(14 * s),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18 * s),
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
                                  'Analyzing image and checking pickup schedule...',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5 * s,
                                    color: const Color(0xFF575E52),
                                  ),
                                ),
                                SizedBox(height: 10 * s),
                                const LinearProgressIndicator(minHeight: 6),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  if (_errorMessage != null) ...[
                    SizedBox(height: 8 * s),
                    _StatusMessageCard(
                      message: _errorMessage!,
                      icon: Icons.error_outline_rounded,
                      background: const Color(0xFFFFECEC),
                      foreground: const Color(0xFFB3261E),
                      scale: s,
                    ),
                  ],
                  if (_result != null) ...[
                    SizedBox(height: 10 * s),
                    _ResultCard(
                      result: _result!,
                      cityInstruction: _cityInstruction,
                      nextPickupMessage: _nextPickupMessage,
                      pointsEarned: _pointsEarned,
                      correctToday: _correctToday,
                      showSuccess: _showSuccess,
                      confidence: _topConfidence ?? 0,
                      needsConfirmation: _needsConfirmation,
                      candidateCategories: _candidateCategories,
                      scale: s,
                      onCandidateSelected: (candidate) {
                        _applyResolvedCategory(
                          category: candidate.category,
                          confidence: candidate.confidence,
                          candidateCategories: _candidateCategories,
                          needsConfirmation: false,
                        );
                      },
                      onReminderTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Reminder set for next pickup day.'),
                          ),
                        );
                      },
                      isSaving: _isSaving,
                      onDoneTap: _handleDoneTap,
                      onAddToPickupTap: _handleAddToPickupTap,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.city, required this.scale});

  final String city;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18 * scale),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24 * scale),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF006A3C), Color(0xFF005C34)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26006A3C),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -52,
            top: -44,
            child: Container(
              width: 140,
              height: 140,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x3377F8AB),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SMART SORTING',
                style: GoogleFonts.lexend(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 10.5 * scale,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 7 * scale),
              Text(
                'Scan in seconds,\nsort with confidence.',
                style: GoogleFonts.lexend(
                  color: Colors.white,
                  fontSize: 27 * scale,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 11 * scale),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 11 * scale,
                  vertical: 8 * scale,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      color: const Color(0xFFCBFFD8),
                      size: 16 * scale,
                    ),
                    SizedBox(width: 6 * scale),
                    Text(
                      city,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5 * scale,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ImagePickerActions extends StatelessWidget {
  const _ImagePickerActions({
    required this.scale,
    required this.onGallery,
    required this.onCamera,
  });

  final double scale;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12 * scale),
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
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: onGallery,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(
                'Choose Photo',
                style: GoogleFonts.lexend(fontWeight: FontWeight.w600),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF006A3C),
                padding: EdgeInsets.symmetric(vertical: 13 * scale),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14 * scale),
                ),
              ),
            ),
          ),
          SizedBox(width: 10 * scale),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onCamera,
              icon: const Icon(Icons.photo_camera_rounded),
              label: Text(
                'Use Camera',
                style: GoogleFonts.lexend(fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF006A3C),
                side: const BorderSide(color: Color(0xFF006A3C), width: 1.2),
                padding: EdgeInsets.symmetric(vertical: 13 * scale),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14 * scale),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePreviewCard extends StatelessWidget {
  const _ImagePreviewCard({required this.selectedImage, required this.scale});

  final File? selectedImage;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12 * scale),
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
      child: Container(
        height: 262 * scale,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16 * scale),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF6FBF2), Color(0xFFEAF3E4)],
          ),
          border: Border.all(color: const Color(0xFFCFE3C7)),
        ),
        child: selectedImage == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.document_scanner_outlined,
                      size: 34 * scale,
                      color: const Color(0xFF6A7A67),
                    ),
                    SizedBox(height: 8 * scale),
                    Text(
                      'No image selected yet',
                      style: GoogleFonts.lexend(
                        color: const Color(0xFF3A4339),
                        fontWeight: FontWeight.w600,
                        fontSize: 14 * scale,
                      ),
                    ),
                    SizedBox(height: 3 * scale),
                    Text(
                      'Use a clear, well-lit photo for better results',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF575E52),
                        fontSize: 12.3 * scale,
                      ),
                    ),
                  ],
                ),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(16 * scale),
                child: Image.file(
                  selectedImage!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
      ),
    );
  }
}

class _StatusMessageCard extends StatelessWidget {
  const _StatusMessageCard({
    required this.message,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.scale,
  });

  final String message;
  final IconData icon;
  final Color background;
  final Color foreground;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14 * scale),
      ),
      padding: EdgeInsets.all(12 * scale),
      child: Row(
        children: [
          Icon(icon, color: foreground, size: 20 * scale),
          SizedBox(width: 8 * scale),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.plusJakartaSans(
                color: foreground,
                fontSize: 13.2 * scale,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.cityInstruction,
    required this.nextPickupMessage,
    required this.pointsEarned,
    required this.correctToday,
    required this.showSuccess,
    required this.confidence,
    required this.needsConfirmation,
    required this.candidateCategories,
    required this.scale,
    required this.onCandidateSelected,
    required this.onReminderTap,
    required this.isSaving,
    required this.onDoneTap,
    required this.onAddToPickupTap,
  });

  final ClassificationResult result;
  final String? cityInstruction;
  final String? nextPickupMessage;
  final int pointsEarned;
  final bool correctToday;
  final bool showSuccess;
  final double confidence;
  final bool needsConfirmation;
  final List<_CandidateCategory> candidateCategories;
  final double scale;
  final ValueChanged<_CandidateCategory> onCandidateSelected;
  final VoidCallback onReminderTap;
  final bool isSaving;
  final Future<void> Function() onDoneTap;
  final Future<void> Function() onAddToPickupTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24 * scale),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF9FFFD), Color(0xFFE9F4EC)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A006A3C),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: EdgeInsets.all(16 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Classification Result',
                style: GoogleFonts.lexend(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2A3127),
                ),
              ),
              const Spacer(),
              CategoryBadge(category: result.category),
            ],
          ),
          SizedBox(height: 12 * scale),
          AnimatedScale(
            scale: showSuccess ? 1 : 0.88,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: const Color(0xFF006A3C),
                  size: 27 * scale,
                ),
                SizedBox(width: 8 * scale),
                Expanded(
                  child: Text(
                    result.category,
                    style: GoogleFonts.lexend(
                      fontSize: 22 * scale,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E2820),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10 * scale),
          _InfoLine(
            icon: Icons.psychology_alt_rounded,
            iconColor: needsConfirmation
                ? const Color(0xFFD97706)
                : const Color(0xFF006A3C),
            text:
                'AI confidence: ${(confidence * 100).toStringAsFixed(1)}% • ${_confidenceTone(confidence, needsConfirmation)}',
            scale: scale,
          ),
          if (candidateCategories.length > 1) ...[
            SizedBox(height: 8 * scale),
            _InfoLine(
              icon: Icons.insights_rounded,
              text:
                  'Runner-up: ${candidateCategories[1].category} (${(candidateCategories[1].confidence * 100).toStringAsFixed(1)}%)',
              scale: scale,
            ),
          ],
          SizedBox(height: 10 * scale),
          Text(
            cityInstruction ?? result.instructions,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5 * scale,
              height: 1.42,
              color: const Color(0xFF364036),
            ),
          ),
          if (needsConfirmation && candidateCategories.length > 1) ...[
            SizedBox(height: 14 * scale),
            Container(
              padding: EdgeInsets.all(14 * scale),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E8),
                borderRadius: BorderRadius.circular(18 * scale),
                border: Border.all(color: const Color(0xFFF2C46D)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.help_outline_rounded,
                        size: 20 * scale,
                        color: const Color(0xFFD97706),
                      ),
                      SizedBox(width: 8 * scale),
                      Text(
                        'Please confirm the match',
                        style: GoogleFonts.lexend(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF7C5300),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8 * scale),
                  Text(
                    'The top two predictions are very close, so your choice will help us use the right disposal guidance.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.8 * scale,
                      height: 1.4,
                      color: const Color(0xFF6E5B2E),
                    ),
                  ),
                  SizedBox(height: 12 * scale),
                  Wrap(
                    spacing: 8 * scale,
                    runSpacing: 8 * scale,
                    children: candidateCategories.take(2).map((candidate) {
                      final isSelected = candidate.category == result.category;
                      return ChoiceChip(
                        selected: isSelected,
                        onSelected: (_) => onCandidateSelected(candidate),
                        selectedColor: const Color(0xFF006A3C),
                        backgroundColor: Colors.white,
                        labelStyle: GoogleFonts.lexend(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF2A3127),
                          fontWeight: FontWeight.w600,
                        ),
                        label: Text(
                          '${candidate.category} ${(candidate.confidence * 100).toStringAsFixed(0)}%',
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
          if (nextPickupMessage != null) ...[
            SizedBox(height: 12 * scale),
            _InfoLine(
              icon: Icons.event_note_rounded,
              text: nextPickupMessage!,
              scale: scale,
            ),
            SizedBox(height: 7 * scale),
            _InfoLine(
              icon: Icons.stars_rounded,
              iconColor: const Color(0xFFF59E0B),
              text: 'Points this scan: +$pointsEarned',
              scale: scale,
            ),
            if (correctToday)
              Padding(
                padding: EdgeInsets.only(top: 6 * scale),
                child: Text(
                  'Bonus +5: matched today\'s pickup category!',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.8 * scale,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F7B6C),
                  ),
                ),
              ),
            SizedBox(height: 11 * scale),
            OutlinedButton.icon(
              onPressed: onReminderTap,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(
                'Set Reminder',
                style: GoogleFonts.lexend(fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF006A3C),
                side: const BorderSide(color: Color(0xFF006A3C), width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12 * scale),
                ),
              ),
            ),
          ],
          SizedBox(height: 14 * scale),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSaving ? null : () => onAddToPickupTap(),
                  icon: const Icon(Icons.local_shipping_rounded),
                  label: Text(
                    'Add to pickup',
                    style: GoogleFonts.lexend(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF006A3C),
                    padding: EdgeInsets.symmetric(vertical: 12 * scale),
                    side: const BorderSide(
                      color: Color(0xFF006A3C),
                      width: 1.4,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12 * scale),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10 * scale),
              FilledButton.icon(
                onPressed: isSaving ? null : () => onDoneTap(),
                icon: const Icon(Icons.done_all_rounded),
                label: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Done',
                        style:
                            GoogleFonts.lexend(fontWeight: FontWeight.w600),
                      ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF006A3C),
                  padding: EdgeInsets.symmetric(
                      horizontal: 18 * scale, vertical: 12 * scale),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12 * scale),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.text,
    required this.scale,
    this.iconColor,
  });

  final IconData icon;
  final String text;
  final double scale;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18 * scale,
          color: iconColor ?? const Color(0xFF2A3127),
        ),
        SizedBox(width: 6 * scale),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13 * scale,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF2A3127),
            ),
          ),
        ),
      ],
    );
  }
}
