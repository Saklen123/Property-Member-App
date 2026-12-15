import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/staff_manager_repository.dart';

enum ResidentStaffStatusFilter { all, active, inactive }

class ResidentStaffManagerPage extends StatefulWidget {
  const ResidentStaffManagerPage({
    super.key,
    this.initialStatusFilter = ResidentStaffStatusFilter.all,
  });

  final ResidentStaffStatusFilter initialStatusFilter;

  @override
  State<ResidentStaffManagerPage> createState() =>
      _ResidentStaffManagerPageState();
}

class _ResidentStaffManagerPageState extends State<ResidentStaffManagerPage> {
  final StaffManagerRepository _repository = StaffManagerRepository();
  final TextEditingController _searchController = TextEditingController();
  List<ResidentStaffMember> _staff = const [];
  String? _designation;
  late ResidentStaffStatusFilter _statusFilter;
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter;
    _loadStaff();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStaff() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final staff = await _repository.loadMyStaff();
      if (!mounted) return;
      setState(() {
        _staff = staff
            .where((member) => member.category == 'RESIDENT_STAFF')
            .toList(growable: false);
        _isLoading = false;
      });
    } on StaffManagerException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  List<ResidentStaffMember> get _filteredStaff {
    final query = _searchController.text.trim().toLowerCase();
    return _staff.where((member) {
      if (_statusFilter == ResidentStaffStatusFilter.active &&
          member.status != 'ACTIVE') {
        return false;
      }
      if (_statusFilter == ResidentStaffStatusFilter.inactive &&
          member.status == 'ACTIVE') {
        return false;
      }
      if (_designation != null && member.designation != _designation) {
        return false;
      }
      final assignedDate = DateTime.tryParse(member.startDate);
      if (_fromDate != null &&
          (assignedDate == null || assignedDate.isBefore(_day(_fromDate!)))) {
        return false;
      }
      if (_toDate != null &&
          (assignedDate == null ||
              assignedDate.isAfter(_day(_toDate!)
                  .add(const Duration(days: 1))
                  .subtract(const Duration(microseconds: 1))))) {
        return false;
      }
      if (query.isEmpty) return true;

      final searchable = <String>[
        member.name,
        member.designation ?? '',
        member.phone ?? '',
        member.code,
        member.department ?? '',
        ...member.shiftNames,
        ...member.unitNumbers,
        member.unitNumber ?? '',
        member.unitBlockName ?? '',
        member.status,
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList(growable: false);
  }

  List<String> get _designations => _staff
      .map((member) => member.designation?.trim() ?? '')
      .where((designation) => designation.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  bool get _hasFilters =>
      _searchController.text.isNotEmpty ||
      _designation != null ||
      _statusFilter != ResidentStaffStatusFilter.all ||
      _fromDate != null ||
      _toDate != null;

  String get _dateFilterTooltip {
    if (_fromDate != null && _toDate != null) {
      return 'Assigned: ${_formatDate(_fromDate)} – ${_formatDate(_toDate)}';
    }
    if (_fromDate != null) return 'Assigned from ${_formatDate(_fromDate)}';
    if (_toDate != null) return 'Assigned through ${_formatDate(_toDate)}';
    return 'Filter by assigned date';
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _designation = null;
      _statusFilter = ResidentStaffStatusFilter.all;
      _fromDate = null;
      _toDate = null;
    });
  }

  Future<void> _chooseDateRange() async {
    final initialRange =
        _fromDate != null && _toDate != null && !_toDate!.isBefore(_fromDate!)
            ? DateTimeRange(start: _fromDate!, end: _toDate!)
            : null;
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: initialRange,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Filter by assigned date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _fromDate = _day(picked.start);
      _toDate = _day(picked.end);
    });
  }

  Future<void> _callStaffMember(String? phone) async {
    final number = phone?.trim();
    if (number == null || number.isEmpty) return;
    try {
      final opened = await launchUrl(
        Uri(scheme: 'tel', path: number),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showMessage('Could not open the phone dialer.');
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not open the phone dialer: ${error.message}');
      }
    }
  }

  Future<void> _exportCsv() async {
    final rows = _filteredStaff;
    if (rows.isEmpty) {
      _showMessage('There are no staff records to export.');
      return;
    }
    final csv = StringBuffer()
      ..writeln(
        'Name,Code,Designation,Department,Phone,Status,Assigned Date,Units,Shifts',
      );
    for (final member in rows) {
      csv.writeln([
        member.name,
        member.code,
        member.designation ?? '',
        member.department ?? '',
        member.phone ?? '',
        _statusLabel(member.status),
        member.startDate,
        member.unitNumbers.isEmpty
            ? member.unitLabel
            : member.unitNumbers.join('; '),
        member.shiftNames.join('; '),
      ].map(_csvCell).join(','));
    }

    try {
      final savedUri = await FilePicker.saveFile(
        fileName: 'resident-staff-manager.csv',
        bytes: utf8.encode('\uFEFF$csv'),
        mimeType: 'text/csv',
      );
      if (!mounted || savedUri == null) return;
      _showMessage('Staff list exported.');
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not export staff list: ${error.message}');
      }
    }
  }

  Future<void> _printStaff() async {
    final rows = _filteredStaff;
    if (rows.isEmpty) {
      _showMessage('There are no staff records to print.');
      return;
    }
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          pw.Text(
            'Resident Staff Manager',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#0A1E45'),
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text('${rows.length} staff member${rows.length == 1 ? '' : 's'}'),
          pw.SizedBox(height: 18),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Name',
              'Code',
              'Designation',
              'Department',
              'Phone',
              'Status',
              'Assigned',
              'Units',
              'Shifts',
            ],
            data: rows
                .map(
                  (member) => [
                    member.name,
                    member.code,
                    member.designation ?? '—',
                    member.department ?? '—',
                    member.phone ?? '—',
                    _statusLabel(member.status),
                    _formatDate(DateTime.tryParse(member.startDate)),
                    member.unitNumbers.isEmpty
                        ? member.unitLabel
                        : member.unitNumbers.join(', '),
                    member.shiftNames.join(', '),
                  ],
                )
                .toList(growable: false),
            headerStyle: const pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration:
                const pw.BoxDecoration(color: PdfColor.fromInt(0xFF0A1E45)),
            cellStyle: const pw.TextStyle(fontSize: 7),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 5,
              vertical: 6,
            ),
            border: pw.TableBorder.all(
              color: PdfColor.fromHex('#E2E8F0'),
              width: 0.5,
            ),
          ),
        ],
      ),
    );
    try {
      await Printing.layoutPdf(
        onLayout: (_) async => document.save(),
        name: 'resident-staff-manager.pdf',
      );
    } on PlatformException catch (error) {
      if (mounted) _showMessage('Could not print staff list: ${error.message}');
    }
  }

  String _csvCell(String value) => '"${value.replaceAll('"', '""')}"';

  String _statusLabel(String status) => switch (status) {
        'ACTIVE' => 'Active',
        'TEMPORARY' => 'Temporary',
        'RETIRED' => 'Retired',
        'BLACKLISTED' => 'Blacklisted',
        _ => status,
      };

  Color _statusColor(String status) => switch (status) {
        'ACTIVE' => AppColors.success,
        'TEMPORARY' => AppColors.iconAmber,
        'RETIRED' => AppColors.grey,
        'BLACKLISTED' => AppColors.error,
        _ => AppColors.grey,
      };

  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final staff = _filteredStaff;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Staff Manager'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _loadStaff)
              : RefreshIndicator(
                  onRefresh: _loadStaff,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      _filters(),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Staff members (${staff.length})',
                              style: const TextStyle(
                                color: AppColors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (_hasFilters)
                            TextButton(
                              onPressed: _clearFilters,
                              child: const Text('Clear filters'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (staff.isEmpty)
                        const _EmptyState()
                      else
                        ...staff.map(
                          (member) => _StaffCard(
                            member: member,
                            statusLabel: _statusLabel(member.status),
                            statusColor: _statusColor(member.status),
                            assignedDate: _formatDate(
                              DateTime.tryParse(member.startDate),
                            ),
                            onPhoneTap: member.phone?.trim().isNotEmpty == true
                                ? () => _callStaffMember(member.phone)
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _filters() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search name, phone, code, unit, shift...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: _dateFilterTooltip,
                    onPressed: _chooseDateRange,
                    color: _fromDate == null && _toDate == null
                        ? AppColors.grey
                        : AppColors.primary,
                    icon: const Icon(Icons.filter_list_rounded),
                  ),
                  if (_fromDate != null || _toDate != null)
                    IconButton(
                      tooltip: 'Clear date filter',
                      onPressed: () => setState(() {
                        _fromDate = null;
                        _toDate = null;
                      }),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _designation,
            isExpanded: true,
            decoration: _filterDecoration('Designation'),
            hint: const Text('All designations'),
            items: _designations
                .map(
                  (designation) => DropdownMenuItem(
                    value: designation,
                    child: Text(designation),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) => setState(() => _designation = value),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<ResidentStaffStatusFilter>(
            initialValue: _statusFilter,
            isExpanded: true,
            decoration: _filterDecoration('Status'),
            items: ResidentStaffStatusFilter.values
                .map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Text(_statusFilterLabel(status)),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) {
              if (value != null) setState(() => _statusFilter = value);
            },
          ),
        ],
      ),
    );
  }

  String _statusFilterLabel(ResidentStaffStatusFilter status) =>
      switch (status) {
        ResidentStaffStatusFilter.all => 'All statuses',
        ResidentStaffStatusFilter.active => 'Active',
        ResidentStaffStatusFilter.inactive => 'Inactive',
      };

  InputDecoration _filterDecoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      );
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.member,
    required this.statusLabel,
    required this.statusColor,
    required this.assignedDate,
    this.onPhoneTap,
  });

  final ResidentStaffMember member;
  final String statusLabel;
  final Color statusColor;
  final String assignedDate;
  final VoidCallback? onPhoneTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.primaryTint,
                child: Text(
                  member.name.trim().isEmpty
                      ? '?'
                      : member.name.trim().characters.first.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      member.designation?.isNotEmpty == true
                          ? member.designation!
                          : 'Staff member',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: [
              _InfoLine(
                icon: Icons.badge_outlined,
                text: 'Code: ${member.code}',
              ),
              if (member.department?.isNotEmpty == true)
                _InfoLine(
                  icon: Icons.apartment_outlined,
                  text: member.department!,
                ),
              if (member.phone?.isNotEmpty == true)
                _InfoLine(
                  icon: Icons.phone_outlined,
                  text: member.phone!,
                  onTap: onPhoneTap,
                ),
              _InfoLine(
                icon: Icons.home_outlined,
                text: member.unitNumbers.isEmpty
                    ? member.unitLabel
                    : member.unitNumbers.join(', '),
              ),
              _InfoLine(
                icon: Icons.event_outlined,
                text: 'Assigned $assignedDate',
              ),
              if (member.shiftNames.isNotEmpty)
                _InfoLine(
                  icon: Icons.schedule_outlined,
                  text: member.shiftNames.join(', '),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: onTap == null ? AppColors.grey : AppColors.primary,
          size: 15,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: onTap == null ? AppColors.grey : AppColors.primary,
              fontSize: 11.5,
              decoration: onTap == null ? null : TextDecoration.underline,
            ),
          ),
        ),
      ],
    );

    if (onTap == null) return content;
    return Semantics(
      button: true,
      label: 'Call $text',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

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
              Icons.cloud_off_outlined,
              color: AppColors.grey,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 28),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.groups_outlined, size: 44, color: AppColors.grey),
          SizedBox(height: 12),
          Text(
            'No staff members found',
            style: TextStyle(
              color: AppColors.black,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Try changing your search or filters.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
