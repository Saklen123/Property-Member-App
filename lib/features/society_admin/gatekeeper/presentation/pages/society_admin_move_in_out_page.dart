import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_gatekeeper_repository.dart';

class SocietyAdminMoveInOutPage extends StatefulWidget {
  const SocietyAdminMoveInOutPage({
    super.key,
    this.repository,
  });

  final SocietyAdminGatekeeperRepository? repository;

  @override
  State<SocietyAdminMoveInOutPage> createState() =>
      _SocietyAdminMoveInOutPageState();
}

class _SocietyAdminMoveInOutPageState extends State<SocietyAdminMoveInOutPage> {
  late final SocietyAdminGatekeeperRepository _repository;
  late Future<SocietyGatekeeperMoveInOut> _data;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminGatekeeperRepository();
    _data = _repository.loadMoveInOut();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadMoveInOut();
    setState(() => _data = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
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
        body: FutureBuilder<SocietyGatekeeperMoveInOut>(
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
                _MoveInList(moveIns: data.moveIns, onRefresh: _reload),
                _MoveOutList(moveOuts: data.moveOuts, onRefresh: _reload),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MoveInList extends StatelessWidget {
  const _MoveInList({required this.moveIns, required this.onRefresh});

  final List<SocietyGatekeeperMoveIn> moveIns;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Move-in requests',
              count: moveIns.length,
              icon: Icons.login_rounded,
            ),
            const SizedBox(height: 14),
            if (moveIns.isEmpty)
              const _EmptyCard(message: 'No move-in requests found.')
            else
              for (final request in moveIns)
                _ReadOnlyRecordCard(
                  title: request.name,
                  subtitle:
                      '${request.blockName} · ${request.unitNumber} · ${_formatDate(request.moveInDate)}',
                  status: request.approved ? 'APPROVED' : 'PENDING',
                  details: [
                    if (request.trackerStatus?.isNotEmpty == true)
                      'Tracker: ${request.trackerStatus}',
                    if (request.scheduledMoveInAt?.isNotEmpty == true)
                      'Scheduled: ${_formatDate(request.scheduledMoveInAt!)}',
                    if (request.finalVerifiedAt?.isNotEmpty == true)
                      'Verified: ${_formatDate(request.finalVerifiedAt!)}',
                  ],
                ),
          ],
        ),
      );
}

class _MoveOutList extends StatelessWidget {
  const _MoveOutList({required this.moveOuts, required this.onRefresh});

  final List<SocietyGatekeeperMoveOut> moveOuts;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Move-out records',
              count: moveOuts.length,
              icon: Icons.logout_rounded,
            ),
            const SizedBox(height: 14),
            if (moveOuts.isEmpty)
              const _EmptyCard(message: 'No move-out records found.')
            else
              for (final request in moveOuts)
                _ReadOnlyRecordCard(
                  title: request.unitLabel,
                  subtitle: [
                    request.primaryContactName,
                    request.billToPartyName,
                    if (request.movedOutAt != null)
                      'Moved out ${_formatDate(request.movedOutAt!)}',
                  ].whereType<String>().where((text) => text.isNotEmpty).join(
                        ' · ',
                      ),
                  status: request.movedOutAt != null
                      ? 'MOVED OUT'
                      : request.allowed
                          ? 'ALLOWED'
                          : 'PENDING',
                  details: [
                    if (request.hasDues) 'Dues noted',
                    if (request.nocStatus?.isNotEmpty == true)
                      'NOC: ${request.nocStatus}',
                    if (request.allowedAt?.isNotEmpty == true)
                      'Allowed: ${_formatDate(request.allowedAt!)}',
                  ],
                ),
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
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title),
          trailing: Text(
            '$count',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

class _ReadOnlyRecordCard extends StatelessWidget {
  const _ReadOnlyRecordCard({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.details,
  });

  final String title;
  final String subtitle;
  final String status;
  final List<String> details;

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
            ],
          ),
        ),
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
  if (date == null) return value;
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
