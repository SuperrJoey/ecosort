import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/report_service.dart';

/// Admin-only inbox for `issue_reports`. Lists every report submitted
/// by citizens, lets the admin filter by status, and provides
/// one-tap promotion of a report's status.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  static const _background = Color(0xFFF2F9EA);
  static const _primary = Color(0xFF006A3C);
  static const _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  ReportStatus? _filter = ReportStatus.pending;
  late Future<List<IssueReport>> _future;

  @override
  void initState() {
    super.initState();
    _future = ReportService.instance.fetchAllReports(status: _filter);
  }

  void _reload() {
    setState(() {
      _future = ReportService.instance.fetchAllReports(status: _filter);
    });
  }

  Future<void> _setFilter(ReportStatus? next) async {
    setState(() {
      _filter = next;
      _future = ReportService.instance.fetchAllReports(status: next);
    });
  }

  Future<void> _updateStatus(IssueReport report, ReportStatus next) async {
    try {
      await ReportService.instance.updateStatus(report.id, next);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Marked as "${next.displayLabel}".'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _primary,
        ),
      );
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Update failed: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openReplyComposer(IssueReport report) async {
    final reply = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ReplyComposer(report: report),
    );
    if (reply == null || reply.trim().isEmpty) return;
    try {
      await ReportService.instance.replyToReport(report, reply: reply);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _primary,
          content: const Text(
              'Reply sent - the citizen was notified in their inbox.'),
        ),
      );
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Reply failed: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390).clamp(0.82, 1.0);

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          RefreshIndicator(
            color: _primary,
            onRefresh: () async => _reload(),
            child: FutureBuilder<List<IssueReport>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return ListView(
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top + 140 * s,
                    ),
                    children: const [
                      SizedBox(height: 120),
                      Center(
                        child: CircularProgressIndicator(color: _primary),
                      ),
                    ],
                  );
                }
                if (snap.hasError) {
                  return _errorState(s, snap.error.toString());
                }
                final reports = snap.data ?? const <IssueReport>[];
                return ListView(
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + 140 * s,
                    bottom: 40 * s + MediaQuery.paddingOf(context).bottom,
                    left: 20 * s,
                    right: 20 * s,
                  ),
                  children: [
                    if (reports.isEmpty)
                      _emptyState(s)
                    else
                      for (final r in reports) ...[
                        _reportCard(r, s),
                        SizedBox(height: 12 * s),
                      ],
                  ],
                );
              },
            ),
          ),
          _buildGlassHeader(context, s),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 56 * s,
            left: 0,
            right: 0,
            child: Container(
              height: 70 * s,
              padding:
                  EdgeInsets.symmetric(horizontal: 20 * s, vertical: 10 * s),
              color: const Color(0x99EBF3E3),
              child: _filterRow(s),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterRow(double s) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _filterChip(label: 'All', selected: _filter == null, onTap: () => _setFilter(null), s: s),
          SizedBox(width: 8 * s),
          for (final status in ReportStatus.values) ...[
            _filterChip(
              label: status.displayLabel,
              selected: _filter == status,
              onTap: () => _setFilter(status),
              s: s,
            ),
            SizedBox(width: 8 * s),
          ],
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required double s,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 8 * s),
        decoration: BoxDecoration(
          color: selected ? _primary : _surfaceContainerLowest,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? _primary : const Color(0xFFD9E4D1),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12 * s,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : _onSurface,
          ),
        ),
      ),
    );
  }

  Widget _reportCard(IssueReport r, double s) {
    final statusColor = switch (r.status) {
      ReportStatus.pending => const Color(0xFFB38E00),
      ReportStatus.acknowledged => const Color(0xFF1E6FD9),
      ReportStatus.resolved => _primary,
    };

    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: EdgeInsets.all(16 * s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.type.displayLabel,
                  style: GoogleFonts.lexend(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w700,
                    color: _onSurface,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 10 * s, vertical: 4 * s),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  r.status.displayLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11 * s,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6 * s),
          Text(
            r.description,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13 * s,
              height: 1.4,
              color: _onSurface,
            ),
          ),
          SizedBox(height: 10 * s),
          Wrap(
            spacing: 10 * s,
            runSpacing: 4 * s,
            children: [
              _metaChip(Icons.location_on_rounded, r.city.isEmpty ? '-' : r.city, s),
              if (r.category != null)
                _metaChip(Icons.category_rounded, r.category!, s),
              if (r.locationNote != null)
                _metaChip(Icons.place_rounded, r.locationNote!, s),
              _metaChip(Icons.person_rounded, r.userEmail ?? r.uid, s),
              _metaChip(Icons.schedule_rounded, _formatDate(r.reportedAt), s),
            ],
          ),
          if (r.adminReply != null && r.adminReply!.isNotEmpty) ...[
            SizedBox(height: 10 * s),
            Container(
              padding: EdgeInsets.all(12 * s),
              decoration: BoxDecoration(
                color: _primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _primary.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.reply_all_rounded,
                          size: 14 * s, color: _primary),
                      SizedBox(width: 6 * s),
                      Text(
                        'YOUR REPLY',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10 * s,
                          fontWeight: FontWeight.w700,
                          color: _primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      if (r.adminReplyAt != null) ...[
                        SizedBox(width: 6 * s),
                        Text(
                          '· ${_formatDate(r.adminReplyAt!)}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10 * s,
                            color: _onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 4 * s),
                  Text(
                    r.adminReply!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5 * s,
                      height: 1.4,
                      color: _onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 12 * s),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _openReplyComposer(r),
                icon: const Icon(Icons.reply_rounded, size: 18),
                label: Text(r.adminReply == null ? 'Reply' : 'Edit reply'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primary,
                  side: BorderSide(
                      color: _primary.withValues(alpha: 0.5), width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const Spacer(),
              if (r.status == ReportStatus.pending)
                TextButton(
                  onPressed: () =>
                      _updateStatus(r, ReportStatus.acknowledged),
                  child: const Text('Acknowledge'),
                ),
              if (r.status != ReportStatus.resolved) ...[
                SizedBox(width: 4 * s),
                FilledButton(
                  onPressed: () => _updateStatus(r, ReportStatus.resolved),
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Resolve'),
                ),
              ],
              if (r.status == ReportStatus.resolved)
                TextButton(
                  onPressed: () => _updateStatus(r, ReportStatus.pending),
                  child: const Text('Reopen'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaChip(IconData icon, String label, double s) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 4 * s),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3E3),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12 * s, color: _onSurfaceVariant),
          SizedBox(width: 4 * s),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11 * s,
              color: _onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month ${dt.year} $hour:$minute';
  }

  Widget _emptyState(double s) {
    return Padding(
      padding: EdgeInsets.only(top: 80 * s),
      child: Column(
        children: [
          Icon(Icons.inbox_rounded, size: 48 * s, color: _onSurfaceVariant),
          SizedBox(height: 10 * s),
          Text(
            'Nothing here yet',
            style: GoogleFonts.lexend(
              fontSize: 16 * s,
              fontWeight: FontWeight.w700,
              color: _onSurface,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            _filter == null
                ? 'No reports have been submitted by citizens yet.'
                : 'No "${_filter!.displayLabel}" reports right now.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * s,
              color: _onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorState(double s, String message) {
    return ListView(
      padding: EdgeInsets.only(top: 100 * s, left: 20 * s, right: 20 * s),
      children: [
        Icon(Icons.error_outline_rounded,
            size: 48 * s, color: const Color(0xFFB31B25)),
        SizedBox(height: 10 * s),
        Text(
          'Could not load reports',
          textAlign: TextAlign.center,
          style: GoogleFonts.lexend(
            fontSize: 16 * s,
            fontWeight: FontWeight.w700,
            color: _onSurface,
          ),
        ),
        SizedBox(height: 4 * s),
        Text(
          message,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12 * s,
            color: _onSurfaceVariant,
          ),
        ),
      ],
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
                    'Issue reports',
                    style: GoogleFonts.lexend(
                      fontSize: 18 * s,
                      fontWeight: FontWeight.w700,
                      color: _primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _reload,
                  icon: Icon(
                    Icons.refresh_rounded,
                    color: _primary,
                    size: 22 * s,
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

/// Bottom sheet for composing (or editing) an admin reply to a report.
/// Returns the composed string on submit, or null when the user cancels.
class _ReplyComposer extends StatefulWidget {
  const _ReplyComposer({required this.report});

  final IssueReport report;

  @override
  State<_ReplyComposer> createState() => _ReplyComposerState();
}

class _ReplyComposerState extends State<_ReplyComposer> {
  static const _primary = Color(0xFF006A3C);
  static const _surface = Color(0xFFFFFFFF);
  static const _surfaceLow = Color(0xFFEBF3E3);
  static const _onSurface = Color(0xFF2A3127);
  static const _onSurfaceVariant = Color(0xFF575E52);

  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.report.adminReply ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _insertQuickReply(String text) {
    final current = _controller.text.trim();
    _controller.text = current.isEmpty ? text : '$current\n\n$text';
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final r = widget.report;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
              Text(
                r.adminReply == null ? 'Reply to citizen' : 'Edit reply',
                style: GoogleFonts.lexend(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'To ${r.userEmail ?? r.uid} · ${r.type.displayLabel}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: _onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surfaceLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  r.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    color: _onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                maxLines: 6,
                minLines: 4,
                maxLength: 600,
                autofocus: true,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5, color: _onSurface, height: 1.45),
                decoration: InputDecoration(
                  hintText: 'Write a helpful, specific response...',
                  hintStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 13, color: _onSurfaceVariant),
                  filled: true,
                  fillColor: _surfaceLow,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _quickReplies(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: _surfaceLow, width: 1.4),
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
                      onPressed: () =>
                          Navigator.of(context).pop(_controller.text),
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.send_rounded),
                      label: Text(
                        r.adminReply == null ? 'Send reply' : 'Update reply',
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

  Widget _quickReplies() {
    const presets = [
      "Thanks for reporting this. We've dispatched a collection team.",
      "Acknowledged. This will be handled on the next scheduled pickup.",
      "Can you share a photo or more details?",
      "Resolved - please let us know if you see it again.",
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final preset in presets)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                onPressed: () => _insertQuickReply(preset),
                backgroundColor: _surfaceLow,
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                label: Text(
                  preset.length > 32
                      ? '${preset.substring(0, 30)}...'
                      : preset,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _onSurface,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
