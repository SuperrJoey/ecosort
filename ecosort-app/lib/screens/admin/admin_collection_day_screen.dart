import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/mock_city_data.dart';
import '../../services/municipal_service.dart';
import '../../services/pickup_queue_service.dart';

/// Admin drill-down listing every pickup-queue item scheduled for a
/// given day, grouped by category. Shows per-citizen rows with name,
/// quantity and pickup address/note so the collection crew can plan a
/// route.
class AdminCollectionDayScreen extends StatefulWidget {
  const AdminCollectionDayScreen({
    super.key,
    this.day,
    this.category,
  });

  /// Defaults to today in the device timezone when null.
  final DateTime? day;

  /// When provided, only items matching this waste category are shown;
  /// otherwise every category scheduled for the day is surfaced.
  final String? category;

  @override
  State<AdminCollectionDayScreen> createState() =>
      _AdminCollectionDayScreenState();
}

class _AdminCollectionDayScreenState extends State<AdminCollectionDayScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _primaryDark = Color(0xFF004F2A);
  static const _surfaceLowest = Color(0xFFFFFFFF);
  static const _surfaceLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _error = Color(0xFFB31B25);

  List<PickupItem> _items = const [];
  bool _loading = true;
  String? _errorMsg;
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final now = widget.day ?? DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final items = await PickupQueueService.instance.fetchAllForDay(
        day: _day,
        category: widget.category,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMsg = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _markCollected(PickupItem item) async {
    try {
      await PickupQueueService.instance.markCollected(item);
      if (!mounted) return;
      setState(() {
        _items = _items.map((i) {
          if (i.id == item.id && i.uid == item.uid) {
            return PickupItem(
              id: i.id,
              uid: i.uid,
              userEmail: i.userEmail,
              category: i.category,
              quantity: i.quantity,
              unit: i.unit,
              city: i.city,
              status: PickupStatus.collected,
              createdAt: i.createdAt,
              scheduledFor: i.scheduledFor,
              note: i.note,
              instruction: i.instruction,
            );
          }
          return i;
        }).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _primary,
          content: Text(
            'Marked ${item.quantityLabel} of ${item.category} as collected.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Update failed: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.86, 1.0);

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Collection plan",
          style: GoogleFonts.lexend(
            fontWeight: FontWeight.w800,
            color: _onSurface,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, color: _primary),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _primary,
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16 * s, 4 * s, 16 * s, 30 * s),
          children: [
            _heroCard(s),
            SizedBox(height: 14 * s),
            if (_loading)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 50 * s),
                child: const Center(
                  child: CircularProgressIndicator(color: _primary),
                ),
              )
            else if (_errorMsg != null)
              _errorBanner(s, _errorMsg!)
            else if (_items.isEmpty)
              _emptyState(s)
            else
              ..._groupedContent(s),
          ],
        ),
      ),
    );
  }

  Widget _heroCard(double s) {
    final scheduled = _items
        .where((i) => i.status != PickupStatus.collected)
        .toList();
    final collected =
        _items.where((i) => i.status == PickupStatus.collected).toList();
    final uniqueUsers =
        _items.map((i) => i.uid).toSet().length;
    final city = MunicipalService.instance.currentCity;

    return Container(
      padding: EdgeInsets.all(18 * s),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_primary, _primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 10 * s, vertical: 4 * s),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  city,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11 * s,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                _prettyDate(_day),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12 * s,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          SizedBox(height: 14 * s),
          Text(
            widget.category ?? 'All categories',
            style: GoogleFonts.lexend(
              fontSize: 24 * s,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 10 * s),
          Row(
            children: [
              _heroMetric(
                'Citizens',
                '$uniqueUsers',
                Icons.people_alt_rounded,
                s,
              ),
              SizedBox(width: 10 * s),
              _heroMetric(
                'Scheduled',
                '${scheduled.length}',
                Icons.inventory_2_rounded,
                s,
              ),
              SizedBox(width: 10 * s),
              _heroMetric(
                'Collected',
                '${collected.length}',
                Icons.check_circle_rounded,
                s,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(String label, String value, IconData icon, double s) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(10 * s),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 18 * s),
            SizedBox(height: 6 * s),
            Text(
              value,
              style: GoogleFonts.lexend(
                fontSize: 20 * s,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10 * s,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.85),
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _groupedContent(double s) {
    // Group by category, then sort groups by category name so
    // display is stable across refreshes.
    final byCategory = <String, List<PickupItem>>{};
    for (final item in _items) {
      byCategory.putIfAbsent(item.category, () => []).add(item);
    }
    final categories = byCategory.keys.toList()..sort();

    final widgets = <Widget>[];
    for (final category in categories) {
      final items = byCategory[category]!;
      final totals = _aggregateTotals(items);
      widgets.add(_categorySection(category, items, totals, s));
      widgets.add(SizedBox(height: 14 * s));
    }
    return widgets;
  }

  Widget _categorySection(
    String category,
    List<PickupItem> items,
    Map<PickupUnit, double> totals,
    double s,
  ) {
    final color = colorForWasteType(category);
    final icon = iconForWasteType(category);

    return Container(
      padding: EdgeInsets.all(14 * s),
      decoration: BoxDecoration(
        color: _surfaceLowest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10 * s),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22 * s),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category,
                      style: GoogleFonts.lexend(
                        fontSize: 16 * s,
                        fontWeight: FontWeight.w800,
                        color: _onSurface,
                      ),
                    ),
                    Text(
                      '${items.length} item${items.length == 1 ? '' : 's'} '
                      'from ${items.map((i) => i.uid).toSet().length} '
                      'citizen${items.map((i) => i.uid).toSet().length == 1 ? '' : 's'}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12 * s,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10 * s),
          Wrap(
            spacing: 8 * s,
            runSpacing: 6 * s,
            children: [
              for (final entry in totals.entries)
                _totalChip(entry.key, entry.value, color, s),
            ],
          ),
          SizedBox(height: 12 * s),
          Divider(color: _surfaceLow, height: 1),
          for (var i = 0; i < items.length; i++) ...[
            _itemRow(items[i], s),
            if (i < items.length - 1)
              Divider(color: _surfaceLow, height: 1),
          ],
        ],
      ),
    );
  }

  Widget _totalChip(PickupUnit unit, double total, Color color, double s) {
    final display =
        total == total.roundToDouble() ? total.toInt().toString() : total.toStringAsFixed(1);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 6 * s),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$display ${unit.displayLabel}',
        style: GoogleFonts.lexend(
          fontSize: 13 * s,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _itemRow(PickupItem item, double s) {
    final isCollected = item.status == PickupStatus.collected;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10 * s),
      child: Opacity(
        opacity: isCollected ? 0.58 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.person_rounded,
                    size: 16 * s, color: _onSurfaceVariant),
                SizedBox(width: 6 * s),
                Expanded(
                  child: Text(
                    item.userEmail ?? item.uid,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5 * s,
                      fontWeight: FontWeight.w700,
                      color: _onSurface,
                      decoration: isCollected
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
                Text(
                  item.quantityLabel,
                  style: GoogleFonts.lexend(
                    fontSize: 14 * s,
                    fontWeight: FontWeight.w800,
                    color: _onSurface,
                  ),
                ),
              ],
            ),
            if (item.note != null && item.note!.isNotEmpty) ...[
              SizedBox(height: 4 * s),
              Padding(
                padding: EdgeInsets.only(left: 22 * s),
                child: Text(
                  item.note!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5 * s,
                    fontStyle: FontStyle.italic,
                    color: _onSurfaceVariant,
                  ),
                ),
              ),
            ],
            SizedBox(height: 6 * s),
            Padding(
              padding: EdgeInsets.only(left: 22 * s),
              child: Row(
                children: [
                  Text(
                    'Queued ${_timeAgo(item.createdAt)}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11 * s,
                      color: _onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  if (!isCollected)
                    TextButton.icon(
                      onPressed: () => _markCollected(item),
                      icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18),
                      label: const Text('Mark collected'),
                      style: TextButton.styleFrom(
                        foregroundColor: _primary,
                        padding: EdgeInsets.symmetric(
                            horizontal: 10 * s, vertical: 4 * s),
                      ),
                    )
                  else
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 10 * s, vertical: 3 * s),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Collected',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11 * s,
                          fontWeight: FontWeight.w700,
                          color: _primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<PickupUnit, double> _aggregateTotals(List<PickupItem> items) {
    final totals = <PickupUnit, double>{};
    for (final item in items) {
      totals.update(item.unit, (v) => v + item.quantity,
          ifAbsent: () => item.quantity);
    }
    return totals;
  }

  Widget _emptyState(double s) {
    return Container(
      padding: EdgeInsets.all(22 * s),
      decoration: BoxDecoration(
        color: _surfaceLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(Icons.inventory_2_rounded, color: _primary, size: 42 * s),
          SizedBox(height: 10 * s),
          Text(
            'Nothing queued for ${_prettyDate(_day)}',
            textAlign: TextAlign.center,
            style: GoogleFonts.lexend(
              fontSize: 16 * s,
              fontWeight: FontWeight.w800,
              color: _onSurface,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            'Once citizens add items to their pickup queue for this '
            'day, they will appear here grouped by waste type.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              color: _onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(double s, String message) {
    return Container(
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: _error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Could not load collection plan',
            style: GoogleFonts.lexend(
              fontSize: 14 * s,
              fontWeight: FontWeight.w800,
              color: _error,
            ),
          ),
          SizedBox(height: 6 * s),
          Text(message,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 12 * s, color: _onSurfaceVariant)),
          SizedBox(height: 10 * s),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _load,
              style: FilledButton.styleFrom(backgroundColor: _error),
              child: const Text('Retry'),
            ),
          ),
        ],
      ),
    );
  }

  String _prettyDate(DateTime dt) {
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
    ];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${weekdays[(dt.weekday - 1).clamp(0, 6)]}, '
        '${months[dt.month - 1]} ${dt.day}';
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
