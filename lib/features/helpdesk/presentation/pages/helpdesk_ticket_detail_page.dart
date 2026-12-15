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
        .where(
          (event) =>
              event.eventType == 'COMMENT' &&
              event.audience.toUpperCase() == 'RESIDENT',
        )
        .toList()
      ..sort((first, second) => first.createdAt.compareTo(second.createdAt));
    final activities = ticket.events
        .where((event) => event.eventType != 'COMMENT')
        .toList()
      ..sort((first, second) => first.createdAt.compareTo(second.createdAt));
    final canFeedback = ticket.status == HelpdeskStatus.closed &&
        ticket.closedByRole != 'RESIDENT';
    final feedbackSection = canFeedback
        ? _FeedbackSection(
            existingRating: ticket.feedbackRating,
            existingComment: ticket.feedbackComment,
            rating: _feedbackRating,
            commentController: _feedbackController,
            isSubmitting: _isSubmittingFeedback,
            onRatingChanged: (value) => setState(() => _feedbackRating = value),
            onSubmit: () => _submitFeedback(ticket),
          )
        : _FeedbackUnavailableSection(
            message: ticket.status == HelpdeskStatus.closed
                ? 'Feedback and rating are unavailable for requests closed by the resident.'
                : 'Feedback and rating are available after the HelpDesk team closes your request.',
          );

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
        HelpdeskActivitySection(events: activities),
        const SizedBox(height: 14),
        feedbackSection,
        const SizedBox(height: 14),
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: comments.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text(
                        'No messages yet.',
                        style: TextStyle(color: AppColors.grey, fontSize: 13),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var index = 0; index < comments.length; index++) ...[
                        if (index == 0 ||
                            !_isSameChatDay(
                              comments[index - 1].createdAt,
                              comments[index].createdAt,
                            ))
                          _ChatDateDivider(date: comments[index].createdAt),
                        _MessageBubble(
                          event: comments[index],
                          onOpenAttachment: onOpenAttachment,
                        ),
                      ],
                    ],
                  ),
          ),
          if (attachments.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (var index = 0; index < attachments.length; index++)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.only(left: 12, right: 4),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.attach_file_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        attachments[index].fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove attachment',
                      onPressed:
                          isSending ? null : () => onRemoveAttachment(index),
                      icon: const Icon(Icons.close_rounded, size: 19),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: commentController,
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Message the helpdesk...',
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              suffixIcon: IconButton(
                tooltip: isUploading ? 'Uploading attachment' : 'Attach file',
                onPressed: isUploading || attachments.length >= 5
                    ? null
                    : onAddAttachment,
                icon: isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.attach_file_rounded),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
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
          ),
        ],
      ),
    );
  }
}

class _ChatDateDivider extends StatelessWidget {
  const _ChatDateDivider({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 14),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            child: Text(
              _formatChatDate(date),
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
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
    final outgoing = event.actorRole?.toUpperCase() == 'RESIDENT';
    final sender = event.actor?.trim().isNotEmpty == true
        ? event.actor!.trim()
        : outgoing
            ? 'You'
            : 'Helpdesk team';
    final roleLabel = _chatRoleLabel(event.actorRole);
    final isRead = event.readBy.isNotEmpty;
    final bubbleColor =
        outgoing ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9);

    return Row(
      mainAxisAlignment:
          outgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!outgoing) ...[
          _ChatAvatar(name: sender, outgoing: false),
          const SizedBox(width: 9),
        ],
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: outgoing
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment:
                          outgoing ? WrapAlignment.end : WrapAlignment.start,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          sender,
                          style: const TextStyle(
                            color: AppColors.black,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (roleLabel != null) _ChatRoleBadge(role: roleLabel),
                        Text(
                          _formatChatTimestamp(event.createdAt),
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(outgoing ? 17 : 5),
                          topRight: Radius.circular(outgoing ? 5 : 17),
                          bottomLeft: const Radius.circular(17),
                          bottomRight: const Radius.circular(17),
                        ),
                        border: outgoing
                            ? Border.all(color: const Color(0xFFA7F3D0))
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (event.note != null && event.note!.isNotEmpty)
                            Text(
                              event.note!,
                              style: const TextStyle(
                                color: Color(0xFF1F2937),
                                fontSize: 14,
                                height: 1.45,
                              ),
                            ),
                          for (var index = 0;
                              index < event.attachments.length;
                              index++)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                              ),
                              onPressed: () => onOpenAttachment(
                                event.attachments[index].url,
                              ),
                              icon: const Icon(
                                Icons.attach_file_rounded,
                                size: 15,
                              ),
                              label: Text(
                                event.attachments[index].fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          if (outgoing) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.done_all_rounded,
                                    color: isRead
                                        ? const Color(0xFF38BDF8)
                                        : const Color(0xFF94A3B8),
                                    size: 16,
                                  ),
                                  if (isRead) ...[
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
                  ],
                ),
              ),
            ),
          ),
        ),
        if (outgoing) ...[
          const SizedBox(width: 9),
          _ChatAvatar(name: sender, outgoing: true),
        ],
      ],
    );
  }
}

class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({required this.name, required this.outgoing});

  final String name;
  final bool outgoing;

  @override
  Widget build(BuildContext context) {
    final background =
        outgoing ? const Color(0xFF1D6F42) : const Color(0xFFE2E8F0);
    final foreground = outgoing ? AppColors.white : const Color(0xFF475569);

    return CircleAvatar(
      radius: 20,
      backgroundColor: background,
      child: Text(
        _chatInitials(name),
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ChatRoleBadge extends StatelessWidget {
  const _ChatRoleBadge({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    final isResident = role == 'Resident';
    final isGuard = role == 'Guard';
    final background = isResident
        ? const Color(0xFFDBEAFE)
        : isGuard
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFDCFCE7);
    final foreground = isResident
        ? const Color(0xFF1E40AF)
        : isGuard
            ? const Color(0xFF92400E)
            : const Color(0xFF15803D);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        role,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

String? _chatRoleLabel(String? role) => switch (role?.toUpperCase()) {
      'RESIDENT' => 'Resident',
      'GUARD' => 'Guard',
      null => null,
      _ => 'Admin',
    };

bool _isSameChatDay(DateTime first, DateTime second) {
  final firstLocal = first.toLocal();
  final secondLocal = second.toLocal();
  return firstLocal.year == secondLocal.year &&
      firstLocal.month == secondLocal.month &&
      firstLocal.day == secondLocal.day;
}

String _chatInitials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
  return parts.take(2).map((part) => part[0]).join().toUpperCase();
}

String _formatChatDate(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  return '$day ${_monthAbbreviation(local.month)}, ${local.year}';
}

String _formatChatTimestamp(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final meridiem = local.hour < 12 ? 'AM' : 'PM';
  return '$day ${_monthAbbreviation(local.month)}, '
      '${local.year}, $hour:$minute $meridiem';
}

String _monthAbbreviation(int month) => const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ][month - 1];

class HelpdeskActivitySection extends StatelessWidget {
  const HelpdeskActivitySection({required this.events, super.key});

  final List<HelpdeskEvent> events;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 15),
        childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
        title: const Text(
          'Activity',
          style: TextStyle(
            color: AppColors.black,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${events.length} updates',
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
        children: [
          if (events.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'No activity yet.',
                style: TextStyle(color: AppColors.grey, fontSize: 13),
              ),
            )
          else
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

class _FeedbackUnavailableSection extends StatelessWidget {
  const _FeedbackUnavailableSection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Feedback and rating',
      child: Text(
        message,
        style: const TextStyle(color: AppColors.grey, fontSize: 13),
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
      title: existingRating == null
          ? 'Feedback and rating'
          : 'Your feedback and rating',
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
