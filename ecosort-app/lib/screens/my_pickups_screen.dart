import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/mock_city_data.dart';
import '../services/pickup_queue_service.dart';

class MyPickupsScreen extends StatefulWidget {
  const MyPickupsScreen({super.key});

  @override
  State<MyPickupsScreen> createState() => _MyPickupsScreenState();
}

class _MyPickupsScreenState extends State<MyPickupsScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _surfaceLowest = Color(0xFFFFFFFF);
  static const _surfaceLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);
  static const _error = Color(0xFFB31B25);

  List<PickupItem> _items = const [];
  bool _loading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final items = await PickupQueueService.instance.fetchMine();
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

  Future<void> _remove(PickupItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Remove pickup?'),
        content: Text(
          'Remove ${item.quantityLabel} of ${item.category} from your queue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _error),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await PickupQueueService.instance.removeItem(item.id);
      if (!mounted) return;
      setState(() {
        _items = _items.where((i) => i.id != item.id).toList();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not remove: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.86, 1.0);

    final queued =
        _items.where((i) => i.status != PickupStatus.collected).toList();
    final collected =
        _items.where((i) => i.status == PickupStatus.collected).toList();

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'My Pickups',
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
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _primary))
            : _errorMsg != null
                ? _errorBanner(s, _errorMsg!)
                : _items.isEmpty
                    ? _emptyState(s)
                    : ListView(
                        padding: EdgeInsets.fromLTRB(
                            20 * s, 10 * s, 20 * s, 28 * s),
                        children: [
                          if (queued.isNotEmpty) ...[
                            _sectionHeader('Upcoming', queued.length, s),
                            SizedBox(height: 10 * s),
                            for (final item in queued)
                              Padding(
                                padding: EdgeInsets.only(bottom: 10 * s),
                                child: _itemCard(item, s),
                              ),
                          ],
                          if (collected.isNotEmpty) ...[
                            SizedBox(height: 14 * s),
                            _sectionHeader(
                                'Collected', collected.length, s),
                            SizedBox(height: 10 * s),
                            for (final item in collected)
                              Padding(
                                padding: EdgeInsets.only(bottom: 10 * s),
                                child: _itemCard(item, s, faded: true),
                              ),
                          ],
                        ],
                      ),
      ),
    );
  }

  Widget _sectionHeader(String label, int count, double s) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.lexend(
            fontSize: 15 * s,
            fontWeight: FontWeight.w800,
            color: _onSurface,
          ),
        ),
        SizedBox(width: 6 * s),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 2 * s),
          decoration: BoxDecoration(
            color: _surfaceLow,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11 * s,
              fontWeight: FontWeight.w700,
              color: _onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _itemCard(PickupItem item, double s, {bool faded = false}) {
    final color = colorForWasteType(item.category);
    final icon = iconForWasteType(item.category);
    return Opacity(
      opacity: faded ? 0.65 : 1,
      child: Container(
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
                  child: Icon(icon, color: color, size: 20 * s),
                ),
                SizedBox(width: 12 * s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.category,
                        style: GoogleFonts.lexend(
                          fontSize: 14 * s,
                          fontWeight: FontWeight.w700,
                          color: _onSurface,
                        ),
                      ),
                      Text(
                        item.quantityLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12 * s,
                          color: _onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 10 * s, vertical: 4 * s),
                  decoration: BoxDecoration(
                    color: _statusColor(item.status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.status.displayLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11 * s,
                      fontWeight: FontWeight.w700,
                      color: _statusColor(item.status),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10 * s),
            Wrap(
              spacing: 8 * s,
              runSpacing: 4 * s,
              children: [
                if (item.scheduledFor != null)
                  _chip(
                    Icons.event_note_rounded,
                    _formatDate(item.scheduledFor!),
                    s,
                  ),
                _chip(Icons.location_on_rounded, item.city, s),
                if (item.note != null && item.note!.isNotEmpty)
                  _chip(Icons.sticky_note_2_rounded, item.note!, s),
              ],
            ),
            if (item.status != PickupStatus.collected) ...[
              SizedBox(height: 10 * s),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _remove(item),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Remove'),
                  style: TextButton.styleFrom(foregroundColor: _error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(PickupStatus status) => switch (status) {
        PickupStatus.queued => const Color(0xFFB38E00),
        PickupStatus.scheduled => const Color(0xFF1E6FD9),
        PickupStatus.collected => _primary,
        PickupStatus.cancelled => _onSurfaceVariant,
      };

  Widget _chip(IconData icon, String label, double s) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 5 * s),
      decoration: BoxDecoration(
        color: _surfaceLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13 * s, color: _onSurfaceVariant),
          SizedBox(width: 4 * s),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11 * s,
              fontWeight: FontWeight.w600,
              color: _onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(double s) {
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: 20 * s),
      children: [
        SizedBox(height: 80 * s),
        Container(
          padding: EdgeInsets.all(20 * s),
          decoration: BoxDecoration(
            color: _surfaceLowest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Icon(Icons.inventory_2_rounded,
                  color: _primary, size: 48 * s),
              SizedBox(height: 10 * s),
              Text(
                'No pickups queued yet',
                style: GoogleFonts.lexend(
                  fontSize: 16 * s,
                  fontWeight: FontWeight.w800,
                  color: _onSurface,
                ),
              ),
              SizedBox(height: 6 * s),
              Text(
                'Scan a waste item and tap "Add to pickup" to queue it '
                'for the next matching collection day.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13 * s,
                  color: _onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _errorBanner(double s, String message) {
    return Padding(
      padding: EdgeInsets.all(20 * s),
      child: Container(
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
              "Couldn't load pickups",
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
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    const weekdays = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
    ];
    final wd = weekdays[(dt.weekday - 1).clamp(0, 6)];
    return '$wd, ${months[dt.month - 1]} ${dt.day}';
  }
}
