import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/mock_city_data.dart';
import '../services/municipal_service.dart';
import '../services/pickup_queue_service.dart';

/// Opens a modal bottom sheet that lets the user queue a specific
/// quantity of a classified waste item for the next matching municipal
/// pickup. Returns the [PickupItem] on success, or null if the user
/// cancelled.
Future<PickupItem?> showAddToPickupSheet(
  BuildContext context, {
  required String category,
  String? instruction,
}) {
  return showModalBottomSheet<PickupItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _AddToPickupSheet(
      category: category,
      instruction: instruction,
    ),
  );
}

class _AddToPickupSheet extends StatefulWidget {
  const _AddToPickupSheet({
    required this.category,
    this.instruction,
  });

  final String category;
  final String? instruction;

  @override
  State<_AddToPickupSheet> createState() => _AddToPickupSheetState();
}

class _AddToPickupSheetState extends State<_AddToPickupSheet> {
  static const _primary = Color(0xFF006A3C);
  static const _surface = Color(0xFFFFFFFF);
  static const _surfaceLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _error = Color(0xFFB31B25);

  double _quantity = 1;
  PickupUnit _unit = PickupUnit.items;
  final _noteCtrl = TextEditingController();
  bool _saving = false;
  String? _errorMsg;

  DateTime? get _nextPickupDate {
    // Walk forward up to a week looking for the first scheduled day
    // whose category matches this waste type.
    final schedule = MunicipalService.instance.weeklyPickupSchedule;
    final now = DateTime.now();
    const weekdays = kWeekdayNames;
    for (var i = 0; i < 7; i++) {
      final dayIndex = (now.weekday - 1 + i) % 7;
      final dayName = weekdays[dayIndex];
      if (schedule[dayName] == widget.category) {
        return DateTime(now.year, now.month, now.day + i, 8, 30);
      }
    }
    return null;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _errorMsg = null;
    });
    try {
      final item = await PickupQueueService.instance.addItem(
        category: widget.category,
        quantity: _quantity,
        unit: _unit,
        city: MunicipalService.instance.currentCity,
        scheduledFor: _nextPickupDate,
        note: _noteCtrl.text,
        instruction: widget.instruction,
      );
      if (!mounted) return;
      Navigator.of(context).pop(item);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMsg = _friendly(error);
        _saving = false;
      });
    }
  }

  String _friendly(Object error) {
    final msg = error.toString();
    if (msg.contains('permission')) {
      return "Couldn't save to pickup queue. Please sign in and try again.";
    }
    return msg.replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    final categoryColor = colorForWasteType(widget.category);
    final categoryIcon = iconForWasteType(widget.category);
    final next = _nextPickupDate;
    final nextLabel = next == null
        ? 'No matching pickup on the schedule yet'
        : _prettyDate(next);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: _surfaceLow,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(categoryIcon, color: categoryColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add to pickup',
                          style: GoogleFonts.lexend(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.category,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: _onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _sectionLabel('How much do you have?'),
              const SizedBox(height: 10),
              _quantityStepper(),
              const SizedBox(height: 14),
              _sectionLabel('Measured in'),
              const SizedBox(height: 10),
              _unitPicker(),
              const SizedBox(height: 14),
              _sectionLabel('Notes (optional)'),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                maxLength: 140,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5, color: _onSurface),
                decoration: InputDecoration(
                  hintText:
                      'e.g. Two sealed bags at the side gate after 7 PM.',
                  hintStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 13, color: _onSurfaceVariant),
                  filled: true,
                  fillColor: _surfaceLow,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_note_rounded, color: _primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Next pickup for this category',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _primary,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            nextLabel,
                            style: GoogleFonts.lexend(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMsg!,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 12, color: _error),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _saving ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: _surfaceLow, width: 1.4),
                        foregroundColor: _onSurfaceVariant,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.local_shipping_rounded),
                      label: Text(
                        _saving ? 'Adding...' : 'Add to pickup',
                        style:
                            GoogleFonts.lexend(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Text(
        label.toUpperCase(),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: _onSurfaceVariant,
          letterSpacing: 1.2,
        ),
      );

  Widget _quantityStepper() {
    final display = _quantity == _quantity.roundToDouble()
        ? _quantity.toInt().toString()
        : _quantity.toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: _surfaceLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _stepperButton(
            icon: Icons.remove_rounded,
            onTap: _saving ? null : _decrementQuantity,
          ),
          Expanded(
            child: Center(
              child: TextField(
                key: ValueKey('qty_$_unit'),
                controller: TextEditingController(text: display)
                  ..selection = TextSelection.collapsed(offset: display.length),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                style: GoogleFonts.lexend(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _onSurface,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
                onChanged: (value) {
                  final parsed = double.tryParse(value);
                  if (parsed != null && parsed > 0) {
                    setState(() => _quantity = parsed);
                  }
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              _unit.displayLabel,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _onSurfaceVariant,
              ),
            ),
          ),
          _stepperButton(
            icon: Icons.add_rounded,
            onTap: _saving ? null : _incrementQuantity,
          ),
        ],
      ),
    );
  }

  Widget _stepperButton({required IconData icon, VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _primary, size: 20),
        ),
      ),
    );
  }

  Widget _unitPicker() {
    return Row(
      children: [
        for (final u in PickupUnit.values) ...[
          Expanded(
            child: GestureDetector(
              onTap: _saving ? null : () => setState(() => _unit = u),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _unit == u ? _primary : _surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  u.displayLabel,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _unit == u ? Colors.white : _onSurface,
                  ),
                ),
              ),
            ),
          ),
          if (u != PickupUnit.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }

  void _incrementQuantity() {
    setState(() {
      _quantity = _unit == PickupUnit.kg
          ? (_quantity + 0.5)
          : (_quantity + 1);
    });
  }

  void _decrementQuantity() {
    setState(() {
      final next = _unit == PickupUnit.kg
          ? (_quantity - 0.5)
          : (_quantity - 1);
      _quantity = next < 0.5 ? 0.5 : next;
    });
  }

  String _prettyDate(DateTime dt) {
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
    ];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final wd = weekdays[(dt.weekday - 1).clamp(0, 6)];
    return '$wd, ${months[dt.month - 1]} ${dt.day}';
  }
}
