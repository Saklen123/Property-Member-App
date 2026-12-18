import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_gatekeeper_repository.dart';

class SocietyAdminGatekeeperPage extends StatefulWidget {
  const SocietyAdminGatekeeperPage({
    super.key,
    this.visitorEntryOnly = false,
  });

  final bool visitorEntryOnly;

  @override
  State<SocietyAdminGatekeeperPage> createState() =>
      _SocietyAdminGatekeeperPageState();
}

class _SocietyAdminGatekeeperPageState
    extends State<SocietyAdminGatekeeperPage> {
  final _repository = SocietyAdminGatekeeperRepository();
  late DateTime _from;
  late DateTime _to;
  late Future<SocietyGatekeeperOverview> _overview;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _from = DateTime(today.year, today.month, 1);
    _to = DateTime(today.year, today.month, today.day);
    _overview = _loadOverview();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  String get _fromText => _dateText(_from);
  String get _toText => _dateText(_to);

  Future<SocietyGatekeeperOverview> _loadOverview() =>
      _repository.loadOverview(
        from: _fromText,
        to: _toText,
        visitorsOnly: widget.visitorEntryOnly,
      );

  void _reload() {
    setState(() => _overview = _loadOverview());
  }

  Future<void> _refresh() async {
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

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: widget.visitorEntryOnly ? 1 : 5,
      child: Scaffold(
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
            tabs: widget.visitorEntryOnly
                ? const [Tab(text: 'Visitors')]
                : const [
                    Tab(text: 'Visitors'),
                    Tab(text: 'Move In/Out'),
                    Tab(text: 'Incidents'),
                    Tab(text: 'Patrol'),
                    Tab(text: 'Usage'),
                  ],
          ),
        ),
        body: Column(
          children: [
            if (!widget.visitorEntryOnly)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: _GatekeeperDateFilter(
                  from: _fromText,
                  to: _toText,
                  onChooseFrom: () => _chooseDate(chooseStart: true),
                  onChooseTo: () => _chooseDate(chooseStart: false),
                ),
              ),
            Expanded(
              child: FutureBuilder<SocietyGatekeeperOverview>(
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

                  final data = snapshot.data!;
                  return TabBarView(
                    children: widget.visitorEntryOnly
                        ? [
                            _VisitorsTab(
                              checkedIn: data.checkedInVisitors,
                              checkedOut: data.checkedOutVisitors,
                              onRefresh: _refresh,
                            ),
                          ]
                        : [
                            _VisitorsTab(
                              checkedIn: data.checkedInVisitors,
                              checkedOut: data.checkedOutVisitors,
                              onRefresh: _refresh,
                            ),
                            _MoveInOutTab(
                              moveIns: data.moveIns,
                              moveOuts: data.moveOuts,
                              onRefresh: _refresh,
                            ),
                            _IncidentsTab(
                              incidents: data.incidents,
                              onRefresh: _refresh,
                            ),
                            _PatrolTab(
                              patrolDays: data.patrolDays,
                              onRefresh: _refresh,
                            ),
                            _UsageTab(
                              usage: data.usage,
                              onRefresh: _refresh,
                            ),
                          ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GatekeeperDateFilter extends StatelessWidget {
  const _GatekeeperDateFilter({
    required this.from,
    required this.to,
    required this.onChooseFrom,
    required this.onChooseTo,
  });

  final String from;
  final String to;
  final VoidCallback onChooseFrom;
  final VoidCallback onChooseTo;

  @override
  Widget build(BuildContext context) {
    return Card(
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
    );
  }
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

class _VisitorsTab extends StatelessWidget {
  const _VisitorsTab({
    required this.checkedIn,
    required this.checkedOut,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperVisitor> checkedIn;
  final List<SocietyGatekeeperVisitor> checkedOut;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _GatekeeperMetricCard(
            title: 'Visitors currently inside',
            value: checkedIn.length.toString(),
            icon: Icons.login_rounded,
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Checked in'),
          const SizedBox(height: 8),
          if (checkedIn.isEmpty)
            const _GatekeeperEmptyView(
              message: 'No visitors are currently checked in.',
            )
          else
            ...checkedIn.map(
              (visitor) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _VisitorCard(visitor: visitor),
              ),
            ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Recently checked out'),
          const SizedBox(height: 8),
          if (checkedOut.isEmpty)
            const _GatekeeperEmptyView(
              message: 'No checked-out visitors found.',
            )
          else
            ...checkedOut.map(
              (visitor) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _VisitorCard(visitor: visitor),
              ),
            ),
        ],
      ),
    );
  }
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
  const _MoveInOutTab({
    required this.moveIns,
    required this.moveOuts,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperMoveIn> moveIns;
  final List<SocietyGatekeeperMoveOut> moveOuts;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionHeading(title: 'Move-in requests'),
          const SizedBox(height: 8),
          if (moveIns.isEmpty)
            const _GatekeeperEmptyView(message: 'No move-in requests found.')
          else
            ...moveIns.map(
              (request) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _MoveInCard(request: request),
              ),
            ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Move-out requests'),
          const SizedBox(height: 8),
          if (moveOuts.isEmpty)
            const _GatekeeperEmptyView(message: 'No move-out records found.')
          else
            ...moveOuts.map(
              (request) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _MoveOutCard(request: request),
              ),
            ),
        ],
      ),
    );
  }
}

class _MoveInCard extends StatelessWidget {
  const _MoveInCard({required this.request});

  final SocietyGatekeeperMoveIn request;

  @override
  Widget build(BuildContext context) {
    final unitLabel = [
      request.blockName,
      request.unitNumber,
    ].where((part) => part.isNotEmpty).join(' · ');
    return _RecordCard(
      title: request.name,
      subtitle: '$unitLabel · Move-in ${request.moveInDate}',
      details: [
        if (request.trackerStatus?.isNotEmpty == true)
          'Tracker: ${request.trackerStatus}',
        if (request.scheduledMoveInAt?.isNotEmpty == true)
          'Scheduled: ${request.scheduledMoveInAt}',
        if (request.finalVerifiedAt?.isNotEmpty == true)
          'Verified: ${request.finalVerifiedAt}',
      ],
      status: request.approved ? 'APPROVED' : 'PENDING',
      warning: !request.approved,
    );
  }
}

class _MoveOutCard extends StatelessWidget {
  const _MoveOutCard({required this.request});

  final SocietyGatekeeperMoveOut request;

  @override
  Widget build(BuildContext context) {
    return _RecordCard(
      title: request.unitLabel,
      subtitle: [
        request.primaryContactName,
        request.billToPartyName,
        if (request.movedOutAt != null) 'Moved out ${request.movedOutAt}',
      ].whereType<String>().where((text) => text.isNotEmpty).join(' · '),
      details: [
        if (request.hasDues) 'Dues noted',
        if (request.nocStatus?.isNotEmpty == true) 'NOC: ${request.nocStatus}',
        if (request.allowedAt?.isNotEmpty == true)
          'Allowed: ${request.allowedAt}',
      ],
      status: request.movedOutAt != null
          ? 'MOVED OUT'
          : request.allowed
              ? 'ALLOWED'
              : 'PENDING',
      warning: !request.allowed && request.movedOutAt == null,
    );
  }
}

class _IncidentsTab extends StatelessWidget {
  const _IncidentsTab({
    required this.incidents,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperIncident> incidents;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _GatekeeperMetricCard(
            title: 'Incident reports',
            value: incidents.length.toString(),
            icon: Icons.report_gmailerrorred_rounded,
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Incidents'),
          const SizedBox(height: 8),
          if (incidents.isEmpty)
            const _GatekeeperEmptyView(message: 'No incidents found.')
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

class _PatrolTab extends StatelessWidget {
  const _PatrolTab({
    required this.patrolDays,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperPatrolDay> patrolDays;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final scanCount =
        patrolDays.fold<int>(0, (total, day) => total + day.scans.length);
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _GatekeeperMetricCard(
            title: 'Patrol scans in period',
            value: scanCount.toString(),
            icon: Icons.route_rounded,
          ),
          const SizedBox(height: 18),
          const _SectionHeading(title: 'Checkpoint reports'),
          const SizedBox(height: 8),
          if (patrolDays.isEmpty)
            const _GatekeeperEmptyView(
              message: 'No patrol report rows found for this period.',
            )
          else
            ...patrolDays.map(
              (day) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _PatrolDayCard(day: day),
              ),
            ),
        ],
      ),
    );
  }
}

class _PatrolDayCard extends StatelessWidget {
  const _PatrolDayCard({required this.day});

  final SocietyGatekeeperPatrolDay day;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ExpansionTile(
        title: Text(
          day.checkpointName,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${day.date} · ${day.scans.length} scans',
          style: const TextStyle(color: AppColors.grey, fontSize: 11),
        ),
        trailing: _GatekeeperStatusBadge(
          status: day.status.replaceAll('_', ' '),
          warning: day.status != 'CHECKED_IN',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        children: day.scans.isEmpty
            ? [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'No scans recorded.',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ),
              ]
            : day.scans
                .map(
                  (scan) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      scan.guardName,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 12,
                      ),
                    ),
                    subtitle: Text(
                      scan.scannedAt,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                      ),
                    ),
                    trailing: scan.locationMismatch
                        ? const _GatekeeperStatusBadge(
                            status: 'LOCATION MISMATCH',
                            warning: true,
                          )
                        : null,
                  ),
                )
                .toList(growable: false),
      ),
    );
  }
}

class _UsageTab extends StatelessWidget {
  const _UsageTab({
    required this.usage,
    required this.onRefresh,
  });

  final SocietyGatekeeperUsage usage;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ExpansionTile(
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${rows.length} days',
          style: const TextStyle(color: AppColors.grey, fontSize: 11),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        children: rows.isEmpty
            ? [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'No daily usage data available.',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ),
              ]
            : rows.reversed
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.date,
                            style: const TextStyle(
                              color: AppColors.black,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          '${row.count} · avg ${row.averageCount}',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(growable: false),
      ),
    );
  }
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
    this.warning = false,
  });

  final String title;
  final String subtitle;
  final List<String> details;
  final String status;
  final bool warning;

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
                _GatekeeperStatusBadge(status: status, warning: warning),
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

String _dateText(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _errorMessage(Object error) {
  if (error is SocietyAdminApiException) return error.message;
  return 'Could not load Gatekeeper information. Please try again.';
}
