import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../../units_users/data/units_users_models.dart';
import '../../data/society_admin_staff_manager_repository.dart';
import '../../data/staff_manager_models.dart';

class SocietyAdminStaffManagerPage extends StatefulWidget {
  const SocietyAdminStaffManagerPage({
    super.key,
    this.repository,
  });

  final SocietyAdminStaffManagerRepository? repository;

  @override
  State<SocietyAdminStaffManagerPage> createState() =>
      _SocietyAdminStaffManagerPageState();
}

class _SocietyAdminStaffManagerPageState
    extends State<SocietyAdminStaffManagerPage> {
  late final SocietyAdminStaffManagerRepository _repository;
  final _searchController = TextEditingController();

  SocietyAdminStaffCategory _category = SocietyAdminStaffCategory.siteStaff;
  SocietyAdminStaffStatus _status = SocietyAdminStaffStatus.active;
  List<SocietyAdminStaffMember> _members = const [];
  List<SocietyAdminUnit> _units = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminStaffManagerRepository();
    _load();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Future.wait<Object>([
        _repository.loadMembers(_category),
        _repository.loadUnits(),
      ]);
      if (!mounted) return;
      setState(() {
        _members = result[0] as List<SocietyAdminStaffMember>;
        _units = result[1] as List<SocietyAdminUnit>;
        _loading = false;
      });
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    await _load();
  }

  Future<void> _openForm({SocietyAdminStaffMember? member}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StaffMemberFormPage(
          repository: _repository,
          units: _units,
          category: member?.category ?? _category,
          member: member,
        ),
      ),
    );
    if (result == true && mounted) await _load();
  }

  Future<void> _showDetails(SocietyAdminStaffMember member) async {
    final edit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(member.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DetailLine(label: 'Staff ID', value: member.code),
              _DetailLine(label: 'Status', value: member.status.label),
              _DetailLine(
                label: 'Category',
                value: member.category.label,
              ),
              _DetailLine(
                label: 'Designation',
                value: _value(member.designation),
              ),
              if (member.category == SocietyAdminStaffCategory.siteStaff)
                _DetailLine(
                  label: 'Department',
                  value: _value(member.department),
                ),
              _DetailLine(label: 'Phone', value: _value(member.phone)),
              _DetailLine(label: 'Email', value: _value(member.email)),
              _DetailLine(
                label: 'Date of birth',
                value: _displayDate(member.dateOfBirth),
              ),
              _DetailLine(
                label: 'Employment',
                value: member.employmentType == 'TEMPORARY'
                    ? 'Temporary'
                    : 'Permanent',
              ),
              _DetailLine(
                label: 'Start date',
                value: _displayDate(member.startDate),
              ),
              if (member.exitDate != null)
                _DetailLine(
                  label: 'End date',
                  value: _displayDate(member.exitDate),
                ),
              if (member.category == SocietyAdminStaffCategory.residentStaff)
                _DetailLine(
                  label: 'Unit',
                  value: _unitLabels(member),
                ),
              _DetailLine(
                label: 'Emergency contact',
                value: _value(member.emergencyContactName),
              ),
              _DetailLine(
                label: 'Emergency phone',
                value: _value(member.emergencyContactPhone),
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
            child: const Text('Edit staff'),
          ),
        ],
      ),
    );
    if (edit == true && mounted) await _openForm(member: member);
  }

  List<SocietyAdminStaffMember> get _filteredMembers {
    final query = _searchController.text.trim().toLowerCase();
    return _members.where((member) {
      if (member.status != _status) return false;
      if (query.isEmpty) return true;
      return [
        member.name,
        member.code,
        member.designation,
        member.department,
        member.phone,
        member.email,
        _unitLabels(member),
      ].whereType<String>().any(
            (value) => value.toLowerCase().contains(query),
          );
    }).toList(growable: false);
  }

  int _countFor(SocietyAdminStaffStatus status) =>
      _members.where((member) => member.status == status).length;

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredMembers;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Staff Manager'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Staff'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? _StaffManagerError(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    children: [
                      SegmentedButton<SocietyAdminStaffCategory>(
                        segments: const [
                          ButtonSegment(
                            value: SocietyAdminStaffCategory.siteStaff,
                            label: Text('Site Staff'),
                            icon: Icon(Icons.apartment_rounded),
                          ),
                          ButtonSegment(
                            value: SocietyAdminStaffCategory.residentStaff,
                            label: Text('Resident Staff'),
                            icon: Icon(Icons.home_work_outlined),
                          ),
                        ],
                        selected: {_category},
                        onSelectionChanged: (selected) {
                          setState(() {
                            _category = selected.first;
                            _status = SocietyAdminStaffStatus.active;
                            _searchController.clear();
                          });
                          _load();
                        },
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search name, ID, role, phone or unit',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: AppColors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.lightGrey),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.lightGrey),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final status
                                in SocietyAdminStaffStatus.values) ...[
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(
                                    '${status.label} (${_countFor(status)})',
                                  ),
                                  selected: _status == status,
                                  onSelected: (_) =>
                                      setState(() => _status = status),
                                  selectedColor: AppColors.primaryTint,
                                  labelStyle: TextStyle(
                                    color: _status == status
                                        ? AppColors.primary
                                        : AppColors.grey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${filtered.length} ${_category.label.toLowerCase()}',
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (filtered.isEmpty)
                        _StaffManagerEmpty(
                          category: _category,
                          status: _status,
                          hasSearch: _searchController.text.trim().isNotEmpty,
                        )
                      else
                        for (final member in filtered)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _StaffMemberCard(
                              member: member,
                              onTap: () => _showDetails(member),
                              onEdit: () => _openForm(member: member),
                            ),
                          ),
                    ],
                  ),
                ),
    );
  }
}

class StaffMemberFormPage extends StatefulWidget {
  const StaffMemberFormPage({
    super.key,
    required this.repository,
    required this.units,
    required this.category,
    this.member,
  });

  final SocietyAdminStaffManagerRepository repository;
  final List<SocietyAdminUnit> units;
  final SocietyAdminStaffCategory category;
  final SocietyAdminStaffMember? member;

  @override
  State<StaffMemberFormPage> createState() => _StaffMemberFormPageState();
}

class _StaffMemberFormPageState extends State<StaffMemberFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _designationController;
  late final TextEditingController _departmentController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _emergencyNameController;
  late final TextEditingController _emergencyPhoneController;
  late final TextEditingController _emergencyAddressController;

  late String _dateOfBirth;
  late String _startDate;
  late String _exitDate;
  late String _employmentType;
  late String _gender;
  late List<String> _unitIds;
  bool _saving = false;
  String? _error;

  SocietyAdminStaffMember? get _member => widget.member;

  @override
  void initState() {
    super.initState();
    final member = _member;
    _nameController = TextEditingController(text: member?.name ?? '');
    _designationController =
        TextEditingController(text: member?.designation ?? '');
    _departmentController =
        TextEditingController(text: member?.department ?? '');
    _phoneController = TextEditingController(text: member?.phone ?? '');
    _emailController = TextEditingController(text: member?.email ?? '');
    _addressController = TextEditingController(text: member?.address ?? '');
    _emergencyNameController =
        TextEditingController(text: member?.emergencyContactName ?? '');
    _emergencyPhoneController =
        TextEditingController(text: member?.emergencyContactPhone ?? '');
    _emergencyAddressController =
        TextEditingController(text: member?.emergencyContactAddress ?? '');
    _dateOfBirth = member?.dateOfBirth ?? '';
    _startDate = member?.startDate ?? '';
    _exitDate = member?.exitDate ?? '';
    _employmentType = member?.employmentType ?? 'PERMANENT';
    _gender = member?.gender ?? '';
    _unitIds = member == null
        ? []
        : member.unitIds.isNotEmpty
            ? List.of(member.unitIds)
            : member.unitId == null
                ? []
                : [member.unitId!];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    _emergencyAddressController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    String current,
    ValueChanged<String> onSelected,
  ) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(current) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year + 20),
    );
    if (picked == null || !mounted) return;
    onSelected(
      '${picked.year.toString().padLeft(4, '0')}-'
      '${picked.month.toString().padLeft(2, '0')}-'
      '${picked.day.toString().padLeft(2, '0')}',
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final isResident =
        widget.category == SocietyAdminStaffCategory.residentStaff;
    final isTemporary = _employmentType == 'TEMPORARY';
    final values = <String, Object?>{
      'name': _nameController.text.trim(),
      'dateOfBirth': _dateOfBirth,
      'gender': _gender.isEmpty ? null : _gender,
      'designation': _designationController.text.trim(),
      'department': isResident ? null : _optional(_departmentController.text),
      'phone': _phoneController.text.trim(),
      'email': _optional(_emailController.text),
      'address': _optional(_addressController.text),
      'employmentType': _employmentType,
      'startDate': _startDate,
      'exitDate': isTemporary ? _exitDate : null,
      'emergencyContactName': _optional(_emergencyNameController.text),
      'emergencyContactPhone': _optional(_emergencyPhoneController.text),
      'emergencyContactAddress': _optional(_emergencyAddressController.text),
      'category': widget.category.apiValue,
      if (isResident && _unitIds.isNotEmpty) 'unitId': _unitIds.first,
      if (isResident) 'unitIds': _unitIds,
    };

    try {
      await widget.repository.saveMember(id: _member?.id, values: values);
      if (mounted) Navigator.of(context).pop(true);
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    }
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final isResident =
        widget.category == SocietyAdminStaffCategory.residentStaff;
    final availableUnits = widget.units;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
            member == null ? 'Add ${widget.category.label}' : 'Edit Staff'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name *'),
              validator: (value) => _validateRequired(value, 'Name'),
            ),
            const SizedBox(height: 12),
            _DateFormField(
              label: 'Date of birth *',
              value: _dateOfBirth,
              onTap: () => _pickDate(
                _dateOfBirth,
                (value) => setState(() => _dateOfBirth = value),
              ),
              validator: () =>
                  _dateOfBirth.isEmpty ? 'Date of birth is required.' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _gender.isEmpty ? null : _gender,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: const [
                DropdownMenuItem(value: 'MALE', child: Text('Male')),
                DropdownMenuItem(value: 'FEMALE', child: Text('Female')),
                DropdownMenuItem(value: 'OTHER', child: Text('Other')),
              ],
              onChanged: (value) => setState(() => _gender = value ?? ''),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _designationController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Designation *',
                hintText: 'e.g. Driver, Security, Housekeeping',
              ),
              validator: (value) => _validateRequired(value, 'Designation'),
            ),
            if (!isResident) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _departmentController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Department',
                  hintText: 'e.g. Security, Maintenance',
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Mobile number *'),
              validator: (value) => _validateRequired(value, 'Mobile number'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              initialValue: _employmentType,
              decoration: const InputDecoration(labelText: 'Employment type'),
              items: const [
                DropdownMenuItem(
                  value: 'PERMANENT',
                  child: Text('Permanent'),
                ),
                DropdownMenuItem(
                  value: 'TEMPORARY',
                  child: Text('Temporary'),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _employmentType = value ?? 'PERMANENT'),
            ),
            const SizedBox(height: 12),
            _DateFormField(
              label: 'Start date *',
              value: _startDate,
              onTap: () => _pickDate(
                _startDate,
                (value) => setState(() => _startDate = value),
              ),
              validator: () =>
                  _startDate.isEmpty ? 'Start date is required.' : null,
            ),
            if (_employmentType == 'TEMPORARY') ...[
              const SizedBox(height: 12),
              _DateFormField(
                label: 'End date *',
                value: _exitDate,
                onTap: () => _pickDate(
                  _exitDate,
                  (value) => setState(() => _exitDate = value),
                ),
                validator: () =>
                    _exitDate.isEmpty ? 'End date is required.' : null,
              ),
            ],
            if (isResident) ...[
              const SizedBox(height: 12),
              FormField<List<String>>(
                validator: (_) => _unitIds.isEmpty
                    ? 'Select at least one unit for this resident staff.'
                    : null,
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Units *',
                        errorText: field.errorText,
                        border: const OutlineInputBorder(),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_unitIds.isNotEmpty) ...[
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                for (final id in _unitIds)
                                  InputChip(
                                    label: Text(
                                      _unitLabel(id, availableUnits),
                                    ),
                                    onDeleted: () {
                                      setState(() => _unitIds.remove(id));
                                      field.didChange(_unitIds);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                          ],
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              'staff-unit-selector-${_unitIds.join('|')}',
                            ),
                            initialValue: null,
                            hint: const Text('Select a unit to add'),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            items: [
                              for (final unit in availableUnits)
                                if (!_unitIds.contains(unit.id))
                                  DropdownMenuItem(
                                    value: unit.id,
                                    child: Text(unit.label),
                                  ),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => _unitIds.add(value));
                              field.didChange(_unitIds);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (availableUnits.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Add a unit before registering Resident Staff.',
                    style: TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ),
            ],
            const SizedBox(height: 20),
            const Text(
              'Emergency contact',
              style: TextStyle(
                color: AppColors.black,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _emergencyNameController,
              decoration: const InputDecoration(labelText: 'Contact name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emergencyPhoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Contact phone'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emergencyAddressController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Contact address'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(
                _saving
                    ? 'Saving…'
                    : member == null
                        ? 'Add staff'
                        : 'Save changes',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateFormField extends StatelessWidget {
  const _DateFormField({
    required this.label,
    required this.value,
    required this.onTap,
    this.validator,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final String? Function()? validator;

  @override
  Widget build(BuildContext context) => TextFormField(
        key: ValueKey('$label:$value'),
        readOnly: true,
        onTap: onTap,
        initialValue: _displayDate(value),
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        validator: (_) => validator?.call(),
      );
}

class _StaffMemberCard extends StatelessWidget {
  const _StaffMemberCard({
    required this.member,
    required this.onTap,
    required this.onEdit,
  });

  final SocietyAdminStaffMember member;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final color = switch (member.status) {
      SocietyAdminStaffStatus.active => Colors.green,
      SocietyAdminStaffStatus.temporary => Colors.orange,
      SocietyAdminStaffStatus.retired => AppColors.grey,
      SocietyAdminStaffStatus.blacklisted => AppColors.error,
    };

    return Card(
      color: AppColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.only(left: 14, right: 4),
        leading: CircleAvatar(
          backgroundColor: AppColors.primaryTint,
          child: Text(
            member.name.isEmpty ? '?' : member.name[0].toUpperCase(),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(
          member.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            [
              member.code,
              if (member.designation?.isNotEmpty == true) member.designation!,
              if (member.phone?.isNotEmpty == true) member.phone!,
              if (member.category == SocietyAdminStaffCategory.residentStaff)
                _unitLabels(member),
            ].where((value) => value.isNotEmpty).join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                member.status.label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Edit ${member.name}',
              onPressed: onEdit,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 40, height: 40),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
          ],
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
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 116,
              child: Text(
                label,
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(color: AppColors.black, fontSize: 13),
              ),
            ),
          ],
        ),
      );
}

class _StaffManagerEmpty extends StatelessWidget {
  const _StaffManagerEmpty({
    required this.category,
    required this.status,
    required this.hasSearch,
  });

  final SocietyAdminStaffCategory category;
  final SocietyAdminStaffStatus status;
  final bool hasSearch;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 44),
        child: Column(
          children: [
            Icon(
              Icons.people_outline_rounded,
              color: AppColors.grey.withValues(alpha: 0.7),
              size: 38,
            ),
            const SizedBox(height: 10),
            Text(
              hasSearch
                  ? 'No staff match this search.'
                  : 'No ${status.label.toLowerCase()} ${category.label.toLowerCase()} yet.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey),
            ),
          ],
        ),
      );
}

class _StaffManagerError extends StatelessWidget {
  const _StaffManagerError({
    required this.message,
    required this.onRetry,
  });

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

String _value(String? value) =>
    value == null || value.isEmpty ? 'Not set' : value;

String? _optional(String value) => value.trim().isEmpty ? null : value.trim();

String _unitLabel(String id, List<SocietyAdminUnit> units) {
  for (final unit in units) {
    if (unit.id == id) return unit.label;
  }
  return 'Unavailable unit';
}

String _displayDate(String? value) {
  if (value == null || value.isEmpty) return 'Not set';
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _unitLabels(SocietyAdminStaffMember member) {
  final labels = <String>[];
  for (var index = 0; index < member.unitNumbers.length; index++) {
    final number = member.unitNumbers[index];
    final block = index < member.unitBlockNames.length
        ? member.unitBlockNames[index]
        : '';
    labels.add(block.isEmpty ? number : '$block-$number');
  }
  if (labels.isEmpty && member.unitNumber != null) {
    labels.add(
      member.unitBlockName == null
          ? member.unitNumber!
          : '${member.unitBlockName}-${member.unitNumber}',
    );
  }
  return labels.isEmpty ? 'Unit not set' : labels.join(', ');
}
