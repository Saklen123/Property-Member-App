import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/helpdesk_repository.dart';
import '../widgets/helpdesk_widgets.dart';

class HelpdeskTicketDetailPage extends StatefulWidget {
  const HelpdeskTicketDetailPage({super.key, required this.ticketId});

  final String ticketId;

  @override
  State<HelpdeskTicketDetailPage> createState() =>
      _HelpdeskTicketDetailPageState();
}

class _HelpdeskTicketDetailPageState extends State<HelpdeskTicketDetailPage> {
  static const _maxAttachments = 5;

  final _repository = HelpdeskRepository();
  final _commentController = TextEditingController();
  final _feedbackController = TextEditingController();
  late Future<HelpdeskTicket> _ticketFuture;
  final List<HelpdeskAttachment> _commentAttachments = [];
  int? _feedbackRating;
  bool _isSending = false;
  bool _isUploading = false;
  bool _isUpdatingStatus = false;
  bool _isSubmittingFeedback = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _ticketFuture = _loadTicket();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_markMessagesRead());
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _feedbackController.dispose();
    _repository.close();
    super.dispose();
  }

  Future<HelpdeskTicket> _loadTicket() async {
    return _repository.loadMyTicket(widget.ticketId);
  }

  void _reload() {
    setState(() => _ticketFuture = _loadTicket());
  }

  Future<void> _markMessagesRead() async {
    try {
      await _repository.markMessagesRead(widget.ticketId);
    } on HelpdeskException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _addAttachments() async {
    late final List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(type: FileType.any);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
            () => _errorMessage = 'Could not choose files: ${error.message}');
      }
      return;
    }
    if (files.isEmpty || !mounted) return;
    if (_commentAttachments.length + files.length > _maxAttachments) {
      setState(() {
        _errorMessage = 'You can attach up to $_maxAttachments files.';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });
    try {
      for (final file in files) {
        final attachment = await _repository.uploadAttachment(file);
        if (!mounted) return;
        setState(() => _commentAttachments.add(attachment));
      }
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _sendComment() async {
    final note = _commentController.text.trim();
    if (note.isEmpty && _commentAttachments.isEmpty) {
      setState(() => _errorMessage = 'Write a message or attach a file.');
      return;
    }
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    try {
      await _repository.addComment(
        id: widget.ticketId,
        note: note,
        attachments: _commentAttachments,
      );
      if (!mounted) return;
      _commentController.clear();
      setState(() => _commentAttachments.clear());
      _reload();
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _updateStatus(HelpdeskTicket ticket) async {
    final isClosed = ticket.status == HelpdeskStatus.closed;
    final comment = await _requiredCommentDialog(
      title: isClosed ? 'Re-open request' : 'Close request',
      prompt: isClosed
          ? 'Tell us why you want to re-open this request.'
          : 'Add a closing comment to explain how this request was resolved.',
      hint: isClosed
          ? 'Why do you want to re-open this request?'
          : 'Closing comment',
      action: isClosed ? 'Re-open' : 'Close request',
    );
    if (comment == null || !mounted) return;

    setState(() {
      _isUpdatingStatus = true;
      _errorMessage = null;
    });
    try {
      await _repository.updateStatus(
        id: ticket.id,
        status: isClosed ? 'OPEN' : 'CLOSED',
        note: comment,
      );
      if (!mounted) return;
      _reload();
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  Future<String?> _requiredCommentDialog({
    required String title,
    required String prompt,
    required String hint,
    required String action,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                prompt,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                onChanged: (_) => setDialogState(() {}),
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Comment *',
                  hintText: hint,
                  border: const OutlineInputBorder(),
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
              child: Text(action),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _submitFeedback(HelpdeskTicket ticket) async {
    final rating = _feedbackRating;
    if (rating == null) return;
    setState(() {
      _isSubmittingFeedback = true;
      _errorMessage = null;
    });
    try {
      await _repository.submitFeedback(
        id: ticket.id,
        rating: rating,
        comment: _feedbackController.text,
      );
      if (!mounted) return;
      _reload();
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSubmittingFeedback = false);
    }
  }

  Future<void> _openAttachment(String url) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this attachment.')),
        );
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open attachment: ${error.message}')),
      );
    } on FormatException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This attachment link is invalid.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Request details'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<HelpdeskTicket>(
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
          final ticket = snapshot.data;
          if (ticket == null) {
            return HelpdeskErrorMessage(
              message: 'This request could not be found.',
              onRetry: _reload,
            );
          }
          return _buildTicket(ticket);
        },
      ),
    );
  }

  Widget _buildTicket(HelpdeskTicket ticket) {
    final comments = ticket.events
        .where((event) => event.eventType == 'COMMENT')
        .toList()
      ..sort((first, second) => first.createdAt.compareTo(second.createdAt));
    final activities = ticket.events
        .where((event) => event.eventType != 'COMMENT')
        .toList()
      ..sort((first, second) => first.createdAt.compareTo(second.createdAt));
    final canFeedback = ticket.status == HelpdeskStatus.closed &&
        ticket.closedByRole != 'RESIDENT';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _TicketSummary(ticket: ticket),
        const SizedBox(height: 14),
        _TicketAttachments(
          urls: ticket.attachmentUrls,
          onOpen: _openAttachment,
        ),
        const SizedBox(height: 14),
        _CommunicationSection(
          comments: comments,
          commentController: _commentController,
          attachments: _commentAttachments,
          isUploading: _isUploading,
          isSending: _isSending,
          onAddAttachment: _addAttachments,
          onRemoveAttachment: (index) {
            setState(() => _commentAttachments.removeAt(index));
          },
          onSend: _sendComment,
          onOpenAttachment: _openAttachment,
        ),
        const SizedBox(height: 14),
        _ActivitySection(events: activities),
        const SizedBox(height: 14),
        if (canFeedback) ...[
          _FeedbackSection(
            existingRating: ticket.feedbackRating,
            existingComment: ticket.feedbackComment,
            rating: _feedbackRating,
            commentController: _feedbackController,
            isSubmitting: _isSubmittingFeedback,
            onRatingChanged: (value) => setState(() => _feedbackRating = value),
            onSubmit: () => _submitFeedback(ticket),
          ),
          const SizedBox(height: 14),
        ],
        OutlinedButton.icon(
          onPressed: _isUpdatingStatus ? null : () => _updateStatus(ticket),
          icon: _isUpdatingStatus
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  ticket.status == HelpdeskStatus.closed
                      ? Icons.refresh_rounded
                      : Icons.check_circle_outline_rounded,
                ),
          label: Text(
            _isUpdatingStatus
                ? 'Updating…'
                : ticket.status == HelpdeskStatus.closed
                    ? 'Re-open request'
                    : 'Close request',
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorMessage!,
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

class _TicketSummary extends StatelessWidget {
  const _TicketSummary({required this.ticket});

  final HelpdeskTicket ticket;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.ticketNumber,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              HelpdeskStatusBadge(status: ticket.status),
              if (ticket.isUrgent) ...[
                const SizedBox(width: 6),
                const HelpdeskUrgentBadge(),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            ticket.categoryName,
            style: const TextStyle(
              color: AppColors.primaryLight,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (ticket.subCategory != null && ticket.subCategory!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              ticket.subCategory!,
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            ticket.description,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          if (ticket.preferredServiceDate != null ||
              ticket.serviceTime != null) ...[
            const Divider(height: 22),
            if (ticket.preferredServiceDate != null)
              _InfoLine(
                label: 'Service date',
                value: ticket.preferredServiceDate!,
              ),
            if (ticket.serviceTime != null)
              _InfoLine(label: 'Service time', value: ticket.serviceTime!),
          ],
          const Divider(height: 22),
          _InfoLine(
            label: 'Request type',
            value: ticket.requestType == 'COMMUNITY'
                ? 'Community'
                : ticket.unitNumber == null
                    ? 'Personal'
                    : 'Personal (${ticket.unitNumber})',
          ),
          const SizedBox(height: 6),
          _InfoLine(
            label: 'Raised',
            value: formatHelpdeskDateTime(ticket.createdAt),
          ),
          if (ticket.closedAt != null) ...[
            const SizedBox(height: 6),
            _InfoLine(
              label: 'Closed',
              value: formatHelpdeskDateTime(ticket.closedAt!),
            ),
          ],
        ],
      ),
    );
  }
}

class _TicketAttachments extends StatelessWidget {
  const _TicketAttachments({required this.urls, required this.onOpen});

  final List<String> urls;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();
    return _Panel(
      title: 'Attachments',
      child: Column(
        children: [
          for (var index = 0; index < urls.length; index++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.attach_file_rounded,
                color: AppColors.primary,
              ),
              title: Text('Attachment ${index + 1}'),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () => onOpen(urls[index]),
            ),
        ],
      ),
    );
  }
}

class _CommunicationSection extends StatelessWidget {
  const _CommunicationSection({
    required this.comments,
    required this.commentController,
    required this.attachments,
    required this.isUploading,
    required this.isSending,
    required this.onAddAttachment,
    required this.onRemoveAttachment,
    required this.onSend,
    required this.onOpenAttachment,
  });

  final List<HelpdeskEvent> comments;
  final TextEditingController commentController;
  final List<HelpdeskAttachment> attachments;
  final bool isUploading;
  final bool isSending;
  final VoidCallback onAddAttachment;
  final ValueChanged<int> onRemoveAttachment;
  final VoidCallback onSend;
  final ValueChanged<String> onOpenAttachment;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Conversation',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No messages yet.',
                style: TextStyle(color: AppColors.grey, fontSize: 13),
              ),
            )
          else
            for (final event in comments)
              _MessageBubble(
                event: event,
                onOpenAttachment: onOpenAttachment,
              ),
          const Divider(height: 22),
          TextField(
            controller: commentController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Type your reply...',
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (attachments.isNotEmpty)
            for (var index = 0; index < attachments.length; index++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.attach_file_rounded, size: 18),
                title: Text(
                  attachments[index].fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: 'Remove attachment',
                  onPressed: isSending ? null : () => onRemoveAttachment(index),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: isUploading || attachments.length >= 5
                    ? null
                    : onAddAttachment,
                icon: isUploading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.attach_file_rounded, size: 17),
                label: Text(isUploading ? 'Uploading…' : 'Attach'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: isSending || isUploading ? null : onSend,
                icon: isSending
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 16),
                label: Text(isSending ? 'Sending…' : 'Send'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.event,
    required this.onOpenAttachment,
  });

  final HelpdeskEvent event;
  final ValueChanged<String> onOpenAttachment;

  @override
  Widget build(BuildContext context) {
    final isResident =
        event.actor == null || event.actor!.toLowerCase().contains('resident');
    final bubbleColor = isResident ? AppColors.primaryTint : AppColors.white;
    return Align(
      alignment: isResident ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.lightGrey),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.note != null && event.note!.isNotEmpty)
              Text(
                event.note!,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            for (var index = 0; index < event.attachments.length; index++)
              TextButton.icon(
                onPressed: () => onOpenAttachment(event.attachments[index].url),
                icon: const Icon(Icons.attach_file_rounded, size: 15),
                label: Text(
                  event.attachments[index].fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: 5),
            Text(
              '${event.actor ?? 'HelpDesk'} · ${formatHelpdeskDateTime(event.createdAt)}',
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivitySection extends StatelessWidget {
  const _ActivitySection({required this.events});

  final List<HelpdeskEvent> events;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Activity',
      child: events.isEmpty
          ? const Text(
              'No activity yet.',
              style: TextStyle(color: AppColors.grey, fontSize: 13),
            )
          : Column(
              children: [
                for (final event in events)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primaryTint,
                      child: Icon(
                        _activityIcon(event.eventType),
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ),
                    title: Text(
                      _activityTitle(event),
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      [
                        if (event.note != null && event.note!.isNotEmpty)
                          event.note!,
                        event.actor ?? 'System',
                        formatHelpdeskDateTime(event.createdAt),
                      ].join(' · '),
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _FeedbackSection extends StatelessWidget {
  const _FeedbackSection({
    required this.existingRating,
    required this.existingComment,
    required this.rating,
    required this.commentController,
    required this.isSubmitting,
    required this.onRatingChanged,
    required this.onSubmit,
  });

  final int? existingRating;
  final String? existingComment;
  final int? rating;
  final TextEditingController commentController;
  final bool isSubmitting;
  final ValueChanged<int> onRatingChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: existingRating == null ? 'Rate your experience' : 'Your feedback',
      child: existingRating != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StarRating(
                  rating: existingRating!,
                  readOnly: true,
                  onChanged: onRatingChanged,
                ),
                if (existingComment != null && existingComment!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    existingComment!,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your issue is resolved. Please share your feedback.',
                  style: TextStyle(color: AppColors.grey, fontSize: 13),
                ),
                const SizedBox(height: 10),
                _StarRating(
                  rating: rating ?? 0,
                  onChanged: onRatingChanged,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: commentController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Add a comment (optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: rating == null || isSubmitting ? null : onSubmit,
                    child: Text(isSubmitting ? 'Saving…' : 'Save feedback'),
                  ),
                ),
              ],
            ),
    );
  }
}

class _StarRating extends StatelessWidget {
  const _StarRating({
    required this.rating,
    required this.onChanged,
    this.readOnly = false,
  });

  final int rating;
  final ValueChanged<int> onChanged;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: readOnly ? null : () => onChanged(star),
            icon: Icon(
              star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
              color: AppColors.iconAmber,
            ),
          ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}

String _activityTitle(HelpdeskEvent event) => switch (event.eventType) {
      'CREATED' => 'Ticket created',
      'STATUS_CHANGED' => 'Status updated',
      'REOPENED' => 'Request re-opened',
      'CLOSED' => 'Request closed',
      'ASSIGNED' => 'Request assigned',
      'ATTACHMENT_ADDED' => 'Attachment added',
      'ESCALATED' => 'Request escalated',
      'UPDATED' => 'Request updated',
      _ => event.eventType,
    };

IconData _activityIcon(String eventType) => switch (eventType) {
      'CREATED' => Icons.add_task_rounded,
      'STATUS_CHANGED' => Icons.sync_rounded,
      'REOPENED' => Icons.refresh_rounded,
      'CLOSED' => Icons.check_circle_outline_rounded,
      'ASSIGNED' => Icons.person_outline_rounded,
      'ATTACHMENT_ADDED' => Icons.attach_file_rounded,
      _ => Icons.history_rounded,
    };
