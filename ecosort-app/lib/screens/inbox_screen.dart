import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/inbox_service.dart';
import '../services/report_service.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _surfaceLowest = Color(0xFFFFFFFF);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  List<InboxNotification> _items = const [];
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
      final items = await InboxService.instance.fetchMine();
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

  Future<void> _openDetail(InboxNotification notification) async {
    // Optimistically mark as read locally so the bell badge updates
    // the moment the user taps.
    if (!notification.read) {
      unawaited(InboxService.instance.markRead(notification));
      setState(() {
        _items = _items
            .map((n) => n.id == notification.id ? _markRead(n) : n)
            .toList();
      });
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _NotificationDetailSheet(notification: notification),
    );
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
          'Inbox',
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
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                            16 * s, 8 * s, 16 * s, 24 * s),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => SizedBox(height: 8 * s),
                        itemBuilder: (_, i) => _notificationTile(_items[i], s),
                      ),
      ),
    );
  }

  Widget _notificationTile(InboxNotification n, double s) {
    final icon = switch (n.type) {
      InboxNotificationType.reportReply => Icons.reply_all_rounded,
      InboxNotificationType.pickupUpdate => Icons.local_shipping_rounded,
      InboxNotificationType.system => Icons.campaign_rounded,
    };
    final color = n.read ? _onSurfaceVariant : _primary;

    return Material(
      color: _surfaceLowest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _openDetail(n),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: EdgeInsets.all(14 * s),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(10 * s),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20 * s),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: GoogleFonts.lexend(
                              fontSize: 14 * s,
                              fontWeight:
                                  n.read ? FontWeight.w600 : FontWeight.w800,
                              color: _onSurface,
                            ),
                          ),
                        ),
                        if (!n.read)
                          Container(
                            width: 8 * s,
                            height: 8 * s,
                            decoration: const BoxDecoration(
                              color: _primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 4 * s),
                    Text(
                      n.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5 * s,
                        height: 1.4,
                        color: _onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: 6 * s),
                    Text(
                      _timeAgo(n.createdAt),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11 * s,
                        fontWeight: FontWeight.w600,
                        color: _onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(double s) {
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: 20 * s),
      children: [
        SizedBox(height: 80 * s),
        Container(
          padding: EdgeInsets.all(22 * s),
          decoration: BoxDecoration(
            color: _surfaceLowest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Icon(Icons.notifications_off_rounded,
                  color: _primary, size: 48 * s),
              SizedBox(height: 10 * s),
              Text(
                'All caught up!',
                style: GoogleFonts.lexend(
                  fontSize: 16 * s,
                  fontWeight: FontWeight.w800,
                  color: _onSurface,
                ),
              ),
              SizedBox(height: 6 * s),
              Text(
                "Replies to your reports and pickup updates will show up "
                'here.',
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
      child: Text(message,
          style:
              GoogleFonts.plusJakartaSans(color: const Color(0xFFB31B25))),
    );
  }

  static InboxNotification _markRead(InboxNotification n) {
    return InboxNotification(
      id: n.id,
      type: n.type,
      title: n.title,
      body: n.body,
      createdAt: n.createdAt,
      read: true,
      reportId: n.reportId,
      reportSnapshot: n.reportSnapshot,
      adminReply: n.adminReply,
      adminEmail: n.adminEmail,
    );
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

class _NotificationDetailSheet extends StatelessWidget {
  const _NotificationDetailSheet({required this.notification});

  final InboxNotification notification;

  static const _primary = Color(0xFF006A3C);
  static const _surface = Color(0xFFFFFFFF);
  static const _surfaceLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Container(
      constraints: BoxConstraints(maxHeight: mq.size.height * 0.85),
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
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.reply_all_rounded,
                      color: _primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    notification.title,
                    style: GoogleFonts.lexend(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (notification.adminEmail != null)
              Padding(
                padding: const EdgeInsets.only(left: 54),
                child: Text(
                  'From ${notification.adminEmail}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (notification.adminReply != null)
                      _replyBubble(notification.adminReply!),
                    if (notification.reportSnapshot != null) ...[
                      const SizedBox(height: 14),
                      _reportCard(notification.reportSnapshot!),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _replyBubble(String reply) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE5F1E8), Color(0xFFEBF3E3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomRight: Radius.circular(18),
          bottomLeft: Radius.circular(4),
        ),
        border: Border.all(color: _primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ADMIN RESPONSE',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _primary,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            reply,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              height: 1.45,
              color: _onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportCard(Map<String, dynamic> snap) {
    final typeLabel = (snap['typeLabel'] as String?) ?? 'Report';
    final description = (snap['description'] as String?) ?? '';
    final category = snap['category'] as String?;
    final city = (snap['city'] as String?) ?? '';
    final locationNote = snap['locationNote'] as String?;
    final status = ReportStatus.fromFirestore(snap['status'] as String?);
    final reportedAt =
        DateTime.tryParse(snap['reportedAt']?.toString() ?? '');

    Color statusColor = switch (status) {
      ReportStatus.pending => const Color(0xFFB38E00),
      ReportStatus.acknowledged => const Color(0xFF1E6FD9),
      ReportStatus.resolved => _primary,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your original report',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _onSurfaceVariant,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  status.displayLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            typeLabel,
            style: GoogleFonts.lexend(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              height: 1.4,
              color: _onSurface,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (city.isNotEmpty) _chip(Icons.location_on_rounded, city),
              if (category != null) _chip(Icons.category_rounded, category),
              if (locationNote != null && locationNote.isNotEmpty)
                _chip(Icons.place_rounded, locationNote),
              if (reportedAt != null)
                _chip(
                  Icons.schedule_rounded,
                  '${reportedAt.day}/${reportedAt.month}/${reportedAt.year}',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: _onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
