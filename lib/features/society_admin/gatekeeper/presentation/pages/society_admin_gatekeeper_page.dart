import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_gatekeeper_repository.dart';
import 'society_admin_move_in_out_page.dart';

enum _GatekeeperDatePreset { today, sevenDays, thirtyDays, thisMonth }

enum SocietyAdminGatekeeperSection {
  visitors,
  moveInOut,
  incidents,
  patrol,
  usage
}

class SocietyAdminGatekeeperPage extends StatefulWidget {
  const SocietyAdminGatekeeperPage({
    super.key,
    this.visibleSections,
  });

  final Set<SocietyAdminGatekeeperSection>? visibleSections;

  @override
  State<SocietyAdminGatekeeperPage> createState() =>
      _SocietyAdminGatekeeperPageState();
}

class _SocietyAdminGatekeeperPageState
    extends State<SocietyAdminGatekeeperPage> {
  final _repository = SocietyAdminGatekeeperRepository();
  late DateTime _from;
  late DateTime _to;
  Future<SocietyGatekeeperOverview>? _overview;

  Set<SocietyAdminGatekeeperSection> get _sections =>
      widget.visibleSections ?? SocietyAdminGatekeeperSection.values.toSet();

  bool get _hasOverviewSections => _sections.any(
        (section) => section != SocietyAdminGatekeeperSection.moveInOut,
      );

  bool get _visitorsOnly =>
      _sections.length == 1 &&
      _sections.contains(SocietyAdminGatekeeperSection.visitors);

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _from = DateTime(today.year, today.month, 1);
    _to = DateTime(today.year, today.month, today.day);
    if (_hasOverviewSections) _overview = _loadOverview();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  String get _fromText => _dateText(_from);
  String get _toText => _dateText(_to);

  Future<SocietyGatekeeperOverview> _loadOverview() => _repository.loadOverview(
        from: _fromText,
        to: _toText,
        visitorsOnly: _visitorsOnly,
      );

  void _reload() {
    if (!_hasOverviewSections) return;
    setState(() => _overview = _loadOverview());
  }

  Future<void> _refresh() async {
    if (!_hasOverviewSections) return;
    final future = _loadOverview();
    setState(() => _overview = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _chooseDate({required bool chooseStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: chooseStart ? _from : _to,
      firstDate: chooseStart ? DateTime(2000) : _from,
      lastDate: chooseStart ? _to : DateTime.now(),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (chooseStart) {
        _from = DateTime(selected.year, selected.month, selected.day);
      } else {
        _to = DateTime(selected.year, selected.month, selected.day);
      }
      _overview = _loadOverview();
    });
  }

  void _setDatePreset(_GatekeeperDatePreset preset) {
    final today = DateTime.now();
    final end = DateTime(today.year, today.month, today.day);
    final start = switch (preset) {
      _GatekeeperDatePreset.today => end,
      _GatekeeperDatePreset.sevenDays => end.subtract(const Duration(days: 6)),
      _GatekeeperDatePreset.thirtyDays =>
        end.subtract(const Duration(days: 29)),
      _GatekeeperDatePreset.thisMonth => DateTime(today.year, today.month),
    };
    setState(() {
      _from = start;
      _to = end;
      _overview = _loadOverview();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sections.toList(growable: false);
    return DefaultTabController(
      length: sections.length,
      child: Builder(
        builder: (context) {
          final tabController = DefaultTabController.of(context);
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              title: const Text(
                'Gatekeeper',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              bottom: TabBar(
                isScrollable: true,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: AppColors.accentLight,
                tabs: [
                  for (final section in sections)
                    Tab(
                        text: switch (section) {
                      SocietyAdminGatekeeperSection.visitors => 'Visitors',
                      SocietyAdminGatekeeperSection.moveInOut => 'Move In/Out',
                      SocietyAdminGatekeeperSection.incidents => 'Incidents',
                      SocietyAdminGatekeeperSection.patrol => 'Patrol',
                      SocietyAdminGatekeeperSection.usage => 'Usage',
                    }),
                ],
              ),
            ),
            body: Column(
              children: [
                AnimatedBuilder(
                  animation: tabController,
                  builder: (context, _) {
                    if (!_hasOverviewSections ||
                        _visitorsOnly ||
                        sections[tabController.index] ==
                            SocietyAdminGatekeeperSection.moveInOut) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: _GatekeeperDateFilter(
                        from: _fromText,
                        to: _toText,
                        onChooseFrom: () => _chooseDate(chooseStart: true),
                        onChooseTo: () => _chooseDate(chooseStart: false),
                        onSelectPreset: _setDatePreset,
                      ),
                    );
                  },
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      for (final section in sections)
                        switch (section) {
                          SocietyAdminGatekeeperSection.visitors =>
                            _overviewTab(
                              (data) => _VisitorsTab(
                                checkedIn: data.checkedInVisitors,
                                checkedOut: data.checkedOutVisitors,
                                unavailableServices: data.unavailableServices,
                                from: _visitorsOnly ? null : _fromText,
                                to: _visitorsOnly ? null : _toText,
                                onRefresh: _refresh,
                              ),
                            ),
                          SocietyAdminGatekeeperSection.moveInOut =>
                            const _MoveInOutTab(),
                          SocietyAdminGatekeeperSection.incidents =>
                            _overviewTab(
                              (data) => _IncidentsTab(
                                incidents: data.incidents,
                                unavailable: data.unavailableServices
                                    .contains('incidents'),
                                from: _fromText,
                                to: _toText,
                                onRefresh: _refresh,
                              ),
                            ),
                          SocietyAdminGatekeeperSection.patrol => _overviewTab(
                              (data) => _PatrolTab(
                                patrolReports: data.patrolReports,
                                unavailable:
                                    data.unavailableServices.contains('patrol'),
                                onLoadDayDetails:
                                    _repository.loadPatrolDayDetails,
                                onLoadRecentScans: () =>
                                    _repository.loadRecentPatrolScans(),
                                onRefresh: _refresh,
                              ),
                            ),
                          SocietyAdminGatekeeperSection.usage => _overviewTab(
                              (data) => _UsageTab(
                                usage: data.usage,
                                wrongVisitorEntries: data.wrongVisitorEntries,
                                stayDurations: data.stayDurations,
                                unavailableServices: data.unavailableServices,
                                unavailable: data.unavailableServices
                                    .contains('usage-summary'),
                                onRefresh: _refresh,
                              ),
                            ),
                        },
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _overviewTab(
    Widget Function(SocietyGatekeeperOverview data) builder,
  ) =>
      FutureBuilder<SocietyGatekeeperOverview>(
        future: _overview,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _GatekeeperErrorView(
              message: _errorMessage(snapshot.error!),
              onRetry: _reload,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return builder(snapshot.data!);
        },
      );
}

class _GatekeeperDateFilter extends StatelessWidget {
  const _GatekeeperDateFilter({
    required this.from,
    required this.to,
    required this.onChooseFrom,
    required this.onChooseTo,
    required this.onSelectPreset,
  });

  final String from;
  final String to;
  final VoidCallback onChooseFrom;
  final VoidCallback onChooseTo;
  final ValueChanged<_GatekeeperDatePreset> onSelectPreset;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Card(
          color: AppColors.surface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.lightGrey),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: 'From',
                    date: from,
                    onPressed: onChooseFrom,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DateButton(
                    label: 'To',
                    date: to,
                    onPressed: onChooseTo,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _datePresetChip('Today', _GatekeeperDatePreset.today),
              _datePresetChip('7 days', _GatekeeperDatePreset.sevenDays),
              _datePresetChip('30 days', _GatekeeperDatePreset.thirtyDays),
              _datePresetChip('This month', _GatekeeperDatePreset.thisMonth),
            ],
          ),
        ),
      ],
    );
  }

  Widget _datePresetChip(String label, _GatekeeperDatePreset preset) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ActionChip(
          label: Text(label),
          onPressed: () => onSelectPreset(preset),
        ),
      );
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.date,
    required this.onPressed,
  });

  final String label;
  final String date;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.grey, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 14),
              const SizedBox(width: 6),
              Text(
                date,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _VisitorFilter { all, inside, overdue, checkedOut }

class _VisitorsTab extends StatefulWidget {
  const _VisitorsTab({
    required this.checkedIn,
    required this.checkedOut,
    required this.unavailableServices,
    this.from,
    this.to,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperVisitor> checkedIn;
  final List<SocietyGatekeeperVisitor> checkedOut;
  final Set<String> unavailableServices;
  final String? from;
  final String? to;
  final Future<void> Function() onRefresh;

  @override
  State<_VisitorsTab> createState() => _VisitorsTabState();
}

class _VisitorsTabState extends State<_VisitorsTab> {
  String _query = '';
  _VisitorFilter _filter = _VisitorFilter.all;

  bool _matchesSearch(SocietyGatekeeperVisitor visitor) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return true;
    final purpose = visitor.purpose ?? visitor.entryReasonName ?? '';
    return [
      visitor.name,
      visitor.unitLabel,
      visitor.mobileNumber,
      visitor.vehicleNumber ?? '',
      purpose,
      visitor.subPurpose ?? '',
    ].any((value) => value.toLowerCase().contains(query));
  }

  @override
  Widget build(BuildContext context) {
    final checkedIn = widget.checkedIn
        .where(_matchesSearch)
        .where((visitor) => _isWithinDateRange(
              visitor.checkedInAt,
              widget.from,
              widget.to,
            ))
        .where(
          (visitor) =>
              _filter == _VisitorFilter.all ||
              _filter == _VisitorFilter.inside ||
              (_filter == _VisitorFilter.overdue && visitor.overdue),
        )
        .toList(growable: false);
    final checkedOut = widget.checkedOut
        .where(_matchesSearch)
        .where((visitor) => _isWithinDateRange(
              visitor.checkedOutAt ?? visitor.checkedInAt,
              widget.from,
              widget.to,
            ))
        .where(
          (_) =>
              _filter == _VisitorFilter.all ||
              _filter == _VisitorFilter.checkedOut,
        )
        .toList(growable: false);
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.unavailableServices.contains('visitors.checked-in'))
            const _ServiceUnavailableCard()
          else
            _GatekeeperMetricCard(
              title: 'Visitors currently inside',
              value: widget.checkedIn.length.toString(),
              icon: Icons.login_rounded,
            ),
          const SizedBox(height: 10),
          _GatekeeperSearchField(
            hint: 'Search visitor, phone, unit or purpose',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              _visitorFilterChip('All', _VisitorFilter.all),
              _visitorFilterChip('Inside', _VisitorFilter.inside),
              _visitorFilterChip('Overdue', _VisitorFilter.overdue),
              _visitorFilterChip('Checked out', _VisitorFilter.checkedOut),
            ],
          ),
          const SizedBox(height: 8),
          if (_filter != _VisitorFilter.checkedOut) ...[
            _SectionHeading(title: 'Checked in (${checkedIn.length})'),
            const SizedBox(height: 8),
            if (widget.unavailableServices.contains('visitors.checked-in'))
              const _ServiceUnavailableCard()
            else if (checkedIn.isEmpty)
              const _GatekeeperEmptyView(
                message: 'No visitors match these filters.',
              )
            else
              ...checkedIn.map(
                (visitor) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _VisitorCard(visitor: visitor),
                ),
              ),
          ],
          if (_filter == _VisitorFilter.all ||
              _filter == _VisitorFilter.checkedOut) ...[
            const SizedBox(height: 8),
            _SectionHeading(
              title: 'Recently checked out (${checkedOut.length})',
            ),
            const SizedBox(height: 8),
            if (widget.unavailableServices.contains('visitors.checked-out'))
              const _ServiceUnavailableCard()
            else if (checkedOut.isEmpty)
              const _GatekeeperEmptyView(
                message: 'No checked-out visitors match these filters.',
              )
            else
              ...checkedOut.map(
                (visitor) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _VisitorCard(visitor: visitor),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _visitorFilterChip(String label, _VisitorFilter filter) => ChoiceChip(
        label: Text(label),
        selected: _filter == filter,
        onSelected: (_) => setState(() => _filter = filter),
      );
}

class _VisitorCard extends StatelessWidget {
  const _VisitorCard({required this.visitor});

  final SocietyGatekeeperVisitor visitor;

  @override
  Widget build(BuildContext context) {
    final purpose = visitor.purpose?.trim();
    final displayPurpose = purpose != null && purpose.isNotEmpty
        ? purpose
        : visitor.entryReasonName;
    final details = [
      displayPurpose,
      visitor.subPurpose,
      visitor.mobileNumber,
      visitor.vehicleNumber,
    ].whereType<String>().where((text) => text.isNotEmpty).join(' · ');
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    visitor.name,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                _GatekeeperStatusBadge(
                  status: visitor.overdue ? 'OVERDUE' : visitor.status,
                  warning: visitor.overdue,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${visitor.unitLabel} · In ${visitor.checkedInAt}'
              '${visitor.checkedOutAt == null ? '' : ' · Out ${visitor.checkedOutAt}'}',
              style: const TextStyle(color: AppColors.grey, fontSize: 11),
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                details,
                style: const TextStyle(color: AppColors.grey, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MoveInOutTab extends StatelessWidget {
  const _MoveInOutTab();

  @override
  Widget build(BuildContext context) => const SocietyAdminMoveInOutPage(
        embedded: true,
        accentColor: AppColors.primary,
        accentTint: AppColors.primaryTint,
        canvasColor: AppColors.background,
      );
}

class _IncidentsTab extends StatefulWidget {
  const _IncidentsTab({
    required this.incidents,
    required this.unavailable,
    required this.from,
    required this.to,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperIncident> incidents;
  final bool unavailable;
  final String from;
  final String to;
  final Future<void> Function() onRefresh;

  @override
  State<_IncidentsTab> createState() => _IncidentsTabState();
}

class _IncidentsTabState extends State<_IncidentsTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final incidents = widget.incidents.where((incident) {
      final searchable = [
        incident.description,
        incident.categoryId,
        incident.gateId ?? '',
        incident.occurredAt,
      ].any((value) => value.toLowerCase().contains(query));
      return (query.isEmpty || searchable) &&
          _isWithinDateRange(incident.occurredAt, widget.from, widget.to);
    }).toList(growable: true)
      ..sort((first, second) {
        final firstDate = DateTime.tryParse(first.occurredAt);
        final secondDate = DateTime.tryParse(second.occurredAt);
        if (firstDate == null || secondDate == null) return 0;
        return secondDate.compareTo(firstDate);
      });
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!widget.unavailable)
            _GatekeeperMetricCard(
              title: 'Incident reports',
              value: widget.incidents.length.toString(),
              icon: Icons.report_gmailerrorred_rounded,
            ),
          const SizedBox(height: 10),
          _GatekeeperSearchField(
            hint: 'Search incidents, category or gate',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          _SectionHeading(title: 'Incidents (${incidents.length})'),
          const SizedBox(height: 8),
          if (widget.unavailable)
            const _ServiceUnavailableCard()
          else if (incidents.isEmpty)
            const _GatekeeperEmptyView(
              message: 'No incidents match these filters.',
            )
          else
            ...incidents.map(
              (incident) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _RecordCard(
                  title: incident.description,
                  subtitle:
                      '${incident.occurredAt} · Category ${incident.categoryId}',
                  details: [
                    if (incident.gateId?.isNotEmpty == true)
                      'Gate ${incident.gateId}',
                  ],
                  status: 'REPORTED',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PatrolTab extends StatefulWidget {
  const _PatrolTab({
    required this.patrolReports,
    required this.unavailable,
    required this.onLoadDayDetails,
    required this.onLoadRecentScans,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperPatrolReportRow> patrolReports;
  final bool unavailable;
  final Future<List<SocietyGatekeeperPatrolScanDetail>> Function(String date)
      onLoadDayDetails;
  final Future<List<SocietyGatekeeperPatrolScanDetail>> Function()
      onLoadRecentScans;
  final Future<void> Function() onRefresh;

  @override
  State<_PatrolTab> createState() => _PatrolTabState();
}

enum _PatrolFilter { all, scanned, noScans, locationMismatch }

class _PatrolTabState extends State<_PatrolTab> {
  String _query = '';
  _PatrolFilter _filter = _PatrolFilter.all;
  late Future<List<SocietyGatekeeperPatrolScanDetail>> _recentScans;

  @override
  void initState() {
    super.initState();
    _recentScans = widget.onLoadRecentScans();
  }

  Future<void> _refresh() async {
    await widget.onRefresh();
    if (mounted) {
      setState(() => _recentScans = widget.onLoadRecentScans());
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanCount = widget.patrolReports.fold<int>(
      0,
      (total, report) => total + report.scanCount,
    );
    final query = _query.trim().toLowerCase();
    final reportsByDate = <String, List<SocietyGatekeeperPatrolReportRow>>{};
    for (final report in widget.patrolReports) {
      final hasScans = report.scanCount > 0;
      final matchesFilter = switch (_filter) {
        _PatrolFilter.all => true,
        _PatrolFilter.scanned => hasScans,
        _PatrolFilter.noScans => !hasScans,
        _PatrolFilter.locationMismatch => report.locationMismatch == true,
      };
      final matchesSearch = query.isEmpty ||
          report.date.toLowerCase().contains(query) ||
          report.checkpointName.toLowerCase().contains(query) ||
          (report.guardName ?? '').toLowerCase().contains(query);
      if (!matchesFilter || !matchesSearch) continue;
      (reportsByDate[report.date] ??= []).add(report);
    }
    final dates = reportsByDate.keys.toList()
      ..sort((first, second) => second.compareTo(first));

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.unavailable)
            const _ServiceUnavailableCard()
          else
            _GatekeeperMetricCard(
              title: 'Patrol scans in period',
              value: scanCount.toString(),
              icon: Icons.route_rounded,
            ),
          const SizedBox(height: 14),
          _RecentPatrolScansSection(
            future: _recentScans,
            onRetry: () {
              setState(() => _recentScans = widget.onLoadRecentScans());
            },
          ),
          const SizedBox(height: 10),
          _GatekeeperSearchField(
            hint: 'Search dates, checkpoints or guards',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              _patrolFilterChip('All', _PatrolFilter.all),
              _patrolFilterChip('Scanned', _PatrolFilter.scanned),
              _patrolFilterChip('No scan', _PatrolFilter.noScans),
              _patrolFilterChip(
                'Location mismatch',
                _PatrolFilter.locationMismatch,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SectionHeading(title: 'Patrol days (${dates.length})'),
          const SizedBox(height: 8),
          if (widget.unavailable)
            const _ServiceUnavailableCard()
          else if (dates.isEmpty)
            const _GatekeeperEmptyView(
              message: 'No patrol rows match these filters.',
            )
          else
            ...dates.map((date) {
              final reports = reportsByDate[date]!;
              final dayScanCount = reports.fold<int>(
                0,
                (total, report) => total + report.scanCount,
              );
              final mismatchCount = reports
                  .where((report) => report.locationMismatch == true)
                  .length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  color: AppColors.surface,
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.lightGrey),
                  ),
                  child: ExpansionTile(
                    title: Text(
                      date,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '$dayScanCount scans · ${reports.length} checkpoints'
                      '${mismatchCount == 0 ? '' : ' · $mismatchCount mismatches'}',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                      ),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    children: [
                      for (final report in reports)
                        _PatrolCheckpointRow(report: report),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => _showPatrolDayDetails(
                            context,
                            date,
                            widget.onLoadDayDetails,
                          ),
                          icon: const Icon(
                            Icons.open_in_new_rounded,
                            size: 16,
                          ),
                          label: const Text('View all scans'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _patrolFilterChip(String label, _PatrolFilter filter) => ChoiceChip(
        label: Text(label),
        selected: _filter == filter,
        onSelected: (_) => setState(() => _filter = filter),
      );
}

class _RecentPatrolScansSection extends StatelessWidget {
  const _RecentPatrolScansSection({
    required this.future,
    required this.onRetry,
  });

  final Future<List<SocietyGatekeeperPatrolScanDetail>> future;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<SocietyGatekeeperPatrolScanDetail>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const LinearProgressIndicator(minHeight: 2);
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            if (error is SocietyAdminApiException &&
                (error.statusCode == 404 || error.statusCode == 501)) {
              return const _ServiceUnavailableCard();
            }
            return Card(
              color: AppColors.white,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Could not load recent patrol scans: $error',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    TextButton(onPressed: onRetry, child: const Text('Retry')),
                  ],
                ),
              ),
            );
          }
          final scans = snapshot.data ?? const [];
          return Card(
            color: AppColors.white,
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Recent patrol scans · 12 hours',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${scans.length}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (scans.isEmpty)
                    const Text(
                      'No patrol scans in the last 12 hours.',
                      style: TextStyle(color: AppColors.grey, fontSize: 12),
                    )
                  else
                    for (final scan in scans.take(10))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 17,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    scan.checkpointName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${scan.guardName} · '
                                    '${_formatPatrolScanTime(scan.scannedAt)}',
                                    style: const TextStyle(
                                      color: AppColors.grey,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (scan.locationMismatch)
                              const Tooltip(
                                message: 'Location mismatch',
                                child: Icon(
                                  Icons.location_off_outlined,
                                  color: AppColors.error,
                                  size: 17,
                                ),
                              ),
                          ],
                        ),
                      ),
                  if (scans.length > 10)
                    Text(
                      'Showing 10 of ${scans.length} recent scans.',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
}

class _PatrolCheckpointRow extends StatelessWidget {
  const _PatrolCheckpointRow({required this.report});

  final SocietyGatekeeperPatrolReportRow report;

  @override
  Widget build(BuildContext context) {
    final hasScans = report.scanCount > 0;
    final status = !hasScans
        ? 'NO SCANS'
        : report.locationMismatch == true
            ? 'LOCATION MISMATCH'
            : 'CHECKED IN';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  report.checkpointName,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _GatekeeperStatusBadge(
                status: status,
                warning: !hasScans || report.locationMismatch == true,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  hasScans
                      ? '${report.guardName ?? 'Guard not identified'} · '
                          '${report.scannedAt ?? 'Scan time unavailable'}'
                      : 'No scans recorded',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 11,
                  ),
                ),
              ),
              if (report.scanCount > 1)
                Text(
                  '${report.scanCount} scans',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          const Divider(height: 14),
        ],
      ),
    );
  }
}

Future<void> _showPatrolDayDetails(
  BuildContext context,
  String date,
  Future<List<SocietyGatekeeperPatrolScanDetail>> Function(String date) load,
) {
  final details = load(date);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SizedBox(
      height: MediaQuery.sizeOf(context).height * .78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Patrol scans · $date',
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<SocietyGatekeeperPatrolScanDetail>>(
                future: details,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        _patrolDetailsError(snapshot.error!),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final scans = snapshot.data!;
                  if (scans.isEmpty) {
                    return const _GatekeeperEmptyView(
                      message: 'No scans recorded for this date.',
                    );
                  }
                  return ListView.separated(
                    itemCount: scans.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final scan = scans[index];
                      final latitude = scan.scanLatitude;
                      final longitude = scan.scanLongitude;
                      final coordinates = latitude == null || longitude == null
                          ? 'GPS location unavailable'
                          : '${latitude.toStringAsFixed(5)}, '
                              '${longitude.toStringAsFixed(5)}';
                      return Card(
                        color: AppColors.surface,
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.lightGrey),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      scan.checkpointName,
                                      style: const TextStyle(
                                        color: AppColors.black,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (scan.locationMismatch)
                                    const _GatekeeperStatusBadge(
                                      status: 'LOCATION MISMATCH',
                                      warning: true,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${scan.guardName} · ${scan.scannedAt}',
                                style: const TextStyle(
                                  color: AppColors.grey,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                coordinates,
                                style: const TextStyle(
                                  color: AppColors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String _patrolDetailsError(Object error) {
  if (error is SocietyAdminApiException) {
    if (error.statusCode == 404 || error.statusCode == 501) {
      return 'Service not available';
    }
    return error.message;
  }
  if (error is FormatException) return error.message;
  return 'Could not load patrol details.';
}

class _UsageTab extends StatelessWidget {
  const _UsageTab({
    required this.usage,
    required this.wrongVisitorEntries,
    required this.stayDurations,
    required this.unavailableServices,
    required this.unavailable,
    required this.onRefresh,
  });

  final SocietyGatekeeperUsage usage;
  final SocietyGatekeeperWrongVisitorEntries? wrongVisitorEntries;
  final List<SocietyGatekeeperStayDuration> stayDurations;
  final Set<String> unavailableServices;
  final bool unavailable;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: unavailable
            ? const [_ServiceUnavailableCard()]
            : [
                _GatekeeperMetricCard(
                  title: 'Visitors today',
                  value: usage.visitorsToday.toString(),
                  icon: Icons.people_alt_outlined,
                ),
                _GatekeeperMetricCard(
                  title: 'Visitors inside',
                  value: usage.visitorsStillInside.toString(),
                  icon: Icons.meeting_room_outlined,
                ),
                _GatekeeperMetricCard(
                  title: 'Parcels today',
                  value: usage.parcelsToday.toString(),
                  icon: Icons.inventory_2_outlined,
                ),
                _GatekeeperMetricCard(
                  title: 'Staff inside',
                  value: usage.staffStillInside.toString(),
                  icon: Icons.badge_outlined,
                ),
                _GatekeeperMetricCard(
                  title: 'Panic alerts (last week)',
                  value: usage.panicAlertsLastWeek.toString(),
                  icon: Icons.emergency_outlined,
                ),
                const SizedBox(height: 18),
                _DailyUsageSection(
                  title: 'Visitor entries',
                  rows: usage.dailyVisitorIn,
                ),
                const SizedBox(height: 12),
                _DailyUsageSection(
                  title: 'Staff entries',
                  rows: usage.dailyStaffIn,
                ),
                const SizedBox(height: 18),
                const _SectionHeading(title: 'Anomaly reports'),
                const SizedBox(height: 8),
                if (unavailableServices.contains('usage.wrong-visitor-entries'))
                  const _ServiceUnavailableCard()
                else if (wrongVisitorEntries == null)
                  const _ServiceUnavailableCard()
                else ...[
                  _GatekeeperMetricCard(
                    title: 'Wrong unit entries',
                    value: wrongVisitorEntries!.wrongUnitCount.toString(),
                    icon: Icons.wrong_location_outlined,
                  ),
                  _GatekeeperMetricCard(
                    title: 'No entry at gate',
                    value: wrongVisitorEntries!.noEntryAtGateCount.toString(),
                    icon: Icons.gpp_bad_outlined,
                  ),
                  _GatekeeperMetricCard(
                    title: 'Total flagged entries',
                    value: wrongVisitorEntries!.total.toString(),
                    icon: Icons.flag_outlined,
                  ),
                ],
                const SizedBox(height: 12),
                const _SectionHeading(title: 'Visitor stay duration'),
                const SizedBox(height: 8),
                if (unavailableServices.contains('usage.stay-duration'))
                  const _ServiceUnavailableCard()
                else if (stayDurations.isEmpty)
                  const _GatekeeperEmptyView(
                    message: 'No visitor stay data available.',
                  )
                else
                  ...stayDurations.map(
                    (duration) =>
                        _GatekeeperStayDurationCard(duration: duration),
                  ),
              ],
      ),
    );
  }
}

class _DailyUsageSection extends StatelessWidget {
  const _DailyUsageSection({
    required this.title,
    required this.rows,
  });

  final String title;
  final List<SocietyGatekeeperDailyCount> rows;

  @override
  Widget build(BuildContext context) {
    final recentRows = rows.reversed.take(7).toList(growable: false).reversed;
    final maxCount = rows.fold<int>(1, (max, row) {
      final rowMax =
          row.count > row.averageCount ? row.count : row.averageCount;
      return rowMax > max ? rowMax : max;
    });
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Recent ${recentRows.length} days · actual vs average',
              style: const TextStyle(color: AppColors.grey, fontSize: 11),
            ),
            if (rows.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'No daily usage data available.',
                  style: TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              )
            else ...[
              const SizedBox(height: 12),
              for (final row in recentRows) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        row.date,
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Text(
                      '${row.count} actual · ${row.averageCount} avg',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: row.averageCount / maxCount,
                  minHeight: 4,
                  backgroundColor: AppColors.lightGrey,
                  color: AppColors.grey,
                ),
                const SizedBox(height: 3),
                LinearProgressIndicator(
                  value: row.count / maxCount,
                  minHeight: 5,
                  backgroundColor: AppColors.lightGrey,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 10),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _GatekeeperStayDurationCard extends StatelessWidget {
  const _GatekeeperStayDurationCard({required this.duration});

  final SocietyGatekeeperStayDuration duration;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.surface,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.lightGrey),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                duration.entryReasonName,
                style: const TextStyle(
                  color: AppColors.black,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Configured ${duration.configuredMinutes} min · '
                'Actual avg ${duration.averageActualMinutes?.toStringAsFixed(1) ?? '—'} min · '
                '${duration.sampleSize} visits',
                style: const TextStyle(color: AppColors.grey, fontSize: 11),
              ),
            ],
          ),
        ),
      );
}

class _GatekeeperMetricCard extends StatelessWidget {
  const _GatekeeperMetricCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
        trailing: Text(
          value,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.title,
    required this.subtitle,
    required this.details,
    required this.status,
  });

  final String title;
  final String subtitle;
  final List<String> details;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _GatekeeperStatusBadge(status: status),
              ],
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.grey, fontSize: 11),
              ),
            ],
            for (final detail in details)
              if (detail.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: const TextStyle(color: AppColors.grey, fontSize: 11),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _GatekeeperStatusBadge extends StatelessWidget {
  const _GatekeeperStatusBadge({
    required this.status,
    this.warning = false,
  });

  final String status;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: warning ? AppColors.amberTint : AppColors.greenTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: TextStyle(
          color: warning ? AppColors.iconAmber : AppColors.success,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.black,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _GatekeeperEmptyView extends StatelessWidget {
  const _GatekeeperEmptyView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.grey),
        ),
      ),
    );
  }
}

class _GatekeeperErrorView extends StatelessWidget {
  const _GatekeeperErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.grey,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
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
}

class _ServiceUnavailableCard extends StatelessWidget {
  const _ServiceUnavailableCard();

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.lightGrey),
        ),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.cloud_off_rounded, color: AppColors.grey, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Service not available',
                  style: TextStyle(
                    color: AppColors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

String _formatPatrolScanTime(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return value;
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${twoDigits(date.day)}/${twoDigits(date.month)} '
      '${twoDigits(date.hour)}:${twoDigits(date.minute)}';
}

String _dateText(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

bool _isWithinDateRange(String? value, String? from, String? to) {
  if (from == null || to == null) return true;
  if (value == null || value.length < 10) return false;
  final date = value.substring(0, 10);
  if (DateTime.tryParse(date) == null) return false;
  return date.compareTo(from) >= 0 && date.compareTo(to) <= 0;
}

class _GatekeeperSearchField extends StatelessWidget {
  const _GatekeeperSearchField({
    required this.hint,
    required this.onChanged,
  });

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.lightGrey),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.lightGrey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary),
          ),
        ),
      );
}

String _errorMessage(Object error) {
  if (error is SocietyAdminApiException) return error.message;
  return 'Could not load Gatekeeper information. Please try again.';
}
