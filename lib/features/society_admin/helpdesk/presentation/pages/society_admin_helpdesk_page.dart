import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../helpdesk/data/helpdesk_repository.dart';
import '../../../../helpdesk/presentation/widgets/helpdesk_widgets.dart';
import '../../../data/society_admin_api.dart';
import '../../../units_users/data/units_users_models.dart';
import '../../../units_users/data/units_users_repository.dart';
import 'society_admin_helpdesk_create_page.dart';
import 'society_admin_helpdesk_ticket_page.dart';

class SocietyAdminHelpdeskPage extends StatefulWidget {
  const SocietyAdminHelpdeskPage({
    super.key,
    this.showAppBar = true,
    this.helpdeskRepository,
    this.unitsRepository,
  });

  final bool showAppBar;
  final HelpdeskRepository? helpdeskRepository;
  final SocietyAdminUnitsUsersRepository? unitsRepository;

  @override
  State<SocietyAdminHelpdeskPage> createState() =>
      _SocietyAdminHelpdeskPageState();
}

class _SocietyAdminHelpdeskPageState extends State<SocietyAdminHelpdeskPage>
    with WidgetsBindingObserver {
  late final HelpdeskRepository _helpdeskRepository;
  late final SocietyAdminUnitsUsersRepository _unitsRepository;
  late final bool _ownsHelpdeskRepository;
  late final bool _ownsUnitsRepository;
  final _searchController = TextEditingController();
  late Future<_HelpdeskPageData> _data;
  String _status = 'OPEN';
  String? _categoryId;
  String _requestType = 'ALL';
  String _search = '';
  String? _ticketRefreshError;
  bool _refreshingTickets = false;
  Timer? _ticketRefreshTimer;

  @override
  void initState() {
    super.initState();
    _ownsHelpdeskRepository = widget.helpdeskRepository == null;
    _ownsUnitsRepository = widget.unitsRepository == null;
    _helpdeskRepository = widget.helpdeskRepository ?? HelpdeskRepository();
    _unitsRepository =
        widget.unitsRepository ?? SocietyAdminUnitsUsersRepository();
    WidgetsBinding.instance.addObserver(this);
    _data = _load();
    _ticketRefreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(_refreshOpenTickets()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticketRefreshTimer?.cancel();
    if (_ownsHelpdeskRepository) _helpdeskRepository.close();
    if (_ownsUnitsRepository) _unitsRepository.close();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshOpenTickets());
    }
  }

  Future<_HelpdeskPageData> _load() async {
    late final List<HelpdeskTicket> tickets;
    late final List<HelpdeskCategory> categories;
    late final List<SocietyAdminUnit> units;
    await Future.wait<void>([
      _helpdeskRepository
          .loadAdminTickets(_status)
          .then<void>((value) => tickets = value),
      _helpdeskRepository
          .loadAdminCategories()
          .then<void>((value) => categories = value),
      _unitsRepository.loadUnits().then<void>((value) => units = value),
    ]);
    return _HelpdeskPageData(
      tickets: tickets,
      categories: categories,
      units: units,
    );
  }

  void _reload() {
    setState(() => _data = _load());
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() => _data = future);
    try {
      await future;
    } on HelpdeskException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _refreshOpenTickets() async {
    if (_status != 'OPEN' || _refreshingTickets) return;
    _refreshingTickets = true;
    final requestedStatus = _status;
    try {
      final currentData = await _data;
      final tickets =
          await _helpdeskRepository.loadAdminTickets(requestedStatus);
      if (!mounted || requestedStatus != _status) return;
      setState(() {
        _ticketRefreshError = null;
        _data = Future.value(
          _HelpdeskPageData(
            tickets: tickets,
            categories: currentData.categories,
            units: currentData.units,
          ),
        );
      });
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _ticketRefreshError = error.message);
    } on SocietyAdminApiException catch (error) {
      if (mounted) setState(() => _ticketRefreshError = error.message);
    } finally {
      _refreshingTickets = false;
    }
  }

  Future<void> _create(_HelpdeskPageData data) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SocietyAdminHelpdeskCreatePage(
          categories: data.categories,
          units: data.units,
        ),
      ),
    );
    if (created == true && mounted) {
      setState(() {
        _status = 'OPEN';
        _categoryId = null;
        _requestType = 'ALL';
        _search = '';
        _searchController.clear();
        _ticketRefreshError = null;
        _data = _load();
      });
    }
  }

  Future<void> _openTicket(
    HelpdeskTicket ticket,
    List<HelpdeskCategory> categories,
  ) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SocietyAdminHelpdeskTicketPage(
          ticketId: ticket.id,
          categories: categories,
        ),
      ),
    );
    if (mounted) _reload();
  }

  List<HelpdeskTicket> _filteredTickets(_HelpdeskPageData data) {
    final query = _search.trim().toLowerCase();
    return data.tickets.where((ticket) {
      final matchesSearch = query.isEmpty ||
          ticket.ticketNumber.toLowerCase().contains(query) ||
          ticket.categoryName.toLowerCase().contains(query) ||
          ticket.description.toLowerCase().contains(query) ||
          (ticket.raisedByName ?? '').toLowerCase().contains(query) ||
          (ticket.unitNumber ?? '').toLowerCase().contains(query);
      final matchesCategory =
          _categoryId == null || ticket.categoryId == _categoryId;
      final matchesType =
          _requestType == 'ALL' || ticket.requestType == _requestType;
      return matchesSearch && matchesCategory && matchesType;
    }).toList()
      ..sort((first, second) => second.createdAt.compareTo(first.createdAt));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              title: const Text(
                'Helpdesk',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              actions: [
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            )
          : null,
      body: SafeArea(
        top: true,
        bottom: false,
        child: FutureBuilder<_HelpdeskPageData>(
          future: _data,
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
                message: 'No helpdesk data was returned.',
                onRetry: _reload,
              );
            }
            return _buildContent(data);
          },
        ),
      ),
      floatingActionButton: FutureBuilder<_HelpdeskPageData>(
        future: _data,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (data == null) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _create(data),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create request'),
          );
        },
      ),
    );
  }

  Widget _buildContent(_HelpdeskPageData data) {
    final tickets = _filteredTickets(data);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _StatusChoice(
                      label: 'Open requests',
                      selected: _status == 'OPEN',
                      onTap: () {
                        if (_status == 'OPEN') return;
                        setState(() {
                          _status = 'OPEN';
                          _categoryId = null;
                          _data = _load();
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatusChoice(
                      label: 'Closed requests',
                      selected: _status == 'CLOSED',
                      onTap: () {
                        if (_status == 'CLOSED') return;
                        setState(() {
                          _status = 'CLOSED';
                          _categoryId = null;
                          _data = _load();
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _search = value),
                decoration: InputDecoration(
                  hintText: 'Search requests',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _search = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: AppColors.lightGrey),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _categoryId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All categories'),
                        ),
                        for (final category in data.categories)
                          DropdownMenuItem<String?>(
                            value: category.id,
                            child: Text(category.name),
                          ),
                      ],
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _requestType,
                      decoration: const InputDecoration(
                        labelText: 'Request type',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'ALL',
                          child: Text('All types'),
                        ),
                        DropdownMenuItem(
                          value: 'PERSONAL',
                          child: Text('Personal'),
                        ),
                        DropdownMenuItem(
                          value: 'COMMUNITY',
                          child: Text('Community'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _requestType = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_ticketRefreshError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Could not refresh requests: $_ticketRefreshError',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        Expanded(
          child: tickets.isEmpty
              ? _EmptyRequests(
                  hasFilters: _search.isNotEmpty ||
                      _categoryId != null ||
                      _requestType != 'ALL',
                  status: _status,
                  onCreate: () => _create(data),
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: tickets.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final ticket = tickets[index];
                      return _AdminTicketCard(
                        ticket: ticket,
                        onTap: () => _openTicket(ticket, data.categories),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _HelpdeskPageData {
  const _HelpdeskPageData({
    required this.tickets,
    required this.categories,
    required this.units,
  });

  final List<HelpdeskTicket> tickets;
  final List<HelpdeskCategory> categories;
  final List<SocietyAdminUnit> units;
}

class _StatusChoice extends StatelessWidget {
  const _StatusChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.grey,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminTicketCard extends StatelessWidget {
  const _AdminTicketCard({required this.ticket, required this.onTap});

  final HelpdeskTicket ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final requestType = ticket.requestType == 'COMMUNITY'
        ? 'Community'
        : ticket.unitNumber == null
            ? 'Personal'
            : 'Personal · ${ticket.unitNumber}';
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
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
              const SizedBox(height: 8),
              Text(
                ticket.categoryName,
                style: const TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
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
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 15,
                    color: AppColors.grey,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${ticket.raisedByName ?? 'Unknown'} · $requestType',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests({
    required this.hasFilters,
    required this.status,
    required this.onCreate,
  });

  final bool hasFilters;
  final String status;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(28),
      children: [
        const SizedBox(height: 55),
        const Icon(
          Icons.inbox_outlined,
          size: 48,
          color: AppColors.primaryLight,
        ),
        const SizedBox(height: 12),
        Text(
          hasFilters
              ? 'No requests match your filters.'
              : 'No ${status == 'CLOSED' ? 'closed' : 'open'} requests yet.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.grey, fontSize: 14),
        ),
        if (!hasFilters) ...[
          const SizedBox(height: 14),
          Center(
            child: OutlinedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create request'),
            ),
          ),
        ],
      ],
    );
  }
}
