import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../data/opinion_poll_models.dart';
import '../data/resident_opinion_poll_repository.dart';
import 'opinion_poll_format.dart';

class ResidentOpinionPollPage extends StatefulWidget {
  const ResidentOpinionPollPage({super.key});

  @override
  State<ResidentOpinionPollPage> createState() =>
      _ResidentOpinionPollPageState();
}

class _ResidentOpinionPollPageState extends State<ResidentOpinionPollPage> {
  final _repository = ResidentOpinionPollRepository();
  final _draftSelections = <String, Set<String>>{};
  final _submittingPollIds = <String>{};
  late Future<List<ResidentOpinionPoll>> _pollsFuture;
  late Future<List<ResidentOpinionPollResponse>> _responsesFuture;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _pollsFuture = _repository.loadPolls(filter: _filter);
    _responsesFuture = _repository.loadMyResponses();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _refreshPolls() async {
    final future = _repository.loadPolls(filter: _filter);
    setState(() {
      _pollsFuture = future;
    });
    await future;
  }

  Future<void> _refreshResponses() async {
    final future = _repository.loadMyResponses();
    setState(() {
      _responsesFuture = future;
    });
    await future;
  }

  Future<void> _refreshAll() async {
    await Future.wait([_refreshPolls(), _refreshResponses()]);
  }

  void _setFilter(String filter) {
    if (_filter == filter) return;
    setState(() {
      _filter = filter;
      _pollsFuture = _repository.loadPolls(filter: filter);
    });
  }

  Set<String> _selectionFor(ResidentOpinionPoll poll) =>
      _draftSelections[poll.id] ??
      poll.myResponse?.selectedOptionIds.toSet() ??
      <String>{};

  void _selectOption(
    ResidentOpinionPoll poll,
    String optionId,
    bool selected,
  ) {
    setState(() {
      final selection = Set<String>.of(_selectionFor(poll));
      if (poll.allowMultiple) {
        if (selected) {
          selection.add(optionId);
        } else {
          selection.remove(optionId);
        }
      } else {
        selection
          ..clear()
          ..add(optionId);
      }
      _draftSelections[poll.id] = selection;
    });
  }

  Future<void> _submitVote(ResidentOpinionPoll poll) async {
    final optionIds = _selectionFor(poll).toList(growable: false);
    if (optionIds.isEmpty) {
      _showMessage('Select at least one option before submitting.');
      return;
    }
    setState(() => _submittingPollIds.add(poll.id));
    try {
      await _repository.vote(poll.id, optionIds);
      if (!mounted) return;
      _draftSelections.remove(poll.id);
      _showMessage('Your response has been recorded.');
      await _refreshAll();
    } catch (error) {
      if (mounted) _showMessage(error.toString(), isError: true);
    } finally {
      if (mounted) {
        setState(() => _submittingPollIds.remove(poll.id));
      }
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
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Opinion Polls'),
            actions: [
              IconButton(
                tooltip: 'Refresh polls',
                onPressed: _refreshAll,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Polls'),
                Tab(text: 'My Responses'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _pollsTab(),
              _responsesTab(),
            ],
          ),
        ),
      );

  Widget _pollsTab() => Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                _filterChip('all', 'All'),
                const SizedBox(width: 8),
                _filterChip('active', 'Active'),
                const SizedBox(width: 8),
                _filterChip('inactive', 'Inactive'),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ResidentOpinionPoll>>(
              future: _pollsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _LoadError(
                    message: snapshot.error.toString(),
                    onRetry: _refreshPolls,
                  );
                }
                final polls = snapshot.data ?? const <ResidentOpinionPoll>[];
                if (polls.isEmpty) {
                  return _EmptyPolls(onRefresh: _refreshPolls);
                }
                return RefreshIndicator(
                  onRefresh: _refreshPolls,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: polls.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _ResidentPollCard(
                      poll: polls[index],
                      selection: _selectionFor(polls[index]),
                      isSubmitting:
                          _submittingPollIds.contains(polls[index].id),
                      onSelect: (optionId, selected) => _selectOption(
                        polls[index],
                        optionId,
                        selected,
                      ),
                      onSubmit: () => _submitVote(polls[index]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );

  Widget _filterChip(String filter, String label) => ChoiceChip(
        label: Text(label),
        selected: _filter == filter,
        onSelected: (_) => _setFilter(filter),
      );

  Widget _responsesTab() => FutureBuilder<List<ResidentOpinionPollResponse>>(
        future: _responsesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _LoadError(
              message: snapshot.error.toString(),
              onRetry: _refreshResponses,
            );
          }
          final responses =
              snapshot.data ?? const <ResidentOpinionPollResponse>[];
          if (responses.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshResponses,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('You have not responded to any polls.')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refreshResponses,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: responses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _MyResponseCard(response: responses[index]),
            ),
          );
        },
      );
}

class _ResidentPollCard extends StatelessWidget {
  const _ResidentPollCard({
    required this.poll,
    required this.selection,
    required this.isSubmitting,
    required this.onSelect,
    required this.onSubmit,
  });

  final ResidentOpinionPoll poll;
  final Set<String> selection;
  final bool isSubmitting;
  final void Function(String optionId, bool selected) onSelect;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final active = poll.status == 'ACTIVE' &&
        poll.effectiveStatus == 'ACTIVE' &&
        DateTime.tryParse(poll.expiresAt)?.isAfter(DateTime.now()) == true;
    final hasResponse = poll.myResponse != null;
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
                _StatusBadge(active: active),
              ],
            ),
            if (poll.description?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              Text(poll.description!),
            ],
            const SizedBox(height: 8),
            Text(
              'Expires ${formatOpinionPollDateTime(poll.expiresAt)} | '
              '${poll.totalVoters} ${poll.totalVoters == 1 ? 'response' : 'responses'}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.grey,
                  ),
            ),
            const SizedBox(height: 12),
            for (final option in poll.options) ...[
              if (poll.allowMultiple)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: selection.contains(option.id),
                  title: Text(option.label),
                  onChanged: active
                      ? (selected) => onSelect(option.id, selected ?? false)
                      : null,
                )
              else
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: option.id,
                  groupValue: selection.isEmpty ? null : selection.first,
                  title: Text(option.label),
                  onChanged: active
                      ? (selected) {
                          if (selected != null) onSelect(selected, true);
                        }
                      : null,
                ),
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (option.percentage / 100).clamp(0.0, 1.0),
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 76,
                    child: Text(
                      '${option.voteCount} | ${option.percentage.toStringAsFixed(1)}%',
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (active)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed:
                      isSubmitting || selection.isEmpty ? null : onSubmit,
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(hasResponse ? 'Update response' : 'Submit vote'),
                ),
              )
            else if (hasResponse)
              Text(
                'Your response: ${poll.myResponse!.selectedLabels.join(', ')}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              )
            else
              const Text(
                'This poll is no longer accepting responses.',
                style: TextStyle(color: AppColors.grey),
              ),
          ],
        ),
      ),
    );
  }
}

class _MyResponseCard extends StatelessWidget {
  const _MyResponseCard({required this.response});

  final ResidentOpinionPollResponse response;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                response.pollTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              if (response.description?.isNotEmpty == true) ...[
                const SizedBox(height: 6),
                Text(response.description!),
              ],
              const SizedBox(height: 8),
              Text(
                'Responded ${formatOpinionPollDateTime(response.respondedAt)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.grey,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your response: ${response.selectedOptions.join(', ')}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              for (final option in response.options) ...[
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
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.success : AppColors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(31),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'active' : 'closed',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyPolls extends StatelessWidget {
  const _EmptyPolls({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 180),
            Center(child: Text('No polls are available.')),
          ],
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
                  color: AppColors.error, size: 40),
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
