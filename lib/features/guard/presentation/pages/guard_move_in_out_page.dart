import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/guard_repository.dart';

class GuardMoveInOutPage extends StatefulWidget {
  const GuardMoveInOutPage({required this.repository, super.key});

  final GuardRepository repository;

  @override
  State<GuardMoveInOutPage> createState() => _GuardMoveInOutPageState();
}

class _GuardMoveInOutPageState extends State<GuardMoveInOutPage> {
  List<GuardMoveInOutRequest> _requests = const [];
  bool _loading = true;
  String? _error;
  String? _actingOnId;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final requests = await widget.repository.loadMoveInOutRequests();
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _loading = false;
      });
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Invalid Move In/Out response: ${error.message}';
        _loading = false;
      });
    }
  }

  Future<void> _performAction(
    GuardMoveInOutRequest request, {
    required bool complete,
  }) async {
    if (_actingOnId != null) return;
    if (complete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Complete move'),
          content: Text(
            'Confirm that ${request.requestType == 'IN' ? 'move-in' : 'move-out'} '
            'for ${request.blockName} · ${request.unitNumber} is complete.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Complete'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _actingOnId = request.id);
    try {
      if (complete) {
        await widget.repository.completeMoveInOutGateAction(request.id);
      } else {
        await widget.repository.startMoveInOutGateAction(request.id);
      }
      await _load();
    } on GuardException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _actingOnId = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Move In/Out'),
          actions: [
            IconButton(
              tooltip: 'Refresh move requests',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppColors.accentLight,
            tabs: [
              Tab(text: 'Move In'),
              Tab(text: 'Move Out'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildRequestList('IN'),
            _buildRequestList('OUT'),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestList(String requestType) {
    final requests = _requests
        .where((request) => request.requestType == requestType)
        .toList(growable: false);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null && _requests.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ),
          if (_loading && _requests.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && _requests.isEmpty)
            _MoveRequestsMessage(
              message: _error!,
              actionLabel: 'Retry',
              onAction: _load,
              isError: true,
            )
          else if (requests.isEmpty)
            _MoveRequestsMessage(
              message:
                  'No approved move-${requestType == 'IN' ? 'in' : 'out'} requests are waiting at this gate.',
            )
          else ...[
            _MoveRequestsSummary(
              requestType: requestType,
              count: requests.length,
            ),
            const SizedBox(height: 12),
            for (final request in requests)
              _MoveRequestCard(
                request: request,
                busy: _actingOnId == request.id,
                actionDisabled: _actingOnId != null,
                onStart: () => _performAction(request, complete: false),
                onComplete: () => _performAction(request, complete: true),
              ),
          ],
        ],
      ),
    );
  }
}

class _MoveRequestsSummary extends StatelessWidget {
  const _MoveRequestsSummary({
    required this.requestType,
    required this.count,
  });

  final String requestType;
  final int count;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: ListTile(
          leading: Icon(
            requestType == 'IN' ? Icons.login_rounded : Icons.logout_rounded,
            color: AppColors.primary,
          ),
          title: Text(
              requestType == 'IN' ? 'Approved move-ins' : 'Approved move-outs'),
          trailing: Text(
            '$count',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _MoveRequestCard extends StatelessWidget {
  const _MoveRequestCard({
    required this.request,
    required this.busy,
    required this.actionDisabled,
    required this.onStart,
    required this.onComplete,
  });

  final GuardMoveInOutRequest request;
  final bool busy;
  final bool actionDisabled;
  final VoidCallback onStart;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final inProgress = request.gateActionStatus == 'IN_PROGRESS';
    final completed = request.gateActionStatus == 'COMPLETED';
    return Card(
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
                    request.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                _MoveStatusBadge(status: request.gateActionStatus),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${request.blockName} · ${request.unitNumber} · ${request.ownerOrTenant.replaceAll('_', ' ')}',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              [
                'Requested ${_formatDateTime(request.moveInDate, request.moveTime)}',
                if (request.scheduledMoveInAt?.isNotEmpty == true)
                  'Scheduled ${_formatDateTime(request.scheduledMoveInAt!)}',
              ].join(' · '),
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            if (request.trackerStatus?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(
                'Tracker: ${request.trackerStatus}',
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ],
            if (!completed) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: actionDisabled
                      ? null
                      : inProgress
                          ? onComplete
                          : onStart,
                  icon: busy
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          inProgress
                              ? Icons.check_circle_outline_rounded
                              : Icons.play_arrow_rounded,
                        ),
                  label: Text(
                    busy
                        ? 'Saving…'
                        : inProgress
                            ? 'Complete Move ${request.requestType == 'IN' ? 'In' : 'Out'}'
                            : 'Start Move ${request.requestType == 'IN' ? 'In' : 'Out'}',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MoveStatusBadge extends StatelessWidget {
  const _MoveStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'IN_PROGRESS' => AppColors.primary,
      'COMPLETED' => AppColors.success,
      _ => AppColors.grey,
    };
    return Text(
      status.replaceAll('_', ' '),
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    );
  }
}

class _MoveRequestsMessage extends StatelessWidget {
  const _MoveRequestsMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Icon(
                isError ? Icons.cloud_off_rounded : Icons.move_down_rounded,
                color: isError ? AppColors.error : AppColors.grey,
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 10),
                TextButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      );
}

String _formatDateTime(String date, [String? time]) {
  final parsed = DateTime.tryParse(date);
  if (parsed == null) return date;
  final dateText =
      '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  if (time == null || time.isEmpty) return dateText;
  return '$dateText · ${time.substring(0, time.length >= 5 ? 5 : time.length)}';
}
