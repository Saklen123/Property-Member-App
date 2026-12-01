import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/helpdesk_repository.dart';
import '../widgets/helpdesk_widgets.dart';
import 'helpdesk_ticket_detail_page.dart';
import 'new_helpdesk_request_page.dart';

class MyHelpdeskRequestsPage extends StatefulWidget {
  const MyHelpdeskRequestsPage({super.key});

  @override
  State<MyHelpdeskRequestsPage> createState() => _MyHelpdeskRequestsPageState();
}

class _MyHelpdeskRequestsPageState extends State<MyHelpdeskRequestsPage> {
  final _repository = HelpdeskRepository();
  final _searchController = TextEditingController();
  late Future<List<HelpdeskTicket>> _dataFuture;
  String _search = '';
  String _statusFilter = 'All';
  String _typeFilter = 'All';
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _repository.close();
    super.dispose();
  }

  Future<List<HelpdeskTicket>> _loadData() => _repository.loadMyTickets();

  void _reload() {
    setState(() => _dataFuture = _loadData());
  }

  Future<void> _openNewRequest() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const NewHelpdeskRequestPage(),
      ),
    );
    if (created == true && mounted) _reload();
  }

  Future<void> _openTicket(String id) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => HelpdeskTicketDetailPage(ticketId: id),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _dateRange,
      helpText: 'Filter requests by date',
    );
    if (range != null) setState(() => _dateRange = range);
  }

  Future<void> _reopenTicket(HelpdeskTicket ticket) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Re-open request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tell us why you want to re-open ${ticket.ticketNumber}.',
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
                decoration: const InputDecoration(
                  labelText: 'Comment *',
                  hintText: 'Why do you want to re-open this request?',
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
              child: const Text('Re-open'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (note == null || !mounted) return;

    try {
      await _repository.updateStatus(
        id: ticket.id,
        status: 'OPEN',
        note: note,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request re-opened.')),
      );
      _reload();
    } on HelpdeskException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  List<HelpdeskTicket> _filteredTickets(List<HelpdeskTicket> tickets) {
    final query = _search.trim().toLowerCase();
    final filtered = tickets.where((ticket) {
      final matchesSearch = query.isEmpty ||
          ticket.ticketNumber.toLowerCase().contains(query) ||
          ticket.categoryName.toLowerCase().contains(query) ||
          ticket.description.toLowerCase().contains(query) ||
          (ticket.unitNumber ?? '').toLowerCase().contains(query);
      final matchesStatus = _statusFilter == 'All' ||
          (_statusFilter == 'Open' && ticket.status != HelpdeskStatus.closed) ||
          (_statusFilter == 'Closed' && ticket.status == HelpdeskStatus.closed);
      final matchesType = _typeFilter == 'All' ||
          ticket.requestType == _typeFilter.toUpperCase();
      final matchesDate = _dateRange == null ||
          (!ticket.createdAt.isBefore(_dateRange!.start) &&
              ticket.createdAt.isBefore(
                _dateRange!.end.add(const Duration(days: 1)),
              ));
      return matchesSearch && matchesStatus && matchesType && matchesDate;
    }).toList()
      ..sort((first, second) => second.createdAt.compareTo(first.createdAt));
    return filtered;
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _search = '';
      _statusFilter = 'All';
      _typeFilter = 'All';
      _dateRange = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('My Requests'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewRequest,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Request'),
      ),
      body: FutureBuilder<List<HelpdeskTicket>>(
        future: _dataFuture,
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
              message: 'No HelpDesk data was returned.',
              onRetry: _reload,
            );
          }
          return _buildRequests(data);
        },
      ),
    );
  }

  Widget _buildRequests(List<HelpdeskTicket> allTickets) {
    final tickets = _filteredTickets(allTickets);
    final hasFilters = _search.isNotEmpty ||
        _statusFilter != 'All' ||
        _typeFilter != 'All' ||
        _dateRange != null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 16, 12),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value),
                  decoration: InputDecoration(
                    hintText: 'Search requests',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: _dateRange == null
                              ? 'Filter by date'
                              : 'Date: ${formatHelpdeskDate(_dateRange!.start)} – ${formatHelpdeskDate(_dateRange!.end)}',
                          onPressed: _chooseDateRange,
                          color: _dateRange == null
                              ? AppColors.grey
                              : AppColors.primary,
                          icon: const Icon(Icons.calendar_month_rounded),
                        ),
                        if (_search.isNotEmpty)
                          IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _search = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                      ],
                    ),
                    filled: true,
                    fillColor: AppColors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: AppColors.lightGrey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: AppColors.lightGrey),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'Status: $_statusFilter',
                      icon: Icons.filter_list_rounded,
                      onTap: () => _selectStatus(),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label:
                          _typeFilter == 'All' ? 'Request type' : _typeFilter,
                      onTap: () => _selectType(),
                    ),
                    if (hasFilters) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Clear'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: tickets.isEmpty
              ? _EmptyRequests(
                  hasRequests: allTickets.isNotEmpty,
                  onCreate: _openNewRequest,
                )
              : RefreshIndicator(
                  onRefresh: () async {
                    final future = _loadData();
                    setState(() => _dataFuture = future);
                    await future;
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: tickets.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final ticket = tickets[index];
                      return _TicketCard(
                        ticket: ticket,
                        onTap: () => _openTicket(ticket.id),
                        onReopen: () => _reopenTicket(ticket),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _selectStatus() async {
    final value = await _chooseFilter(
      title: 'Filter by status',
      current: _statusFilter,
      options: const ['All', 'Open', 'Closed'],
    );
    if (value != null) setState(() => _statusFilter = value);
  }

  Future<void> _selectType() async {
    final value = await _chooseFilter(
      title: 'Filter by request type',
      current: _typeFilter,
      options: const ['All', 'Personal', 'Community'],
    );
    if (value != null) setState(() => _typeFilter = value);
  }

  Future<String?> _chooseFilter({
    required String title,
    required String current,
    required List<String> options,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final option in options)
              ListTile(
                title: Text(option),
                trailing: option == current
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      onPressed: onTap,
      avatar: icon == null
          ? null
          : Icon(icon, size: 16, color: AppColors.primaryLight),
      label: Text(label),
      labelStyle: const TextStyle(
        color: AppColors.primaryLight,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: AppColors.white,
      side: const BorderSide(color: AppColors.primaryTintStrong),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.ticket,
    required this.onTap,
    required this.onReopen,
  });

  final HelpdeskTicket ticket;
  final VoidCallback onTap;
  final VoidCallback onReopen;

  @override
  Widget build(BuildContext context) {
    final requestType = ticket.requestType == 'COMMUNITY'
        ? 'Community'
        : ticket.unitNumber == null
            ? 'Personal'
            : 'Personal (${ticket.unitNumber})';
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  HelpdeskStatusBadge(status: ticket.status),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                ticket.categoryName,
                style: const TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (ticket.subCategory != null &&
                  ticket.subCategory!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  ticket.subCategory!,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                ticket.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    ticket.requestType == 'COMMUNITY'
                        ? Icons.groups_rounded
                        : Icons.home_outlined,
                    color: AppColors.grey,
                    size: 15,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      requestType,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  if (ticket.isUrgent) ...[
                    const HelpdeskUrgentBadge(),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    formatHelpdeskDateTime(ticket.createdAt),
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              if (ticket.status == HelpdeskStatus.closed) ...[
                const Divider(height: 18),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onReopen,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Re-open'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests({
    required this.hasRequests,
    required this.onCreate,
  });

  final bool hasRequests;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.inbox_outlined,
              size: 48,
              color: AppColors.grey,
            ),
            const SizedBox(height: 12),
            Text(
              hasRequests
                  ? 'No requests match these filters.'
                  : 'You have not raised any requests yet.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 14,
              ),
            ),
            if (!hasRequests) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create a request'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
