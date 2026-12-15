import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/visitors_models.dart';
import '../../data/visitors_repository.dart';
import 'visitor_form_page.dart';

enum ResidentVisitorFilter {
  all,
  pendingApproval,
  checkedIn,
  checkedOut,
  preApproved,
}

enum _VisitorDateFilterAction { from, to, clear }

class ResidentVisitorsPage extends StatefulWidget {
  const ResidentVisitorsPage({
    super.key,
    this.initialFilter = ResidentVisitorFilter.all,
    this.repository,
  });

  final ResidentVisitorFilter initialFilter;
  final VisitorsRepository? repository;

  @override
  State<ResidentVisitorsPage> createState() => _ResidentVisitorsPageState();
}

class _ResidentVisitorsPageState extends State<ResidentVisitorsPage> {
  late final VisitorsRepository _repository;
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _respondingVisitorIds = {};
  ResidentVisitorsData? _data;
  bool _loading = true;
  String? _error;
  ResidentVisitorFilter _filter = ResidentVisitorFilter.all;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? VisitorsRepository();
    _filter = widget.initialFilter;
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
    entries.sort((a, b) {
      final aDate = a.sortDate;
      final bDate = b.sortDate;
      if (aDate == null) return bDate == null ? 0 : 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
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
        ResidentVisitorFilter.all => true,
        ResidentVisitorFilter.pendingApproval => visitor.requiresApproval,
        ResidentVisitorFilter.checkedIn => visitor.status == 'CHECKED_IN',
        ResidentVisitorFilter.checkedOut => visitor.status == 'CHECKED_OUT',
        ResidentVisitorFilter.preApproved =>
          visitor.status == 'PRE_APPROVED' || visitor.status == 'EXPECTED',
      };
      if (!matchesStatus) return false;

      final from = _dateFrom;
      final sortDate = visitor.sortDate;
      if (from != null) {
        if (sortDate == null ||
            sortDate.isBefore(DateTime(from.year, from.month, from.day))) {
          return false;
        }
      }
      final to = _dateTo;
      if (to != null) {
        if (sortDate == null ||
            sortDate.isAfter(
              DateTime(to.year, to.month, to.day, 23, 59, 59, 999),
            )) {
          return false;
        }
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

  Future<void> _respondToVisitorRequest(
    _VisitorListItem visitor, {
    required bool approve,
  }) async {
    if (!approve) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancel visitor request?'),
          content: Text("Cancel ${visitor.name}'s request to visit?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep request'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Cancel request'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _respondingVisitorIds.add(visitor.id));
    try {
      if (approve) {
        await _repository.approveVisitorRequest(visitor.id);
      } else {
        await _repository.rejectVisitorRequest(visitor.id);
      }
      if (!mounted) return;
      _showMessage(
        approve ? 'Visitor request approved.' : 'Visitor request cancelled.',
      );
      await _loadVisitors();
    } on VisitorsException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) {
        setState(() => _respondingVisitorIds.remove(visitor.id));
      }
    }
  }

  Future<void> _handleTap(_VisitorListItem visitor) async {
    final expected = visitor.expectedVisitor;
    if (expected != null && expected.canEdit) {
      await _openForm(visitor: expected);
      return;
    }
    await _showVisitorDetails(visitor);
  }

  Future<void> _showVisitorDetails(_VisitorListItem visitor) async {
    final details = <(String, String)>[
      ('Status', visitor.status.replaceAll('_', ' ')),
      if (visitor.approvalStatus != null || visitor.requiresApproval)
        (
          'Approval',
          (visitor.approvalStatus ?? 'PENDING_APPROVAL').replaceAll('_', ' '),
        ),
      if (visitor.phone?.trim().isNotEmpty == true)
        ('Phone', visitor.phone!.trim()),
      ('Visitor type', visitor.type),
      if (visitor.sortDate != null)
        ('Date and time', _VisitorCard._formatDateTime(visitor.sortDate!)),
      if (visitor.checkedOutAt != null)
        (
          'Checked out',
          _VisitorCard._formatDateTime(visitor.checkedOutAt!),
        ),
      if (visitor.vehicleNumber?.trim().isNotEmpty == true)
        ('Vehicle', visitor.vehicleNumber!.trim()),
      if (visitor.idProof?.trim().isNotEmpty == true)
        ('ID proof', visitor.idProof!.trim()),
      if (visitor.note?.trim().isNotEmpty == true)
        ('Gatekeeper note', visitor.note!.trim()),
    ];
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(visitor.name),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (visitor.photoUrl?.trim().isNotEmpty == true) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      visitor.photoUrl!.trim(),
                      width: double.infinity,
                      height: 170,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox(
                        height: 100,
                        child: Center(
                          child: Text('Could not load visitor photo.'),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                for (final (label, value) in details)
                  _VisitorDetailRow(label: label, value: value),
              ],
            ),
          ),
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

  Future<void> _callVisitor(String? phone) async {
    final number = phone?.trim();
    if (number == null || number.isEmpty) return;
    try {
      final opened = await launchUrl(
        Uri(scheme: 'tel', path: number),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        _showMessage('Could not open the phone dialer.');
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not open the phone dialer: ${error.message}');
      }
    }
  }

  bool get _hasFilters =>
      _searchController.text.trim().isNotEmpty ||
      _filter != ResidentVisitorFilter.all ||
      _dateFrom != null ||
      _dateTo != null;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _filter = ResidentVisitorFilter.all;
      _dateFrom = null;
      _dateTo = null;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    PopupMenuButton<_VisitorDateFilterAction>(
                      tooltip: 'Filter visitors by date',
                      icon: Icon(
                        Icons.calendar_today_outlined,
                        color: _dateFrom != null || _dateTo != null
                            ? AppColors.primary
                            : AppColors.grey,
                      ),
                      onSelected: (action) {
                        switch (action) {
                          case _VisitorDateFilterAction.from:
                            _pickDate(from: true);
                          case _VisitorDateFilterAction.to:
                            _pickDate(from: false);
                          case _VisitorDateFilterAction.clear:
                            _clearFilters();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: _VisitorDateFilterAction.from,
                          child: Text(_dateLabel('From', _dateFrom)),
                        ),
                        PopupMenuItem(
                          value: _VisitorDateFilterAction.to,
                          child: Text(_dateLabel('To', _dateTo)),
                        ),
                        if (_hasFilters)
                          const PopupMenuItem(
                            value: _VisitorDateFilterAction.clear,
                            child: Text('Clear filters'),
                          ),
                      ],
                    ),
                  ],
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
                for (final filter in ResidentVisitorFilter.values)
                  _filterChip(filter),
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
                  onCall: visitor.phone?.trim().isNotEmpty == true
                      ? () => _callVisitor(visitor.phone)
                      : null,
                  onApprove: visitor.requiresApproval
                      ? () => _respondToVisitorRequest(visitor, approve: true)
                      : null,
                  onReject: visitor.requiresApproval
                      ? () => _respondToVisitorRequest(visitor, approve: false)
                      : null,
                  isResponding: _respondingVisitorIds.contains(visitor.id),
                ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(ResidentVisitorFilter filter) {
    final selected = _filter == filter;
    final count = _allVisitors.where((visitor) {
      return switch (filter) {
        ResidentVisitorFilter.all => true,
        ResidentVisitorFilter.pendingApproval => visitor.requiresApproval,
        ResidentVisitorFilter.checkedIn => visitor.status == 'CHECKED_IN',
        ResidentVisitorFilter.checkedOut => visitor.status == 'CHECKED_OUT',
        ResidentVisitorFilter.preApproved =>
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
        ResidentVisitorFilter.all => 'All Visitors',
        ResidentVisitorFilter.pendingApproval => 'Pending Approval',
        ResidentVisitorFilter.checkedIn => 'Current In',
        ResidentVisitorFilter.checkedOut => 'Current Out',
        ResidentVisitorFilter.preApproved => 'Pre-Approved Visitors',
      };

  String _filterLabel(ResidentVisitorFilter filter) => switch (filter) {
        ResidentVisitorFilter.all => 'All',
        ResidentVisitorFilter.pendingApproval => 'Pending',
        ResidentVisitorFilter.checkedIn => 'Current In',
        ResidentVisitorFilter.checkedOut => 'Current Out',
        ResidentVisitorFilter.preApproved => 'Pre-Approved',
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
    required this.idProof,
    required this.photoUrl,
    required this.status,
    required this.approvalStatus,
    required this.sortDate,
    required this.checkedOutAt,
    required this.requiresApproval,
    this.expectedVisitor,
  });

  final String id;
  final String name;
  final String? phone;
  final String type;
  final String? vehicleNumber;
  final String? note;
  final String? idProof;
  final String? photoUrl;
  final String status;
  final String? approvalStatus;
  final DateTime? sortDate;
  final DateTime? checkedOutAt;
  final ResidentExpectedVisitor? expectedVisitor;
  final bool requiresApproval;

  factory _VisitorListItem.fromLog(ResidentVisitorLog visitor) {
    final purpose = visitor.purpose?.trim();
    final displayPurpose = purpose != null && purpose.isNotEmpty
        ? purpose
        : visitor.entryReasonName ?? 'Visit';
    return _VisitorListItem(
      id: visitor.id,
      name: visitor.name,
      phone: visitor.mobileNumber,
      type: [
        displayPurpose,
        if (visitor.subPurpose?.isNotEmpty == true) visitor.subPurpose!,
      ].join(' · '),
      vehicleNumber: visitor.vehicleNumber,
      note: visitor.note,
      idProof: visitor.idProof,
      photoUrl: visitor.photoUrl,
      status: visitor.status,
      approvalStatus: visitor.approvalStatus,
      sortDate: visitor.checkedInAt ?? visitor.checkedOutAt,
      checkedOutAt: visitor.checkedOutAt,
      requiresApproval: visitor.requiresResidentApproval,
    );
  }

  factory _VisitorListItem.fromExpected(ResidentExpectedVisitor visitor) {
    final expectedDate = visitor.expectedDate;
    final timeParts = visitor.expectedTime?.split(':') ?? const [];
    final hour = timeParts.isEmpty ? 0 : int.tryParse(timeParts[0]) ?? 0;
    final minute = timeParts.length < 2 ? 0 : int.tryParse(timeParts[1]) ?? 0;
    return _VisitorListItem(
      id: visitor.id,
      name: visitor.expectedName,
      phone: visitor.phone,
      type: [
        visitor.visitorType ?? 'Visitor',
        if (visitor.subPurpose?.isNotEmpty == true) visitor.subPurpose!,
      ].join(' · '),
      vehicleNumber: visitor.vehicleNumber,
      note: visitor.notes,
      idProof: null,
      photoUrl: null,
      status: visitor.status,
      approvalStatus: null,
      sortDate: DateTime(
        expectedDate.year,
        expectedDate.month,
        expectedDate.day,
        hour,
        minute,
      ),
      checkedOutAt: null,
      expectedVisitor: visitor,
      requiresApproval: false,
    );
  }
}

class _VisitorCard extends StatelessWidget {
  const _VisitorCard({
    required this.visitor,
    required this.onTap,
    required this.onCall,
    required this.onApprove,
    required this.onReject,
    required this.isResponding,
  });

  final _VisitorListItem visitor;
  final VoidCallback onTap;
  final VoidCallback? onCall;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final bool isResponding;

  @override
  Widget build(BuildContext context) {
    final status =
        visitor.requiresApproval ? 'PENDING_APPROVAL' : visitor.status;
    final (label, foreground, background) = _statusColors(status);
    final checkedOut = visitor.checkedOutAt;
    final photoUrl = visitor.photoUrl?.trim();
    const avatarFallback = Icon(
      Icons.person_outline_rounded,
      color: AppColors.primary,
    );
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
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: AppColors.primaryTint,
                    child: photoUrl == null || photoUrl.isEmpty
                        ? avatarFallback
                        : ClipOval(
                            child: Image.network(
                              photoUrl,
                              width: 42,
                              height: 42,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) =>
                                  progress == null ? child : avatarFallback,
                              errorBuilder: (context, error, stackTrace) =>
                                  avatarFallback,
                            ),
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
                        if (visitor.phone?.trim().isNotEmpty == true)
                          InkWell(
                            onTap: onCall,
                            borderRadius: BorderRadius.circular(4),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1),
                              child: Text(
                                visitor.phone!.trim(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          )
                        else
                          const Text(
                            'Phone not provided',
                            style: TextStyle(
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
                    text: visitor.sortDate == null
                        ? 'Date unavailable'
                        : _formatDateTime(visitor.sortDate!),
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
              if (visitor.requiresApproval) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isResponding ? null : onReject,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: isResponding ? null : onApprove,
                        child: isResponding
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Approve'),
                      ),
                    ),
                  ],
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
      case 'PENDING':
      case 'PENDING_APPROVAL':
        return ('Pending Approval', AppColors.iconAmber, AppColors.amberTint);
      case 'PRE_APPROVED':
        return ('Pre-Approved', AppColors.iconBlue, AppColors.blueTint);
      case 'EXPECTED':
        return ('Expected', AppColors.iconAmber, AppColors.amberTint);
      case 'CANCELLED':
        return ('Cancelled', AppColors.iconSlate, AppColors.slateTint);
      case 'APPROVED':
        return ('Approved', AppColors.iconGreen, AppColors.greenTint);
      case 'REJECTED':
        return ('Rejected', AppColors.iconSlate, AppColors.slateTint);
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

class _VisitorDetailRow extends StatelessWidget {
  const _VisitorDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 105,
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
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
