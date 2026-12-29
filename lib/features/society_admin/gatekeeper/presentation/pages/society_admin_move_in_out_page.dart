import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_gatekeeper_repository.dart';

class SocietyAdminMoveInOutPage extends StatefulWidget {
  const SocietyAdminMoveInOutPage({
    super.key,
    this.repository,
    this.embedded = false,
    this.accentColor,
    this.accentTint,
    this.canvasColor,
  });

  final SocietyAdminGatekeeperRepository? repository;
  final bool embedded;
  final Color? accentColor;
  final Color? accentTint;
  final Color? canvasColor;

  @override
  State<SocietyAdminMoveInOutPage> createState() =>
      _SocietyAdminMoveInOutPageState();
}

class _SocietyAdminMoveInOutPageState extends State<SocietyAdminMoveInOutPage> {
  late final SocietyAdminGatekeeperRepository _repository;
  late Future<SocietyGatekeeperMoveInOutDashboard> _data;
  final Set<String> _busyActions = {};
  bool _showMoveInHistory = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminGatekeeperRepository();
    _data = _repository.loadMoveInOutDashboard();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadMoveInOutDashboard();
    setState(() => _data = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _perform(
    String actionKey,
    Future<void> Function() action,
  ) async {
    if (_busyActions.contains(actionKey)) return;
    setState(() => _busyActions.add(actionKey));
    try {
      await action();
      if (!mounted) return;
      _showMessage('Request updated.');
      await _reload();
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busyActions.remove(actionKey));
    }
  }

  Future<void> _scheduleMoveIn(SocietyGatekeeperMoveIn request) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !mounted) return;
    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).toUtc().toIso8601String();
    await _perform(
      'schedule-${request.id}',
      () => _repository.scheduleMoveIn(
        id: request.id,
        scheduledMoveInAt: scheduledAt,
      ),
    );
  }

  Future<void> _deletePendingMoveOut(String unitId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete pending move-out?'),
        content: const Text('This will remove the pending move-out request.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _perform(
        'delete-$unitId',
        () => _repository.deletePendingMoveOut(unitId),
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.accentColor ?? AppColors.primary;
    final canvasColor = widget.canvasColor ?? AppColors.background;
    final accentTint = widget.accentTint ?? accentColor.withValues(alpha: 0.12);
    final page = DefaultTabController(
      length: 4,
      child: Builder(
        builder: (context) {
          final tabController = DefaultTabController.of(context);
          final workflowTabs = _workflowTabs();
          return Scaffold(
            backgroundColor:
                widget.embedded ? canvasColor : AppColors.background,
            appBar: widget.embedded
                ? null
                : AppBar(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    title: const Text('Move In/Out'),
                    bottom: workflowTabs,
                  ),
            body: widget.embedded
                ? Column(
                    children: [
                      _workflowNavigation(
                        tabController,
                        accentColor: accentColor,
                        accentTint: accentTint,
                        canvasColor: canvasColor,
                      ),
                      Expanded(child: _buildDashboard()),
                    ],
                  )
                : _buildDashboard(),
          );
        },
      ),
    );
    if (!widget.embedded) return page;

    final colorScheme = Theme.of(context).colorScheme.copyWith(
          primary: accentColor,
          onPrimary: Colors.white,
          secondary: accentColor,
          onSecondary: Colors.white,
          secondaryContainer: accentTint,
          onSecondaryContainer: accentColor,
        );
    return Theme(
      data: Theme.of(context).copyWith(colorScheme: colorScheme),
      child: page,
    );
  }

  TabBar _workflowTabs() => const TabBar(
        isScrollable: true,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        indicatorColor: AppColors.accentLight,
        tabs: [
          Tab(text: 'Move In'),
          Tab(text: 'Initiate Move Out'),
          Tab(text: 'Pending Move Out'),
          Tab(text: 'Moved Out'),
        ],
      );

  Widget _workflowNavigation(
    TabController controller, {
    required Color accentColor,
    required Color accentTint,
    required Color canvasColor,
  }) {
    const labels = ['Move In', 'New Move-Out', 'Pending Out', 'Moved Out'];
    const semanticLabels = [
      'Move In',
      'Initiate Move Out',
      'Pending Move Out',
      'Moved Out',
    ];

    return Material(
      color: canvasColor,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              for (var index = 0; index < labels.length; index++)
                Padding(
                  padding: EdgeInsets.only(
                    right: index == labels.length - 1 ? 0 : 6,
                  ),
                  child: Semantics(
                    label: semanticLabels[index],
                    button: true,
                    selected: controller.index == index,
                    child: ExcludeSemantics(
                      child: ChoiceChip(
                        label: Text(labels[index]),
                        selected: controller.index == index,
                        showCheckmark: false,
                        selectedColor: accentTint,
                        backgroundColor: AppColors.surface,
                        side: BorderSide(
                          color: controller.index == index
                              ? accentColor
                              : AppColors.lightGrey,
                        ),
                        labelStyle: TextStyle(
                          color: controller.index == index
                              ? accentColor
                              : AppColors.grey,
                          fontSize: 12,
                          fontWeight: controller.index == index
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        onSelected: (_) => controller.animateTo(index),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard() =>
      FutureBuilder<SocietyGatekeeperMoveInOutDashboard>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _MoveInOutError(
              message: _errorMessage(snapshot.error!),
              onRetry: _reload,
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          final data = snapshot.data!;
          return TabBarView(
            children: [
              _MoveInList(
                moveIns: _showMoveInHistory
                    ? data.moveInHistory
                    : data.activeMoveIns,
                showHistory: _showMoveInHistory,
                onToggleHistory: () => setState(
                  () => _showMoveInHistory = !_showMoveInHistory,
                ),
                onRefresh: _reload,
                onSchedule: _scheduleMoveIn,
                onViewDetails: _showMoveInDetails,
                isBusy: (id) => _busyActions.contains('schedule-$id'),
              ),
              _MoveOutList(
                moveOuts: data.moveOuts,
                summary: data.moveOutSummary,
                onRefresh: _reload,
                onAllow: (id) => _perform(
                  'allow-$id',
                  () => _repository.allowMoveOut(id),
                ),
                onSetDues: (id, value) => _perform(
                  'dues-$id',
                  () => _repository.setMoveOutHasDues(
                    unitId: id,
                    hasDues: value,
                  ),
                ),
                onPaymentIntimation: (id) => _perform(
                  'payment-$id',
                  () => _repository.recordMoveOutPaymentIntimation(id),
                ),
                isBusy: (key) => _busyActions.contains(key),
              ),
              _PendingMoveOutList(
                requests: data.pendingMoveOuts,
                onRefresh: _reload,
                onDelete: _deletePendingMoveOut,
                isBusy: (id) => _busyActions.contains('delete-$id'),
              ),
              _MovedOutList(
                requests: data.movedOuts,
                onRefresh: _reload,
              ),
            ],
          );
        },
      );

  void _showMoveInDetails(SocietyGatekeeperMoveIn request) {
    final details = _repository.loadMoveInDetail(request.id);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(request.name),
        content: FutureBuilder<SocietyGatekeeperMoveInDetail>(
          future: details,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(_errorMessage(snapshot.error!));
            }
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final moveInDetail = snapshot.data!;
            final detailRequest = moveInDetail.request;
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailLine(
                    label: 'Unit',
                    value:
                        '${detailRequest.blockName} · ${detailRequest.unitNumber}',
                  ),
                  _DetailLine(
                      label: 'Mobile', value: detailRequest.phone ?? '—'),
                  _DetailLine(
                      label: 'Email', value: detailRequest.email ?? '—'),
                  _DetailLine(
                    label: 'Owner/Tenant',
                    value: detailRequest.ownerOrTenant ?? '—',
                  ),
                  _DetailLine(
                    label: 'Request type',
                    value: detailRequest.requestType ?? '—',
                  ),
                  _DetailLine(
                    label: 'Requested date',
                    value: _formatDate(detailRequest.moveInDate),
                  ),
                  if (detailRequest.moveTime?.isNotEmpty == true)
                    _DetailLine(
                      label: 'Requested time',
                      value: detailRequest.moveTime!,
                    ),
                  _DetailLine(
                    label: 'Documents checked',
                    value: moveInDetail.documentsChecked ? 'Yes' : 'No',
                  ),
                  for (final item in moveInDetail.checklistItems)
                    _DetailLine(label: 'Checklist', value: item),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _MoveInList extends StatelessWidget {
  const _MoveInList({
    required this.moveIns,
    required this.showHistory,
    required this.onToggleHistory,
    required this.onRefresh,
    required this.onSchedule,
    required this.onViewDetails,
    required this.isBusy,
  });

  final List<SocietyGatekeeperMoveIn> moveIns;
  final bool showHistory;
  final VoidCallback onToggleHistory;
  final Future<void> Function() onRefresh;
  final Future<void> Function(SocietyGatekeeperMoveIn) onSchedule;
  final void Function(SocietyGatekeeperMoveIn) onViewDetails;
  final bool Function(String) isBusy;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: showHistory
                        ? 'Move-in history'
                        : 'Active move-in requests',
                    count: moveIns.length,
                    icon: Icons.login_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onToggleHistory,
                  child: Text(showHistory ? 'Back to Active' : 'History'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (moveIns.isEmpty)
              _EmptyCard(
                message: showHistory
                    ? 'No move-in/out requests yet.'
                    : 'No active move-in requests.',
              )
            else
              for (final request in moveIns)
                _RecordCard(
                  title: request.name,
                  subtitle:
                      '${request.blockName} · ${request.unitNumber} · ${_formatDate(request.moveInDate)}',
                  status: request.approved ? 'APPROVED' : 'PENDING',
                  details: [
                    if (request.trackerStatus?.isNotEmpty == true)
                      'Tracker: ${request.trackerStatus}',
                    if (request.scheduledMoveInAt?.isNotEmpty == true)
                      'Scheduled: ${_formatDateTime(request.scheduledMoveInAt!)}',
                    if (request.finalVerifiedAt?.isNotEmpty == true)
                      'Verified: ${_formatDateTime(request.finalVerifiedAt!)}',
                  ],
                  action: Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: () => onViewDetails(request),
                        icon: const Icon(Icons.info_outline_rounded),
                        label: const Text('Details'),
                      ),
                      if (request.scheduledMoveInAt == null)
                        FilledButton.tonalIcon(
                          onPressed: isBusy(request.id)
                              ? null
                              : () => onSchedule(request),
                          icon: isBusy(request.id)
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.calendar_month_outlined),
                          label: const Text('Schedule'),
                        ),
                    ],
                  ),
                ),
          ],
        ),
      );
}

class _MoveOutList extends StatelessWidget {
  const _MoveOutList({
    required this.moveOuts,
    required this.summary,
    required this.onRefresh,
    required this.onAllow,
    required this.onSetDues,
    required this.onPaymentIntimation,
    required this.isBusy,
  });

  final List<SocietyGatekeeperMoveOut> moveOuts;
  final SocietyGatekeeperMoveOutSummary summary;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String) onAllow;
  final Future<void> Function(String, bool) onSetDues;
  final Future<void> Function(String) onPaymentIntimation;
  final bool Function(String) isBusy;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Units eligible for move-out',
              count: moveOuts.length,
              icon: Icons.logout_rounded,
            ),
            const SizedBox(height: 10),
            if (moveOuts.isEmpty)
              const _EmptyCard(message: 'No units found.')
            else
              for (final request in moveOuts)
                _RecordCard(
                  title: request.unitLabel,
                  subtitle: request.primaryContactName ??
                      request.billToPartyName ??
                      'No primary contact listed',
                  status: request.movedOutAt != null
                      ? 'MOVED OUT'
                      : request.allowed
                          ? 'ALLOWED'
                          : 'PENDING',
                  details: [
                    if (request.nocStatus?.isNotEmpty == true)
                      'NOC: ${request.nocStatus}',
                    if (request.allowedAt?.isNotEmpty == true)
                      'Allowed: ${_formatDateTime(request.allowedAt!)}',
                    'Due amount: Unavailable',
                  ],
                  action: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Has dues'),
                        value: request.hasDues,
                        onChanged:
                            request.allowed && !isBusy('dues-${request.unitId}')
                                ? (value) => onSetDues(request.unitId, value)
                                : null,
                      ),
                      Row(
                        children: [
                          if (!request.allowed && request.movedOutAt == null)
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: isBusy('allow-${request.unitId}')
                                    ? null
                                    : () => onAllow(request.unitId),
                                child: const Text('Allow Move-out'),
                              ),
                            )
                          else
                            const Expanded(
                              child: Text(
                                'Move-out allowed',
                                style: TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: request.hasDues &&
                                    !isBusy('payment-${request.unitId}')
                                ? () => onPaymentIntimation(request.unitId)
                                : null,
                            child: const Text('I have paid'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 12),
            _MoveOutSummaryCard(summary: summary),
            const SizedBox(height: 10),
            const Text(
              'Due amounts require the account ledger and are unavailable. Has Dues is the gate enforced by the backend.',
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ],
        ),
      );
}

class _PendingMoveOutList extends StatelessWidget {
  const _PendingMoveOutList({
    required this.requests,
    required this.onRefresh,
    required this.onDelete,
    required this.isBusy,
  });

  final List<SocietyGatekeeperPendingMoveOut> requests;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String) onDelete;
  final bool Function(String) isBusy;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Pending move-outs',
              count: requests.length,
              icon: Icons.pending_actions_rounded,
            ),
            const SizedBox(height: 10),
            if (requests.isEmpty)
              const _EmptyCard(message: 'No units pending move out.')
            else
              for (final request in requests)
                _RecordCard(
                  title: request.unitLabel,
                  subtitle:
                      'Initiated: ${_formatDate(request.initiatedDate ?? '')}',
                  status: 'PENDING',
                  details: [
                    'Request #${request.slNo}',
                    if (request.users.isNotEmpty)
                      'Users: ${request.users.map((user) => '${user.name} · ${user.status}').join(', ')}',
                  ],
                  action: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: isBusy(request.unitId)
                          ? null
                          : () => onDelete(request.unitId),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Delete'),
                    ),
                  ),
                ),
          ],
        ),
      );
}

class _MovedOutList extends StatelessWidget {
  const _MovedOutList({
    required this.requests,
    required this.onRefresh,
  });

  final List<SocietyGatekeeperMovedOut> requests;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Moved-out history',
              count: requests.length,
              icon: Icons.check_circle_outline_rounded,
            ),
            const SizedBox(height: 10),
            if (requests.isEmpty)
              const _EmptyCard(message: 'No units marked as moved out yet.')
            else
              for (final request in requests)
                _RecordCard(
                  title: request.unitLabel,
                  subtitle:
                      'Moved out: ${_formatDateTime(request.movedOutDate)}',
                  status: 'MOVED OUT',
                  details: [
                    'Request #${request.slNo}',
                    if (request.users.isNotEmpty)
                      'Users: ${request.users.map((user) => '${user.name} · ${user.status}').join(', ')}',
                  ],
                ),
          ],
        ),
      );
}

class _MoveOutSummaryCard extends StatelessWidget {
  const _MoveOutSummaryCard({required this.summary});

  final SocietyGatekeeperMoveOutSummary summary;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            spacing: 20,
            runSpacing: 12,
            children: [
              _SummaryValue(
                  'Total amount due', _amount(summary.totalAmountDue)),
              _SummaryValue(
                'Excess payments & incentives',
                _amount(summary.totalExcessPaymentsAndIncentives),
              ),
              _SummaryValue('Net', _amount(summary.net)),
              _SummaryValue(
                'Total defaulters',
                summary.totalDefaulters?.toString() ?? 'Unavailable',
              ),
              _SummaryValue(
                '"I have paid" intimations',
                summary.paidIntimationsCount.toString(),
              ),
            ],
          ),
        ),
      );
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 142,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: AppColors.grey, fontSize: 11),
            ),
            const SizedBox(height: 3),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.count,
    required this.icon,
  });

  final String title;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: ListTile(
          leading: Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(title),
          trailing: Text(
            '$count',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.details,
    this.action,
  });

  final String title;
  final String subtitle;
  final String status;
  final List<String> details;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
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
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    status,
                    style: TextStyle(
                      color: status == 'PENDING'
                          ? AppColors.error
                          : AppColors.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ],
              if (details.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      detail,
                      style:
                          const TextStyle(color: AppColors.grey, fontSize: 12),
                    ),
                  ),
              ],
              if (action != null) ...[
                const SizedBox(height: 8),
                action!,
              ],
            ],
          ),
        ),
      );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text('$label: $value'),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey),
            ),
          ),
        ),
      );
}

class _MoveInOutError extends StatelessWidget {
  const _MoveInOutError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, color: AppColors.error),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}

String _errorMessage(Object error) => error is SocietyAdminApiException
    ? error.message
    : 'Could not load Move In/Out records.';

String _formatDate(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value.isEmpty ? '—' : value;
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _formatDateTime(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  return '${_formatDate(value)} ${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

String _amount(double? value) =>
    value == null ? 'Unavailable' : value.toStringAsFixed(2);
