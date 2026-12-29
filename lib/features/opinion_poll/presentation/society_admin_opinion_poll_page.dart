import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../data/opinion_poll_models.dart';
import '../data/society_admin_opinion_poll_repository.dart';
import 'opinion_poll_format.dart';
import 'society_admin_opinion_poll_form_dialog.dart';
import 'society_admin_opinion_poll_responses_page.dart';

class SocietyAdminOpinionPollPage extends StatefulWidget {
  const SocietyAdminOpinionPollPage({super.key});

  @override
  State<SocietyAdminOpinionPollPage> createState() =>
      _SocietyAdminOpinionPollPageState();
}

class _SocietyAdminOpinionPollPageState
    extends State<SocietyAdminOpinionPollPage> {
  final _repository = SocietyAdminOpinionPollRepository();
  late Future<List<SocietyOpinionPoll>> _pollsFuture;
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    _pollsFuture = _repository.loadPolls();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadPolls();
    setState(() {
      _pollsFuture = future;
    });
    await future;
  }

  Future<void> _createOrEdit({SocietyOpinionPoll? poll}) async {
    final draft = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => SocietyAdminOpinionPollFormDialog(poll: poll),
    );
    if (draft == null || !mounted) return;
    await _runMutation(() async {
      if (poll == null) {
        await _repository.createPoll(draft);
      } else {
        await _repository.updatePoll(poll.id, draft);
      }
    });
  }

  Future<void> _changeStatus(SocietyOpinionPoll poll) async {
    final nextStatus = poll.status == 'CLOSED' ? 'ACTIVE' : 'CLOSED';
    final expiry = DateTime.tryParse(poll.expiresAt);
    if (nextStatus == 'ACTIVE' &&
        (expiry == null || !expiry.isAfter(DateTime.now()))) {
      _showMessage('An expired poll cannot be reopened.', isError: true);
      return;
    }
    await _runMutation(
      () => _repository.updateStatus(poll.id, status: nextStatus),
    );
  }

  Future<void> _delete(SocietyOpinionPoll poll) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete poll?'),
        content: Text(
          '"${poll.title}" and its responses will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runMutation(() => _repository.deletePoll(poll.id));
  }

  Future<void> _runMutation(Future<void> Function() action) async {
    setState(() => _mutating = true);
    try {
      await action();
      if (!mounted) return;
      await _reload();
    } catch (error) {
      if (mounted) _showMessage(error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.success,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Opinion Polls'),
        actions: [
          IconButton(
            tooltip: 'Create poll',
            onPressed: _mutating ? null : () => _createOrEdit(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<SocietyOpinionPoll>>(
        future: _pollsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _LoadError(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final polls = snapshot.data ?? const <SocietyOpinionPoll>[];
          if (polls.isEmpty) {
            return _EmptyPolls(onCreate: () => _createOrEdit());
          }
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: polls.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _PollCard(
                poll: polls[index],
                busy: _mutating,
                onEdit: () => _createOrEdit(poll: polls[index]),
                onStatus: () => _changeStatus(polls[index]),
                onDelete: () => _delete(polls[index]),
                onResponses: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SocietyAdminOpinionPollResponsesPage(
                      poll: polls[index],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PollCard extends StatelessWidget {
  const _PollCard({
    required this.poll,
    required this.busy,
    required this.onEdit,
    required this.onStatus,
    required this.onDelete,
    required this.onResponses,
  });

  final SocietyOpinionPoll poll;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onStatus;
  final VoidCallback onDelete;
  final VoidCallback onResponses;

  @override
  Widget build(BuildContext context) {
    final active =
        poll.status == 'ACTIVE' && poll.effectiveStatus == 'ACTIVE';
    final statusColor = poll.effectiveStatus == 'ACTIVE'
        ? AppColors.success
        : poll.effectiveStatus == 'SCHEDULED'
            ? AppColors.accent
            : AppColors.grey;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    poll.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                _StatusBadge(label: poll.effectiveStatus, color: statusColor),
              ],
            ),
            if (poll.description?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              Text(poll.description!),
            ],
            const SizedBox(height: 10),
            Text(
              '${_audienceLabel(poll.audience)} | Expires '
              '${formatOpinionPollDateTime(poll.expiresAt)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.grey,
                  ),
            ),
            const SizedBox(height: 12),
            for (final option in poll.options) ...[
              Row(
                children: [
                  Expanded(child: Text(option.label)),
                  Text('${option.voteCount} | '
                      '${option.percentage.toStringAsFixed(1)}%'),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: (option.percentage / 100).clamp(0.0, 1.0),
                minHeight: 5,
                borderRadius: BorderRadius.circular(5),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              '${poll.totalRespondents} responses | '
              '${poll.allowMultiple ? 'Multiple selections' : 'Single selection'}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.grey,
                  ),
            ),
            const Divider(height: 20),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: busy ? null : onResponses,
                  icon: const Icon(Icons.bar_chart_rounded),
                  label: const Text('Responses'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : onStatus,
                  icon: Icon(poll.status == 'CLOSED'
                      ? Icons.play_arrow_rounded
                      : Icons.pause_circle_outline_rounded),
                  label: Text(poll.status == 'CLOSED' ? 'Reopen' : 'Close'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : onDelete,
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete'),
                ),
              ],
            ),
            if (!active && poll.status == 'ACTIVE')
              Text(
                poll.effectiveStatus == 'SCHEDULED'
                    ? 'This poll has not been published yet.'
                    : 'This poll is no longer accepting responses.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.grey,
                    ),
              ),
          ],
        ),
      ),
    );
  }

  String _audienceLabel(String audience) => switch (audience) {
        'ALL_TENANTS' => 'All tenants',
        'ALL_OWNERS_AND_TENANTS' => 'Owners and tenants',
        _ => 'All owners',
      };
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color.withAlpha(31),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label.toLowerCase(),
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

class _EmptyPolls extends StatelessWidget {
  const _EmptyPolls({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.poll_outlined, size: 40, color: AppColors.grey),
              const SizedBox(height: 12),
              const Text('No polls created yet.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create poll'),
              ),
            ],
          ),
        ),
      );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 40, color: AppColors.error),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
}
