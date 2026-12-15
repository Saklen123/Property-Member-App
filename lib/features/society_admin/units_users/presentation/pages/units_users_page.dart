import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/units_users_models.dart';
import '../../data/units_users_repository.dart';
import 'resident_form_page.dart';
import 'unit_form_page.dart';

class UnitsUsersPage extends StatefulWidget {
  const UnitsUsersPage({super.key});

  @override
  State<UnitsUsersPage> createState() => _UnitsUsersPageState();
}

class _UnitsUsersPageState extends State<UnitsUsersPage> {
  final _repository = SocietyAdminUnitsUsersRepository();
  final _searchController = TextEditingController();
  late Future<_UnitsUsersData> _data;
  String _residentStatus = 'APPROVED';
  String _search = '';
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<_UnitsUsersData> _load() async {
    late final List<SocietyAdminUnit> units;
    late final List<SocietyAdminBlock> blocks;
    late final List<SocietyAdminResident> residents;
    await Future.wait<void>([
      _repository.loadUnits().then<void>((value) => units = value),
      _repository.loadBlocks().then<void>((value) => blocks = value),
      _repository
          .loadResidents(_residentStatus)
          .then<void>((value) => residents = value),
    ]);
    return _UnitsUsersData(
      units: units,
      blocks: blocks,
      residents: residents,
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
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _add(_UnitsUsersData data) async {
    final result = _selectedTab == 0
        ? await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => UnitFormPage(
                repository: _repository,
                blocks: data.blocks,
              ),
            ),
          )
        : await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => ResidentFormPage(
                repository: _repository,
                units: data.units,
              ),
            ),
          );
    if (result == true && mounted) _reload();
  }

  Future<void> _editUnit(
    _UnitsUsersData data,
    SocietyAdminUnit unit,
  ) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => UnitFormPage(
          repository: _repository,
          blocks: data.blocks,
          unit: unit,
        ),
      ),
    );
    if (result == true && mounted) _reload();
  }

  Future<void> _editResident(
    _UnitsUsersData data,
    SocietyAdminResident resident,
  ) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ResidentFormPage(
          repository: _repository,
          units: data.units,
          resident: resident,
        ),
      ),
    );
    if (result == true && mounted) _reload();
  }

  Future<void> _viewUnit(
    _UnitsUsersData data,
    SocietyAdminUnit unit,
  ) async {
    final edit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(unit.label),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DetailLine(
                label: 'Category',
                value: _formatValue(unit.unitCategory),
              ),
              _DetailLine(
                label: 'Floor',
                value: unit.floor?.toString() ?? 'Not set',
              ),
              _DetailLine(
                label: 'Area',
                value: unit.areaSqft == null
                    ? 'Not set'
                    : '${unit.areaSqft} sq ft',
              ),
              _DetailLine(
                label: 'Unit type',
                value: unit.unitType?.isNotEmpty == true
                    ? unit.unitType!
                    : 'Not set',
              ),
              const SizedBox(height: 8),
              const Text(
                'Residents',
                style: TextStyle(
                  color: AppColors.black,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (unit.owners.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'No residents linked.',
                    style: TextStyle(color: AppColors.grey),
                  ),
                )
              else
                for (final member in unit.owners)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${member.name} · ${_formatValue(member.type)} · ${_formatValue(member.approval)}',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 13,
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
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Edit unit'),
          ),
        ],
      ),
    );
    if (edit == true && mounted) await _editUnit(data, unit);
  }

  Future<void> _viewResident(
    _UnitsUsersData data,
    SocietyAdminResident resident,
  ) async {
    final edit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(resident.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DetailLine(label: 'Unit', value: resident.unitLabel),
              _DetailLine(label: 'Email', value: resident.email),
              _DetailLine(
                label: 'Phone',
                value: resident.phone?.isNotEmpty == true
                    ? resident.phone!
                    : 'Not set',
              ),
              _DetailLine(
                label: 'Type',
                value: _formatValue(resident.type),
              ),
              _DetailLine(
                label: 'Approval',
                value: _formatValue(resident.approval),
              ),
              _DetailLine(
                label: 'Intercom',
                value: resident.intercom?.isNotEmpty == true
                    ? resident.intercom!
                    : 'Not set',
              ),
              if (resident.designation?.isNotEmpty == true)
                _DetailLine(
                  label: 'Designation',
                  value: resident.designation!,
                ),
              _DetailLine(
                label: 'Committee member',
                value: resident.isCommittee ? 'Yes' : 'No',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Edit resident'),
          ),
        ],
      ),
    );
    if (edit == true && mounted) await _editResident(data, resident);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      
      body: FutureBuilder<_UnitsUsersData>(
        future: _data,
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
          final data = snapshot.data;
          if (data == null) {
            return _LoadError(
              message: 'No units or users were returned.',
              onRetry: _reload,
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _TabChoice(
                            label: 'Units',
                            selected: _selectedTab == 0,
                            onTap: () => setState(() => _selectedTab = 0),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TabChoice(
                            label: 'Users',
                            selected: _selectedTab == 1,
                            onTap: () => setState(() => _selectedTab = 1),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _search = value.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: _selectedTab == 0
                            ? 'Search units or blocks'
                            : 'Search residents',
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
                          borderSide: const BorderSide(
                            color: AppColors.lightGrey,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: AppColors.lightGrey,
                          ),
                        ),
                      ),
                    ),
                    if (_selectedTab == 1)
                      Align(
                        alignment: Alignment.centerRight,
                        child: DropdownButton<String>(
                          value: _residentStatus,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(
                              value: 'APPROVED',
                              child: Text('Approved users'),
                            ),
                            DropdownMenuItem(
                              value: 'UNAPPROVED',
                              child: Text('Unapproved users'),
                            ),
                            DropdownMenuItem(
                              value: 'DEACTIVATED',
                              child: Text('Deactivated users'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _residentStatus = value;
                              _data = _load();
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: _selectedTab == 0
                      ? _buildUnits(data)
                      : _buildResidents(data),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FutureBuilder<_UnitsUsersData>(
        future: _data,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (data == null) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _add(data),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: Text(_selectedTab == 0 ? 'Add unit' : 'Add user'),
          );
        },
      ),
    );
  }

  Widget _buildUnits(_UnitsUsersData data) {
    final units = data.units.where((unit) {
      if (_search.isEmpty) return true;
      return '${unit.number} ${unit.blockName} ${unit.unitCategory}'
          .toLowerCase()
          .contains(_search);
    }).toList();

    if (units.isEmpty) {
      return _EmptyList(
        message: _search.isEmpty
            ? 'No units yet. Add a unit to get started.'
            : 'No units match your search.',
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: units.length,
      separatorBuilder: (_, __) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final unit = units[index];
        final facts = [
          _formatValue(unit.unitCategory),
          if (unit.floor != null) 'Floor ${unit.floor}',
          if (unit.areaSqft != null) '${unit.areaSqft} sq ft',
          '${unit.owners.length} ${unit.owners.length == 1 ? 'resident' : 'residents'}',
        ];
        return _RecordCard(
          title: unit.label,
          subtitle: facts.join(' · '),
          icon: Icons.home_work_outlined,
          onTap: () => _viewUnit(data, unit),
          onEdit: () => _editUnit(data, unit),
        );
      },
    );
  }

  Widget _buildResidents(_UnitsUsersData data) {
    final residents = data.residents.where((resident) {
      if (_search.isEmpty) return true;
      return '${resident.name} ${resident.email} ${resident.unitLabel}'
          .toLowerCase()
          .contains(_search);
    }).toList();

    if (residents.isEmpty) {
      return _EmptyList(
        message: _search.isEmpty
            ? 'No users found for this approval status.'
            : 'No users match your search.',
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: residents.length,
      separatorBuilder: (_, __) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final resident = residents[index];
        final subtitle = [
          resident.unitLabel,
          _formatValue(resident.type),
          _formatValue(resident.approval),
        ].join(' · ');
        return _RecordCard(
          title: resident.name,
          subtitle: subtitle,
          icon: Icons.person_outline_rounded,
          onTap: () => _viewResident(data, resident),
          onEdit: () => _editResident(data, resident),
        );
      },
    );
  }
}

class _UnitsUsersData {
  const _UnitsUsersData({
    required this.units,
    required this.blocks,
    required this.residents,
  });

  final List<SocietyAdminUnit> units;
  final List<SocietyAdminBlock> blocks;
  final List<SocietyAdminResident> residents;
}

class _TabChoice extends StatelessWidget {
  const _TabChoice({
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
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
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
    required this.icon,
    required this.onTap,
    required this.onEdit,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.only(left: 14, right: 6),
        leading: CircleAvatar(
          backgroundColor: AppColors.primaryTint,
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ),
        trailing: IconButton(
          tooltip: 'Edit',
          onPressed: onEdit,
          icon: const Icon(
            Icons.edit_outlined,
            color: AppColors.primaryLight,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 65),
        const Icon(
          Icons.inbox_outlined,
          color: AppColors.primaryLight,
          size: 42,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.grey, fontSize: 13),
        ),
      ],
    );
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
        padding: const EdgeInsets.all(26),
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

String _formatValue(String value) =>
    value.replaceAll('_', ' ').toLowerCase().split(' ').map((word) {
      if (word.isEmpty) return word;
      return '${word[0].toUpperCase()}${word.substring(1)}';
    }).join(' ');
