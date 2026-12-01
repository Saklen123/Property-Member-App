import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/visitors_models.dart';
import '../../data/visitors_repository.dart';
import 'visitor_form_page.dart';

enum _VisitorFilter { all, checkedIn, checkedOut, preApproved }

class ResidentVisitorsPage extends StatefulWidget {
  const ResidentVisitorsPage({super.key});

  @override
  State<ResidentVisitorsPage> createState() => _ResidentVisitorsPageState();
}

class _ResidentVisitorsPageState extends State<ResidentVisitorsPage> {
  final VisitorsRepository _repository = VisitorsRepository();
  final TextEditingController _searchController = TextEditingController();
  ResidentVisitorsData? _data;
  bool _loading = true;
  String? _error;
  _VisitorFilter _filter = _VisitorFilter.all;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void initState() {
    super.initState();
    _loadVisitors();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadVisitors() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repository.loadVisitors();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } on VisitorsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  List<_VisitorListItem> get _allVisitors {
    final data = _data;
    if (data == null) return const [];
    final entries = <_VisitorListItem>[
      ...data.logs.map(
        (visitor) => _VisitorListItem.fromLog(visitor),
      ),
      ...data.expectedVisitors.map(
        (visitor) => _VisitorListItem.fromExpected(visitor),
      ),
    ];
    entries.sort((a, b) => b.sortDate.compareTo(a.sortDate));
    return entries;
  }

  List<_VisitorListItem> get _filteredVisitors {
    final query = _searchController.text.trim().toLowerCase();
    return _allVisitors.where((visitor) {
      final matchesSearch = query.isEmpty ||
          visitor.name.toLowerCase().contains(query) ||
          (visitor.phone ?? '').toLowerCase().contains(query) ||
          (visitor.vehicleNumber ?? '').toLowerCase().contains(query) ||
          visitor.type.toLowerCase().contains(query);
      if (!matchesSearch) return false;

      final matchesStatus = switch (_filter) {
        _VisitorFilter.all => true,
        _VisitorFilter.checkedIn => visitor.status == 'CHECKED_IN',
        _VisitorFilter.checkedOut => visitor.status == 'CHECKED_OUT',
        _VisitorFilter.preApproved =>
          visitor.status == 'PRE_APPROVED' || visitor.status == 'EXPECTED',
      };
      if (!matchesStatus) return false;

      final from = _dateFrom;
      if (from != null &&
          visitor.sortDate
              .isBefore(DateTime(from.year, from.month, from.day))) {
        return false;
      }
      final to = _dateTo;
      if (to != null &&
          visitor.sortDate.isAfter(
            DateTime(to.year, to.month, to.day, 23, 59, 59, 999),
          )) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<void> _openForm({ResidentExpectedVisitor? visitor}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorFormPage(
          repository: _repository,
          visitor: visitor,
        ),
      ),
    );
    if (saved == true && mounted) await _loadVisitors();
  }

  Future<void> _handleTap(_VisitorListItem visitor) async {
    final expected = visitor.expectedVisitor;
    if (expected != null && expected.canEdit) {
      await _openForm(visitor: expected);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.shield_outlined, color: AppColors.primary),
        title: const Text('Not Allowed'),
        content: Text(
          expected == null
              ? 'You are not allowed to edit this visitor entry. '
                  'This entry was created by the gatekeeper.'
              : 'This visitor entry can no longer be edited because it has '
                  'been checked in or cancelled.',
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

  Future<void> _pickDate({required bool from}) async {
    final selectedDate = from ? _dateFrom : _dateTo;
    final selected = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (from) {
        _dateFrom = selected;
      } else {
        _dateTo = selected;
      }
    });
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _filter = _VisitorFilter.all;
      _dateFrom = null;
      _dateTo = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visitors = _filteredVisitors;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: const Text('Visitors'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadVisitors,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Visitor'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadVisitors,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search visitors...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final filter in _VisitorFilter.values) _filterChip(filter),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(from: true),
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(_dateLabel('From', _dateFrom)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(from: false),
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(_dateLabel('To', _dateTo)),
                  ),
                ),
                IconButton(
                  tooltip: 'Clear filters',
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _filterTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 50),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _VisitorsError(message: _error!, onRetry: _loadVisitors)
            else if (visitors.isEmpty)
              const _VisitorsEmpty()
            else
              for (final visitor in visitors)
                _VisitorCard(
                  visitor: visitor,
                  onTap: () => _handleTap(visitor),
                ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(_VisitorFilter filter) {
    final selected = _filter == filter;
    final count = _allVisitors.where((visitor) {
      return switch (filter) {
        _VisitorFilter.all => true,
        _VisitorFilter.checkedIn => visitor.status == 'CHECKED_IN',
        _VisitorFilter.checkedOut => visitor.status == 'CHECKED_OUT',
        _VisitorFilter.preApproved =>
          visitor.status == 'PRE_APPROVED' || visitor.status == 'EXPECTED',
      };
    }).length;
    return ChoiceChip(
      label: Text('${_filterLabel(filter)}  $count'),
      selected: selected,
      onSelected: (_) => setState(() => _filter = filter),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.black,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.lightGrey,
      ),
    );
  }

  String get _filterTitle => switch (_filter) {
        _VisitorFilter.all => 'All Visitors',
        _VisitorFilter.checkedIn => 'Current In',
        _VisitorFilter.checkedOut => 'Current Out',
        _VisitorFilter.preApproved => 'Pre-Approved Visitors',
      };

  String _filterLabel(_VisitorFilter filter) => switch (filter) {
        _VisitorFilter.all => 'All',
        _VisitorFilter.checkedIn => 'Current In',
        _VisitorFilter.checkedOut => 'Current Out',
        _VisitorFilter.preApproved => 'Pre-Approved',
      };

  String _dateLabel(String label, DateTime? date) {
    if (date == null) return label;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

class _VisitorListItem {
  const _VisitorListItem({
    required this.id,
    required this.name,
    required this.phone,
    required this.type,
    required this.vehicleNumber,
    required this.note,
    required this.status,
    required this.sortDate,
    required this.checkedOutAt,
    this.expectedVisitor,
  });

  final String id;
  final String name;
  final String? phone;
  final String type;
  final String? vehicleNumber;
  final String? note;
  final String status;
  final DateTime sortDate;
  final DateTime? checkedOutAt;
  final ResidentExpectedVisitor? expectedVisitor;

  factory _VisitorListItem.fromLog(ResidentVisitorLog visitor) =>
      _VisitorListItem(
        id: visitor.id,
        name: visitor.name,
        phone: visitor.mobileNumber,
        type: visitor.entryReasonName ?? 'Visit',
        vehicleNumber: visitor.vehicleNumber,
        note: visitor.note,
        status: visitor.status,
        sortDate: visitor.checkedInAt,
        checkedOutAt: visitor.checkedOutAt,
      );

  factory _VisitorListItem.fromExpected(ResidentExpectedVisitor visitor) {
    final expectedDate = visitor.expectedDate;
    final timeParts = visitor.expectedTime?.split(':') ?? const [];
    final hour = timeParts.isEmpty ? 0 : int.tryParse(timeParts[0]) ?? 0;
    final minute = timeParts.length < 2 ? 0 : int.tryParse(timeParts[1]) ?? 0;
    return _VisitorListItem(
      id: visitor.id,
      name: visitor.expectedName,
      phone: visitor.phone,
      type: visitor.visitorType ?? 'Visitor',
      vehicleNumber: visitor.vehicleNumber,
      note: visitor.notes,
      status: visitor.status,
      sortDate: DateTime(
        expectedDate.year,
        expectedDate.month,
        expectedDate.day,
        hour,
        minute,
      ),
      checkedOutAt: null,
      expectedVisitor: visitor,
    );
  }
}

class _VisitorCard extends StatelessWidget {
  const _VisitorCard({
    required this.visitor,
    required this.onTap,
  });

  final _VisitorListItem visitor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, foreground, background) = _statusColors(visitor.status);
    final checkedOut = visitor.checkedOutAt;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE6E9ED)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 21,
                    backgroundColor: AppColors.primaryTint,
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visitor.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          visitor.phone ?? 'Phone not provided',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  _VisitorMetadata(
                    icon: Icons.category_outlined,
                    text: visitor.type,
                  ),
                  _VisitorMetadata(
                    icon: Icons.schedule_rounded,
                    text: _formatDateTime(visitor.sortDate),
                  ),
                  if (visitor.vehicleNumber?.isNotEmpty == true)
                    _VisitorMetadata(
                      icon: Icons.directions_car_outlined,
                      text: visitor.vehicleNumber!,
                    ),
                  if (checkedOut != null)
                    _VisitorMetadata(
                      icon: Icons.logout_rounded,
                      text: 'Out ${_formatDateTime(checkedOut)}',
                    ),
                ],
              ),
              if (visitor.note?.isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Text(
                  'Gatekeeper log: ${visitor.note}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.grey,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static (String, Color, Color) _statusColors(String status) {
    switch (status) {
      case 'CHECKED_IN':
        return ('Current In', AppColors.iconGreen, AppColors.greenTint);
      case 'CHECKED_OUT':
        return ('Current Out', AppColors.iconSlate, AppColors.slateTint);
      case 'PRE_APPROVED':
        return ('Pre-Approved', AppColors.iconBlue, AppColors.blueTint);
      case 'EXPECTED':
        return ('Expected', AppColors.iconAmber, AppColors.amberTint);
      case 'CANCELLED':
        return ('Cancelled', AppColors.iconSlate, AppColors.slateTint);
      default:
        return (
          status.replaceAll('_', ' '),
          AppColors.grey,
          AppColors.slateTint
        );
    }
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
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour < 12 ? 'AM' : 'PM';
    return '${months[value.month - 1]} ${value.day}, ${value.year} '
        '$hour:$minute $period';
  }
}

class _VisitorMetadata extends StatelessWidget {
  const _VisitorMetadata({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.grey),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.grey),
            ),
          ),
        ],
      );
}

class _VisitorsEmpty extends StatelessWidget {
  const _VisitorsEmpty();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 52),
        child: Column(
          children: [
            Icon(Icons.people_outline_rounded, size: 48, color: AppColors.grey),
            SizedBox(height: 12),
            Text(
              'No visitors found.',
              style: TextStyle(color: AppColors.grey),
            ),
          ],
        ),
      );
}

class _VisitorsError extends StatelessWidget {
  const _VisitorsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 18),
        child: Column(
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red.shade700),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
}
