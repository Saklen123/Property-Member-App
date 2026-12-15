import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/widgets/in_app_file_preview.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../helpdesk/data/helpdesk_repository.dart';
import '../../../../helpdesk/presentation/widgets/helpdesk_widgets.dart';
import 'society_admin_helpdesk_edit_page.dart';

class SocietyAdminHelpdeskTicketPage extends StatefulWidget {
  const SocietyAdminHelpdeskTicketPage({
    super.key,
    required this.ticketId,
    required this.categories,
    this.repository,
  });

  final String ticketId;
  final List<HelpdeskCategory> categories;
  final HelpdeskRepository? repository;

  @override
  State<SocietyAdminHelpdeskTicketPage> createState() =>
      _SocietyAdminHelpdeskTicketPageState();
}

class _SocietyAdminHelpdeskTicketPageState
    extends State<SocietyAdminHelpdeskTicketPage> {
  late final HelpdeskRepository _repository;
  late final bool _ownsRepository;
  final _commentController = TextEditingController();
  late Future<({HelpdeskTicket ticket, String currentUserId})> _ticketFuture;
  String _audience = 'RESIDENT';
  bool _sending = false;
  bool _statusUpdating = false;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? HelpdeskRepository();
    _ticketFuture = _loadTicket();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_markMessagesRead());
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<({HelpdeskTicket ticket, String currentUserId})> _loadTicket() async {
    final currentUserId = await _repository.currentAdminUserId();
    final ticket = await _repository.loadAdminTicket(widget.ticketId);
    return (ticket: ticket, currentUserId: currentUserId);
  }

  void _reload() {
    setState(() => _ticketFuture = _loadTicket());
  }

  Future<void> _markMessagesRead() async {
    try {
      await _repository.markAdminMessagesRead(widget.ticketId);
    } on HelpdeskException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _edit(HelpdeskTicket ticket) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SocietyAdminHelpdeskEditPage(
          repository: _repository,
          ticket: ticket,
          categories: widget.categories,
        ),
      ),
    );
    if (updated == true && mounted) _reload();
  }

  Future<void> _addComment() async {
    final note = _commentController.text.trim();
    if (note.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _repository.addAdminComment(
        id: widget.ticketId,
        note: note,
        audience: _audience,
      );
      if (!mounted) return;
      _commentController.clear();
      _reload();
    } on HelpdeskException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _changeStatus(HelpdeskTicket ticket, String nextStatus) async {
    final title = switch (nextStatus) {
      'CLOSED' => 'Close request',
      'OPEN' => 'Re-open request',
      _ => 'Update request status',
    };
    final note = await _statusNoteDialog(title, nextStatus);
    if (note == null || !mounted) return;

    setState(() => _statusUpdating = true);
    try {
      await _repository.updateAdminTicketStatus(
        id: ticket.id,
        status: nextStatus,
        note: note,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request marked ${_statusLabel(nextStatus)}.')),
      );
      _reload();
    } on HelpdeskException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _statusUpdating = false);
    }
  }

  Future<String?> _statusNoteDialog(String title, String nextStatus) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add a note for this status change to ${_statusLabel(nextStatus)}.',
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                onChanged: (_) => setDialogState(() {}),
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Note *',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: controller.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(context, controller.text.trim()),
              child: Text(_statusLabel(nextStatus)),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _openAttachment(String url) =>
      showInAppFilePreview(context, url, title: 'Helpdesk attachment');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Helpdesk Request',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<({HelpdeskTicket ticket, String currentUserId})>(
        future: _ticketFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return HelpdeskErrorMessage(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final data = snapshot.data;
          if (data == null) {
            return HelpdeskErrorMessage(
              message: 'This request could not be found.',
              onRetry: _reload,
            );
          }
          return _buildDetails(data.ticket, currentUserId: data.currentUserId);
        },
      ),
    );
  }

  Widget _buildDetails(
    HelpdeskTicket ticket, {
    required String currentUserId,
  }) {
    final comments = ticket.events
        .where(
          (event) =>
              event.eventType == 'COMMENT' && event.audience == _audience,
        )
        .toList()
      ..sort((first, second) => first.createdAt.compareTo(second.createdAt));
    final activities = ticket.events
        .where((event) => event.eventType != 'COMMENT')
        .toList()
      ..sort((first, second) => second.createdAt.compareTo(first.createdAt));
    final nextStatus = switch (ticket.status) {
      HelpdeskStatus.closed => 'OPEN',
      HelpdeskStatus.inProgress => 'CLOSED',
      _ => 'IN_PROGRESS',
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _TicketSummary(ticket: ticket),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.tonalIcon(
            onPressed: () => _edit(ticket),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit request'),
          ),
        ),
        if (ticket.attachmentUrls.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Attachments',
            child: Column(
              children: [
                for (var index = 0;
                    index < ticket.attachmentUrls.length;
                    index++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.attach_file_rounded,
                      color: AppColors.primary,
                    ),
                    title: Text('Attachment ${index + 1}'),
                    trailing: const Icon(Icons.visibility_outlined, size: 18),
                    onTap: () => _openAttachment(ticket.attachmentUrls[index]),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Communication',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _CommunicationAudienceTab(
                      selected: _audience == 'RESIDENT',
                      icon: Icons.forum_outlined,
                      title: 'Resident Communication',
                      subtitle: 'Conversation with the resident',
                      onTap: () => setState(() => _audience = 'RESIDENT'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CommunicationAudienceTab(
                      selected: _audience == 'ADMIN_INTERNAL',
                      icon: Icons.lock_outline_rounded,
                      title: 'Internal Team Notes',
                      subtitle: 'Private notes (Admin only)',
                      isInternal: true,
                      onTap: () => setState(() => _audience = 'ADMIN_INTERNAL'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (comments.isEmpty)
                const Text(
                  'No messages yet.',
                  style: TextStyle(color: AppColors.grey, fontSize: 13),
                )
              else
                for (final event in comments)
                  _CommentCard(
                    event: event,
                    currentUserId: currentUserId,
                    onOpenAttachment: _openAttachment,
                  ),
              const Divider(height: 24),
              TextField(
                controller: _commentController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: _audience == 'RESIDENT'
                      ? 'Type your reply to the resident...'
                      : 'Write an internal team note...',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _sending ? null : _addComment,
                  icon: _sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 17),
                  label: Text(_sending ? 'Sending…' : 'Send reply'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SocietyAdminHelpdeskActivitySection(activities: activities),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed:
              _statusUpdating ? null : () => _changeStatus(ticket, nextStatus),
          icon: _statusUpdating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  nextStatus == 'CLOSED'
                      ? Icons.check_circle_outline_rounded
                      : Icons.refresh_rounded,
                ),
          label: Text(
            _statusUpdating
                ? 'Updating…'
                : nextStatus == 'CLOSED'
                    ? 'Close request'
                    : nextStatus == 'OPEN'
                        ? 'Re-open request'
                        : 'Mark in progress',
          ),
        ),
      ],
    );
  }
}

class _TicketSummary extends StatelessWidget {
  const _TicketSummary({required this.ticket});

  final HelpdeskTicket ticket;

  @override
  Widget build(BuildContext context) {
    final requestType = ticket.requestType == 'COMMUNITY'
        ? 'Community'
        : ticket.unitNumber == null
            ? 'Personal'
            : 'Personal · ${ticket.unitNumber}';
    return _SectionCard(
      title: ticket.ticketNumber,
      trailing: HelpdeskStatusBadge(status: ticket.status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.categoryName,
                  style: const TextStyle(
                    color: AppColors.primaryLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (ticket.isUrgent) const HelpdeskUrgentBadge(),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine(
              label: 'Raised by', value: ticket.raisedByName ?? 'Unknown'),
          _InfoLine(label: 'Request type', value: requestType),
          _InfoLine(
              label: 'Created',
              value: formatHelpdeskDateTime(ticket.createdAt)),
          if (ticket.closedAt != null)
            _InfoLine(
              label: 'Closed',
              value: formatHelpdeskDateTime(ticket.closedAt!),
            ),
          if (ticket.subCategory?.isNotEmpty == true)
            _InfoLine(label: 'Subcategory', value: ticket.subCategory!),
          if (ticket.preferredServiceDate != null)
            _InfoLine(
              label: 'Service date',
              value: ticket.preferredServiceDate!,
            ),
          if (ticket.serviceTime != null)
            _InfoLine(label: 'Service time', value: ticket.serviceTime!),
          const Divider(height: 22),
          const Text(
            'Description',
            style: TextStyle(
              color: AppColors.grey,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            ticket.description,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final header = Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class SocietyAdminHelpdeskActivitySection extends StatelessWidget {
  const SocietyAdminHelpdeskActivitySection({
    required this.activities,
    super.key,
  });

  final List<HelpdeskEvent> activities;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 15),
        childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 3),
        title: const Text(
          'Activity',
          style: TextStyle(
            color: AppColors.black,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${activities.length} ${activities.length == 1 ? 'update' : 'updates'}',
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
        children: [
          if (activities.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'No activity recorded.',
                style: TextStyle(color: AppColors.grey, fontSize: 13),
              ),
            )
          else
            for (final event in activities) _ActivityRow(event: event),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.black, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommunicationAudienceTab extends StatelessWidget {
  const _CommunicationAudienceTab({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isInternal = false,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isInternal;

  @override
  Widget build(BuildContext context) {
    final selectedColor =
        isInternal ? AppColors.slateTint : AppColors.greenTint;
    final selectedBorder = isInternal ? AppColors.grey : AppColors.success;
    final foregroundColor =
        selected && !isInternal ? AppColors.success : AppColors.black;
    final borderRadius = BorderRadius.circular(12);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Ink(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: selected ? selectedColor : AppColors.surface,
              borderRadius: borderRadius,
              border: Border.all(
                color: selected ? selectedBorder : AppColors.lightGrey,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: foregroundColor),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foregroundColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 10,
                    height: 1.2,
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

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    required this.event,
    required this.currentUserId,
    required this.onOpenAttachment,
  });

  final HelpdeskEvent event;
  final String currentUserId;
  final ValueChanged<String> onOpenAttachment;

  @override
  Widget build(BuildContext context) {
    final isInternal = event.audience == 'ADMIN_INTERNAL';
    final outgoing = event.byUserId == currentUserId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        mainAxisAlignment:
            outgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .78,
              ),
              child: Container(
                key: ValueKey('helpdesk-comment-${event.id}'),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: isInternal
                      ? AppColors.amberTint
                      : outgoing
                          ? const Color(0xFFDCF8C6)
                          : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(outgoing ? 16 : 4),
                    topRight: Radius.circular(outgoing ? 4 : 16),
                    bottomLeft: const Radius.circular(16),
                    bottomRight: const Radius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          event.actor ?? 'Helpdesk',
                          style: const TextStyle(
                            color: AppColors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        // Text(
                        //   isInternal ? 'Internal note' : 'Resident-visible',
                        //   style: const TextStyle(
                        //     color: AppColors.grey,
                        //     fontSize: 10,
                        //   ),
                        // ),
                      ],
                    ),
                    if (event.note?.isNotEmpty == true) ...[
                      const SizedBox(height: 5),
                      Text(
                        event.note!,
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                    for (final attachment in event.attachments)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () => onOpenAttachment(attachment.url),
                        icon: const Icon(Icons.attach_file_rounded, size: 15),
                        label: Text(
                          attachment.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const SizedBox(height: 5),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatHelpdeskDateTime(event.createdAt),
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    if (outgoing && !isInternal) ...[
  const SizedBox(height: 3),
  Align(
    alignment: Alignment.centerRight,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.done_all_rounded,
          color: event.readBy.isNotEmpty
              ? const Color(0xFF38BDF8)
              : const Color(0xFF94A3B8),
          size: 16,
        ),
        if (event.readBy.isNotEmpty) ...[
          const SizedBox(width: 4),
          const Text(
            'Seen',
            style: TextStyle(
              color: Color(0xFF0EA5E9),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    ),
  ),
],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.event});

  final HelpdeskEvent event;

  @override
  Widget build(BuildContext context) {
    final changes = [
      if (event.before != null || event.after != null)
        '${event.before ?? '—'} → ${event.after ?? '—'}',
      if (event.note?.isNotEmpty == true) event.note!,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.history_rounded,
            color: AppColors.primaryLight,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _eventLabel(event.eventType),
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (changes.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    changes,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 11,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  '${event.actor ?? 'System'} · ${formatHelpdeskDateTime(event.createdAt)}',
                  style: const TextStyle(color: AppColors.grey, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _eventLabel(String eventType) => switch (eventType) {
      'CREATED' => 'Request created',
      'STATUS_CHANGED' => 'Status or request updated',
      'REOPENED' => 'Request reopened',
      'CLOSED' => 'Request closed',
      'ASSIGNED' => 'Assignment updated',
      'ATTACHMENT_ADDED' => 'Attachment added',
      'ESCALATED' => 'Request escalated',
      'UPDATED' => 'Request updated',
      _ => eventType.replaceAll('_', ' ').toLowerCase(),
    };

String _statusLabel(String status) => switch (status) {
      'OPEN' => 'open',
      'IN_PROGRESS' => 'in progress',
      'CLOSED' => 'closed',
      _ => 'new',
    };
