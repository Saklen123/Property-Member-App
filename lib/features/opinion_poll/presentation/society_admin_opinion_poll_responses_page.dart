import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/in_app_file_preview.dart';
import '../data/opinion_poll_models.dart';
import '../data/society_admin_opinion_poll_repository.dart';
import 'opinion_poll_format.dart';

class SocietyAdminOpinionPollResponsesPage extends StatefulWidget {
  const SocietyAdminOpinionPollResponsesPage({
    super.key,
    required this.poll,
  });

  final SocietyOpinionPoll poll;

  @override
  State<SocietyAdminOpinionPollResponsesPage> createState() =>
      _SocietyAdminOpinionPollResponsesPageState();
}

class _SocietyAdminOpinionPollResponsesPageState
    extends State<SocietyAdminOpinionPollResponsesPage> {
  static const _pageSize = 20;
  final _repository = SocietyAdminOpinionPollRepository();
  final _searchController = TextEditingController();
  late Future<SocietyOpinionPollResponses> _responsesFuture;
  int _page = 1;
  String? _fromDate;
  String? _toDate;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _responsesFuture = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _repository.close();
    super.dispose();
  }

  Future<SocietyOpinionPollResponses> _load() => _repository.loadResponses(
        widget.poll.id,
        page: _page,
        limit: _pageSize,
        search: _search,
        fromDate: _fromDate,
        toDate: _toDate,
      );

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _responsesFuture = future;
    });
    await future;
  }

  void _searchResponses() {
    setState(() {
      _search = _searchController.text.trim();
      _page = 1;
      _responsesFuture = _load();
    });
  }

  Future<void> _pickDate({required bool isFromDate}) async {
    final currentValue = isFromDate ? _fromDate : _toDate;
    final parsedDate =
        currentValue == null ? null : DateTime.tryParse(currentValue);
    final picked = await showDatePicker(
      context: context,
      initialDate: parsedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    final other = isFromDate ? _toDate : _fromDate;
    if (other != null &&
        (isFromDate ? formatted.compareTo(other) : other.compareTo(formatted)) >
            0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The start date must be on or before the end date.'),
        ),
      );
      return;
    }
    setState(() {
      if (isFromDate) {
        _fromDate = formatted;
      } else {
        _toDate = formatted;
      }
      _page = 1;
      _responsesFuture = _load();
    });
  }

  void _clearDates() {
    setState(() {
      _fromDate = null;
      _toDate = null;
      _page = 1;
      _responsesFuture = _load();
    });
  }

  void _changePage(int page) {
    setState(() {
      _page = page;
      _responsesFuture = _load();
    });
  }

  Future<void> _exportPdf() => showInAppFilePreview(
        context,
        '',
        title: 'Poll responses PDF',
        fileName: 'poll-responses-${widget.poll.id}.pdf',
        loadFile: () => _repository.downloadResponsesPdf(
          widget.poll.id,
          search: _search,
          fromDate: _fromDate,
          toDate: _toDate,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Poll Responses'),
        actions: [
          IconButton(
            tooltip: 'Export filtered responses as PDF',
            onPressed: _exportPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: FutureBuilder<SocietyOpinionPollResponses>(
        future: _responsesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ReportError(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }
          final report = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  report.pollTitle,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${report.totalRespondents} responded | '
                  '${report.responseRate.toStringAsFixed(1)}% of '
                  '${report.totalEligibleResidents} eligible residents',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.grey,
                      ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchResponses(),
                  decoration: InputDecoration(
                    hintText: 'Search resident or unit',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Search',
                      onPressed: _searchResponses,
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickDate(isFromDate: true),
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_fromDate ?? 'From date'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickDate(isFromDate: false),
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_toDate ?? 'To date'),
                    ),
                    if (_fromDate != null || _toDate != null)
                      TextButton(
                        onPressed: _clearDates,
                        child: const Text('Clear dates'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (report.rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                        child: Text('No responses match these filters.')),
                  )
                else
                  for (final row in report.rows) _ResponseCard(row: row),
                const SizedBox(height: 12),
                if (report.totalPages > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Page ${report.page} of ${report.totalPages}'),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous page',
                            onPressed: report.page > 1
                                ? () => _changePage(report.page - 1)
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          IconButton(
                            tooltip: 'Next page',
                            onPressed: report.page < report.totalPages
                                ? () => _changePage(report.page + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ResponseCard extends StatelessWidget {
  const _ResponseCard({required this.row});

  final OpinionPollResponseRow row;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.residentName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(row.unit, style: const TextStyle(color: AppColors.grey)),
                ],
              ),
              const SizedBox(height: 8),
              Text(row.response.join(', ')),
              const SizedBox(height: 6),
              Text(
                formatOpinionPollDateTime(row.responseDateTime),
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.grey),
              ),
            ],
          ),
        ),
      );
}

class _ReportError extends StatelessWidget {
  const _ReportError({required this.message, required this.onRetry});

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
