import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_asset_inventory_models.dart';
import '../../data/society_admin_asset_inventory_repository.dart';

class SocietyAdminAssetInventoryPage extends StatefulWidget {
  const SocietyAdminAssetInventoryPage({
    super.key,
    this.repository,
  });

  final SocietyAdminAssetInventoryRepository? repository;

  @override
  State<SocietyAdminAssetInventoryPage> createState() =>
      _SocietyAdminAssetInventoryPageState();
}

class _SocietyAdminAssetInventoryPageState
    extends State<SocietyAdminAssetInventoryPage> {
  late final SocietyAdminAssetInventoryRepository _repository;
  late Future<SocietyAdminAssetInventoryData> _data;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminAssetInventoryRepository();
    _data = _repository.loadData();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadData();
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
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Asset & Inventory'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.accentLight,
              tabs: [
                Tab(text: 'Assets'),
                Tab(text: 'Inventory'),
              ],
            ),
          ),
          body: FutureBuilder<SocietyAdminAssetInventoryData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _AssetInventoryError(
                  message: snapshot.error is SocietyAdminApiException
                      ? (snapshot.error! as SocietyAdminApiException).message
                      : 'Could not load assets and inventory.',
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
                  _AssetsList(
                    assets: data.assets,
                    onRefresh: _reload,
                    onView: _showAssetHistory,
                  ),
                  _InventoryList(
                    items: data.stockItems,
                    onRefresh: _reload,
                    onView: _showMovementHistory,
                  ),
                ],
              );
            },
          ),
        ),
      );

  Future<void> _showAssetHistory(SocietyAdminAsset asset) async {
    final services = _repository.loadServices(asset.id);
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: FutureBuilder<List<SocietyAdminAssetService>>(
          future: services,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _HistoryDialog(
                title: asset.name,
                error: _errorMessage(snapshot.error!),
              );
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }
            return _AssetHistoryDialog(
              asset: asset,
              services: snapshot.data!,
            );
          },
        ),
      ),
    );
  }

  Future<void> _showMovementHistory(SocietyAdminStockItem item) async {
    final movements = _repository.loadMovements(item.id);
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: FutureBuilder<List<SocietyAdminStockMovement>>(
          future: movements,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _HistoryDialog(
                title: item.name,
                error: _errorMessage(snapshot.error!),
              );
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }
            return _MovementHistoryDialog(
              item: item,
              movements: snapshot.data!,
            );
          },
        ),
      ),
    );
  }
}

class _AssetsList extends StatelessWidget {
  const _AssetsList({
    required this.assets,
    required this.onRefresh,
    required this.onView,
  });

  final List<SocietyAdminAsset> assets;
  final Future<void> Function() onRefresh;
  final ValueChanged<SocietyAdminAsset> onView;

  @override
  Widget build(BuildContext context) {
    final overdue = assets.where((asset) => asset.serviceOverdue).length;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(
            title: 'Tracked assets',
            count: assets.length,
            icon: Icons.precision_manufacturing_outlined,
            subtitle: overdue == 0
                ? 'Society-wide'
                : '$overdue asset${overdue == 1 ? '' : 's'} due for service',
          ),
          const SizedBox(height: 12),
          if (assets.isEmpty)
            const _EmptyCard(message: 'No assets have been recorded.')
          else
            for (final asset in assets)
              Card(
                color: AppColors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    asset.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      asset.code,
                      if (asset.category?.isNotEmpty == true) asset.category!,
                      if (asset.location?.isNotEmpty == true) asset.location!,
                      'Condition: ${_condition(asset.condition)}',
                      if (asset.nextDueOn != null)
                        'Next service: ${_date(asset.nextDueOn)}',
                    ].join(' · '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: asset.serviceOverdue
                      ? const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.error,
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: () => onView(asset),
                ),
              ),
        ],
      ),
    );
  }
}

class _InventoryList extends StatelessWidget {
  const _InventoryList({
    required this.items,
    required this.onRefresh,
    required this.onView,
  });

  final List<SocietyAdminStockItem> items;
  final Future<void> Function() onRefresh;
  final ValueChanged<SocietyAdminStockItem> onView;

  @override
  Widget build(BuildContext context) {
    final reorderCount = items.where((item) => item.needsReorder).length;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(
            title: 'Inventory items',
            count: items.length,
            icon: Icons.inventory_2_outlined,
            subtitle: reorderCount == 0
                ? 'Society-wide,  '
                : '$reorderCount item${reorderCount == 1 ? '' : 's'} at reorder level',
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const _EmptyCard(message: 'No inventory items have been recorded.')
          else
            for (final item in items)
              Card(
                color: AppColors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      item.code,
                      if (item.category?.isNotEmpty == true) item.category!,
                      if (item.storeLocation?.isNotEmpty == true)
                        item.storeLocation!,
                      'Reorder at: ${item.reorderLevel ?? '—'} ${item.unit}',
                    ].join(' · '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    '${item.balance} ${item.unit}',
                    style: TextStyle(
                      color:
                          item.needsReorder ? AppColors.error : AppColors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => onView(item),
                ),
              ),
        ],
      ),
    );
  }
}

class _AssetHistoryDialog extends StatelessWidget {
  const _AssetHistoryDialog({
    required this.asset,
    required this.services,
  });

  final SocietyAdminAsset asset;
  final List<SocietyAdminAssetService> services;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(asset.name),
        content: SizedBox(
          width: 440,
          child: ListView(
            shrinkWrap: true,
            children: [
              _DetailLine(label: 'Code', value: asset.code),
              _DetailLine(label: 'Category', value: asset.category ?? '—'),
              _DetailLine(label: 'Location', value: asset.location ?? '—'),
              _DetailLine(label: 'Serial number', value: asset.serialNo ?? '—'),
              _DetailLine(
                label: 'Make / model',
                value: [asset.make, asset.model]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' / ')
                    .ifEmpty('—'),
              ),
              _DetailLine(
                label: 'Purchase date',
                value: _date(asset.purchaseDate),
              ),
              _DetailLine(
                label: 'Purchase cost',
                value: asset.purchaseCostMinor == null
                    ? '—'
                    : _money(asset.purchaseCostMinor!),
              ),
              _DetailLine(
                label: 'Warranty',
                value: asset.warrantyExpiresAt == null
                    ? '—'
                    : '${_date(asset.warrantyExpiresAt)}'
                        '${asset.warrantyExpired ? ' · Expired' : ''}',
              ),
              _DetailLine(
                label: 'Condition',
                value: _condition(asset.condition),
              ),
              if (asset.notes?.isNotEmpty == true)
                _DetailLine(label: 'Notes', value: asset.notes!),
              const Divider(height: 24),
              const Text(
                'Service history',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              if (services.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No service history.'),
                )
              else
                for (final service in services)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Serviced ${_date(service.servicedOn)}'),
                    subtitle: Text(
                      [
                        if (service.nextDueOn != null)
                          'Next due ${_date(service.nextDueOn)}',
                        if (service.notes?.isNotEmpty == true) service.notes!,
                      ].join(' · '),
                    ),
                    trailing: service.costMinor == null
                        ? null
                        : Text(_money(service.costMinor!)),
                  ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
}

class _MovementHistoryDialog extends StatelessWidget {
  const _MovementHistoryDialog({
    required this.item,
    required this.movements,
  });

  final SocietyAdminStockItem item;
  final List<SocietyAdminStockMovement> movements;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(item.name),
        content: SizedBox(
          width: 440,
          child: ListView(
            shrinkWrap: true,
            children: [
              _DetailLine(label: 'Code', value: item.code),
              _DetailLine(
                  label: 'Balance', value: '${item.balance} ${item.unit}'),
              _DetailLine(
                label: 'Reorder level',
                value: item.reorderLevel == null
                    ? '—'
                    : '${item.reorderLevel} ${item.unit}',
              ),
              _DetailLine(label: 'Store', value: item.storeLocation ?? '—'),
              if (item.notes?.isNotEmpty == true)
                _DetailLine(label: 'Notes', value: item.notes!),
              const Divider(height: 24),
              const Text(
                'Movement history',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              if (movements.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No stock movements.'),
                )
              else
                for (final movement in movements)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${_movementLabel(movement.kind)}'
                      '${movement.party == null ? '' : ' · ${movement.party}'}',
                    ),
                    subtitle: Text(
                      '${_date(movement.movedOn)}'
                      '${movement.notes?.isNotEmpty == true ? ' · ${movement.notes}' : ''}',
                    ),
                    trailing: Text(
                      '${movement.quantity > 0 ? '+' : ''}${movement.quantity}',
                      style: TextStyle(
                        color: movement.quantity < 0
                            ? AppColors.error
                            : AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
}

class _HistoryDialog extends StatelessWidget {
  const _HistoryDialog({required this.title, required this.error});

  final String title;
  final String error;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(title),
        content: Text(error),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.subtitle,
  });

  final String title;
  final int count;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: ListTile(
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: Text(
            '$count',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
        padding: const EdgeInsets.only(top: 7),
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
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
}

class _AssetInventoryError extends StatelessWidget {
  const _AssetInventoryError({required this.message, required this.onRetry});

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
    : 'Could not load history.';

String _date(DateTime? value) {
  if (value == null) return '—';
  return '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';
}

String _money(int minor) => '₹${(minor / 100).toStringAsFixed(2)}';

String _condition(String condition) => switch (condition) {
      'IN_USE' => 'In use',
      'UNDER_REPAIR' => 'Under repair',
      'IDLE' => 'Idle',
      'DISPOSED' => 'Disposed',
      _ => condition,
    };

String _movementLabel(String kind) => switch (kind) {
      'RECEIPT' => 'Received',
      'ISSUE' => 'Issued',
      'ADJUSTMENT' => 'Adjustment',
      _ => kind,
    };

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
