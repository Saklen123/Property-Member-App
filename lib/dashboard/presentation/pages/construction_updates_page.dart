import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../data/construction_repository.dart';
import 'widgets/construction_building_visual.dart';

class ConstructionUpdatesPage extends StatefulWidget {
  const ConstructionUpdatesPage({super.key});

  @override
  State<ConstructionUpdatesPage> createState() =>
      _ConstructionUpdatesPageState();
}

class _ConstructionUpdatesPageState extends State<ConstructionUpdatesPage> {
  static const _filters = [
    'All',
    'Completed',
    'Under construction',
    'Pending',
    'Refuge',
  ];

  final _repository = ConstructionRepository();
  final _searchController = TextEditingController();
  late Future<ConstructionOverview> _overviewFuture;
  String? _selectedBlockId;
  String _selectedFilter = 'All';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _overviewFuture = _repository.load();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() => _overviewFuture = _repository.load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        title: const Text(
          'Construction Updates',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh updates',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<ConstructionOverview>(
        future: _overviewFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _LoadError(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final overview = snapshot.data;
          if (overview == null) {
            return _LoadError(
              message: 'No construction data was returned.',
              onRetry: _reload,
            );
          }
          return _buildContent(overview);
        },
      ),
    );
  }

  Widget _buildContent(ConstructionOverview overview) {
    final myUnit = _myUnit(overview);
    final activeBlockId = _selectedBlockId ?? myUnit?.blockId;
    final visibleLogs = _visibleLogs(overview, myUnit, activeBlockId);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ConstructionBuildingVisual(
          blocks: overview.blocks,
          floors: overview.floors,
          selectedBlockId: activeBlockId,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WingSelector(
                blocks: overview.blocks,
                selectedBlockId: _selectedBlockId,
                onSelected: (blockId) {
                  setState(() => _selectedBlockId = blockId);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _FilterButton(
                    value: _selectedFilter,
                    onSelected: (value) {
                      setState(() => _selectedFilter = value);
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value.trim()),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search construction info',
                        hintStyle: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.primaryLight,
                        ),
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 13),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: AppColors.primaryTintStrong,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                _selectedBlockId == null
                    ? 'My flat updates'
                    : '${_selectedBlockName(overview)} updates',
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _TimelineCard(
                logs: visibleLogs,
                emptyMessage: _selectedBlockId == null && myUnit == null
                    ? 'No flat is linked to this profile yet.'
                    : 'No construction updates match this selection.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  ConstructionUnit? _myUnit(ConstructionOverview overview) {
    final unitId = overview.myUnitId;
    if (unitId == null) return null;
    for (final unit in overview.units) {
      if (unit.id == unitId && !unit.isDeleted) return unit;
    }
    return null;
  }

  String _selectedBlockName(ConstructionOverview overview) {
    for (final block in overview.blocks) {
      if (block.id == _selectedBlockId) return block.displayName;
    }
    return 'Wing';
  }

  List<ConstructionLog> _visibleLogs(
    ConstructionOverview overview,
    ConstructionUnit? myUnit,
    String? blockId,
  ) {
    final unitIds = <String>{};
    final floorIds = <String>{};

    if (_selectedBlockId == null) {
      if (myUnit != null) {
        unitIds.add(myUnit.id);
        if (myUnit.floorId != null) floorIds.add(myUnit.floorId!);
      }
    } else {
      unitIds.addAll(
        overview.units
            .where((unit) => unit.blockId == blockId)
            .map((unit) => unit.id),
      );
      floorIds.addAll(
        overview.floors
            .where((floor) => floor.blockId == blockId)
            .map((floor) => floor.id),
      );
    }

    return overview.logs.where((log) {
      final matchesSelection = switch (log.entityType) {
        'BLOCK' => blockId != null && log.entityId == blockId,
        'UNIT' => unitIds.contains(log.entityId),
        'FLOOR' => floorIds.contains(log.entityId),
        _ => false,
      };
      return matchesSelection && _matchesFilter(log) && _matchesSearch(log);
    }).toList(growable: false);
  }

  bool _matchesFilter(ConstructionLog log) {
    if (_selectedFilter == 'All') return true;
    return _logStatus(log) == _selectedFilter;
  }

  bool _matchesSearch(ConstructionLog log) {
    if (_searchQuery.isEmpty) return true;
    final query = _searchQuery.toLowerCase();
    return [
      log.title,
      log.details,
      log.field,
      log.before ?? '',
      log.after ?? '',
      log.actor ?? '',
    ].any((value) => value.toLowerCase().contains(query));
  }

  String _logStatus(ConstructionLog log) {
    if ('${log.field} ${log.note}'.toLowerCase().contains('refuge')) {
      return 'Refuge';
    }
    final value = log.after;
    if (value == null) return 'Update';
    try {
      return ConstructionStatus.parse(value).label;
    } on FormatException {
      return 'Update';
    }
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.grey,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, height: 1.4),
            ),
            const SizedBox(height: 16),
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

class _WingSelector extends StatelessWidget {
  const _WingSelector({
    required this.blocks,
    required this.selectedBlockId,
    required this.onSelected,
  });

  final List<ConstructionBlock> blocks;
  final String? selectedBlockId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: const Color(0xFFD5D5D5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _WingChip(
              label: 'My flat',
              selected: selectedBlockId == null,
              onTap: () => onSelected(null),
            ),
            for (final block in blocks)
              _WingChip(
                label: block.displayName,
                selected: selectedBlockId == block.id,
                onTap: () => onSelected(block.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _WingChip extends StatelessWidget {
  const _WingChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.primaryLight,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.value, required this.onSelected});

  final String value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (context) => _ConstructionUpdatesPageState._filters
          .map(
            (filter) => PopupMenuItem(
              value: filter,
              child: Text(filter),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.primaryTintStrong),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value == 'All' ? 'Filters' : value,
              style: const TextStyle(
                color: AppColors.primaryLight,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.primaryLight,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.logs,
    required this.emptyMessage,
  });

  final List<ConstructionLog> logs;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD2D2D2)),
      ),
      child: logs.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            )
          : Column(
              children: [
                for (var index = 0; index < logs.length; index++) ...[
                  _TimelineRow(log: logs[index]),
                  if (index < logs.length - 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Divider(height: 1, color: Color(0xFFD8D8D8)),
                    ),
                ],
              ],
            ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.log});

  final ConstructionLog log;

  @override
  Widget build(BuildContext context) {
    final status = _statusFor(log);
    final color = _statusColor(status);
    final actor = log.actor;
    final details = [
      log.details,
      if (actor != null && actor.isNotEmpty) 'By $actor',
    ].where((value) => value.isNotEmpty).join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              _formatDateTime(log.createdAt),
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
          Container(
            width: 1,
            height: 65,
            margin: const EdgeInsets.only(right: 12),
            color: const Color(0xFFD8D8D8),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  details,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color.withValues(alpha: 0.82),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDateTime(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final meridiem = local.hour < 12 ? 'AM' : 'PM';
    return '${local.day.toString().padLeft(2, '0')}-${months[local.month - 1]}-${local.year},\n$hour:$minute $meridiem';
  }

  static String _statusFor(ConstructionLog log) {
    if ('${log.field} ${log.note}'.toLowerCase().contains('refuge')) {
      return 'Refuge';
    }
    try {
      return ConstructionStatus.parse(log.after ?? '').label;
    } on FormatException {
      return 'Under construction';
    }
  }

  static Color _statusColor(String status) => switch (status) {
        'Completed' => const Color(0xFF159447),
        'Pending' => const Color(0xFFE50046),
        'Refuge' => const Color(0xFF929292),
        _ => const Color(0xFFEF7900),
      };
}
