import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../file_manager/presentation/pages/resident_file_manager_page.dart';
import '../../../unit_details/data/unit_details_models.dart';
import '../../../unit_details/data/unit_details_repository.dart';
import '../../data/resident_move_in_out_models.dart';
import '../../data/resident_move_in_out_repository.dart';

const _moveAccent = AppColors.primary;

class ResidentMoveInOutPage extends StatefulWidget {
  const ResidentMoveInOutPage({super.key});

  @override
  State<ResidentMoveInOutPage> createState() => _ResidentMoveInOutPageState();
}

class _ResidentMoveInOutPageState extends State<ResidentMoveInOutPage> {
  late final ResidentMoveInOutRepository _repository;
  final _searchController = TextEditingController();
  Timer? _searchTimer;
  List<ResidentMoveApplication> _applications = const [];
  String? _error;
  String _requestType = '';
  String _ownerTenant = '';
  String? _fromDate;
  String? _toDate;
  bool _loading = true;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _repository = ResidentMoveInOutRepository();
    _loadApplications();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _repository.close();
    super.dispose();
  }

  Future<void> _loadApplications({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final applications = await _repository.loadApplications(
        search: _searchController.text,
        requestType: _requestType,
        ownerTenant: _ownerTenant,
        fromDate: _fromDate,
        toDate: _toDate,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _applications = applications;
        _loading = false;
        _error = null;
      });
    } on ResidentMoveInOutException catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _openForm([ResidentMoveApplication? application]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ResidentMoveApplicationFormPage(
          application: application,
        ),
      ),
    );
    if (saved == true && mounted) _loadApplications();
  }

  Future<void> _chooseFilterDate({required bool fromDate}) async {
    final currentValue = fromDate ? _fromDate : _toDate;
    final current = DateTime.tryParse(currentValue ?? '') ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => _themedPicker(context, child),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (fromDate) {
        _fromDate = _dateValue(picked);
      } else {
        _toDate = _dateValue(picked);
      }
    });
    _loadApplications();
  }

  void _clearFilters() {
    setState(() {
      _requestType = '';
      _ownerTenant = '';
      _fromDate = null;
      _toDate = null;
      _searchController.clear();
    });
    _loadApplications();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.black,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Move In/Out',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'New move request',
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add_circle_outline_rounded),
            color: _moveAccent,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _moveAccent,
        onRefresh: () => _loadApplications(showLoading: false),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _MoveIntroCard(onCreate: () => _openForm()),
            const SizedBox(height: 14),
            _buildFilters(),
            const SizedBox(height: 14),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 52),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _InlineError(message: _error!, onRetry: _loadApplications)
            else if (_applications.isEmpty)
              const _EmptyMoveApplications()
            else
              ..._applications.map(
                (application) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MoveApplicationCard(
                    application: application,
                    onHistory: () => _showApprovalHistory(context, application),
                    onEdit: application.canResidentEdit
                        ? () => _openForm(application)
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    final hasFilters = _requestType.isNotEmpty ||
        _ownerTenant.isNotEmpty ||
        _fromDate != null ||
        _toDate != null ||
        _searchController.text.trim().isNotEmpty;

    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) {
                _searchTimer?.cancel();
                setState(() {});
                _searchTimer = Timer(
                  const Duration(milliseconds: 350),
                  () => _loadApplications(),
                );
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'Search applicant, mobile, or email',
                isDense: true,
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _filterDropdown(
                    label: 'Request',
                    value: _requestType,
                    items: const [
                      ('', 'All'),
                      ('IN', 'Move-In'),
                      ('OUT', 'Move-Out'),
                    ],
                    onChanged: (value) {
                      setState(() => _requestType = value ?? '');
                      _loadApplications();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _filterDropdown(
                    label: 'Applicant',
                    value: _ownerTenant,
                    items: const [
                      ('', 'All'),
                      ('OWNER', 'Owner'),
                      ('TENANT', 'Tenant'),
                    ],
                    onChanged: (value) {
                      setState(() => _ownerTenant = value ?? '');
                      _loadApplications();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DateFilterChip(
                  label: _fromDate == null
                      ? 'From date'
                      : 'From ${_displayDate(_fromDate!)}',
                  onTap: () => _chooseFilterDate(fromDate: true),
                  onClear: _fromDate == null
                      ? null
                      : () {
                          setState(() => _fromDate = null);
                          _loadApplications();
                        },
                ),
                _DateFilterChip(
                  label: _toDate == null
                      ? 'To date'
                      : 'To ${_displayDate(_toDate!)}',
                  onTap: () => _chooseFilterDate(fromDate: false),
                  onClear: _toDate == null
                      ? null
                      : () {
                          setState(() => _toDate = null);
                          _loadApplications();
                        },
                ),
                if (hasFilters)
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear filters'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown({
    required String label,
    required String value,
    required List<(String, String)> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      ),
      items: [
        for (final item in items)
          DropdownMenuItem(value: item.$1, child: Text(item.$2)),
      ],
      onChanged: onChanged,
    );
  }
}

class _MoveIntroCard extends StatelessWidget {
  const _MoveIntroCard({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryTintStrong),
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.local_shipping_outlined,
              color: _moveAccent,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan a move',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 3),
                Text(
                  'Submit and track move-in or move-out applications for your unit.',
                  style: TextStyle(fontSize: 12, color: AppColors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Create request',
            onPressed: onCreate,
            icon: const Icon(Icons.arrow_forward_rounded),
            color: _moveAccent,
          ),
        ],
      ),
    );
  }
}

class _MoveApplicationCard extends StatelessWidget {
  const _MoveApplicationCard({
    required this.application,
    required this.onHistory,
    required this.onEdit,
  });

  final ResidentMoveApplication application;
  final VoidCallback onHistory;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final isMoveOut = application.requestType == 'OUT';
    final statusColor = _statusColor(application.status);

    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    application.applicantName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _Badge(
                  label: isMoveOut ? 'MOVE-OUT' : 'MOVE-IN',
                  foreground: isMoveOut ? AppColors.error : AppColors.success,
                  background:
                      isMoveOut ? AppColors.redTint : AppColors.greenTint,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _Badge(
                  label: application.approvedStatusLabel,
                  foreground: statusColor,
                  background: statusColor.withValues(alpha: 0.10),
                ),
                _Badge(
                  label: application.ownerOrTenant == 'TENANT'
                      ? 'TENANT'
                      : 'OWNER',
                  foreground: AppColors.primary,
                  background: AppColors.primaryTint,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _InfoLine(
              icon: Icons.home_outlined,
              text: application.unitLabel,
            ),
            const SizedBox(height: 6),
            _InfoLine(
              icon: Icons.calendar_month_outlined,
              text: [
                _displayDate(application.moveInDate),
                if (application.moveTime?.isNotEmpty == true)
                  application.moveTime!,
              ].join(' · '),
            ),
            if (application.applicantPhone?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              _InfoLine(
                icon: Icons.phone_outlined,
                text: application.applicantPhone!,
              ),
            ],
            if (application.rejectionReason?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Text(
                application.rejectionReason!,
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                ),
              ),
            ],
            const Divider(height: 22),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onHistory,
                  icon: const Icon(Icons.timeline_rounded, size: 18),
                  label: const Text('Approval history'),
                ),
                const Spacer(),
                if (onEdit != null)
                  OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _moveAccent,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMoveApplications extends StatelessWidget {
  const _EmptyMoveApplications();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 22),
      child: Column(
        children: [
          Icon(
            Icons.local_shipping_outlined,
            size: 42,
            color: AppColors.grey.withValues(alpha: 0.65),
          ),
          const SizedBox(height: 12),
          const Text(
            'No move applications yet',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your move-in and move-out requests will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.redTint,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(message, style: const TextStyle(color: AppColors.error)),
            const SizedBox(height: 8),
            TextButton.icon(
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

class _DateFilterChip extends StatelessWidget {
  const _DateFilterChip({
    required this.label,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      avatar: const Icon(Icons.calendar_today_outlined, size: 16),
      label: Text(label),
      onPressed: onTap,
      onDeleted: onClear,
      backgroundColor: AppColors.primaryTint,
      side: BorderSide.none,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.grey, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class ResidentMoveApplicationFormPage extends StatefulWidget {
  const ResidentMoveApplicationFormPage({
    super.key,
    this.application,
  });

  final ResidentMoveApplication? application;

  @override
  State<ResidentMoveApplicationFormPage> createState() =>
      _ResidentMoveApplicationFormPageState();
}

class _ResidentMoveApplicationFormPageState
    extends State<ResidentMoveApplicationFormPage> {
  late final ResidentMoveInOutRepository _repository;
  late final UnitDetailsRepository _unitRepository;
  late Future<ResidentUnitDetails> _unitDetailsFuture;
  late final TextEditingController _applicantName;
  late final TextEditingController _applicantEmail;
  late final TextEditingController _applicantPhone;
  late final TextEditingController _moveDate;
  late final TextEditingController _moveTime;
  late final TextEditingController _moverCompany;
  late final TextEditingController _aadhaar;
  late final TextEditingController _pan;
  late final TextEditingController _passport;
  late final TextEditingController _passportExpiry;
  late final TextEditingController _adults;
  late final TextEditingController _children;
  late final TextEditingController _pets;
  late final TextEditingController _specialNeedsDetails;
  late final TextEditingController _emergencyName;
  late final TextEditingController _emergencyPhone;
  late String _applicationType;
  late String _ownerOrTenant;
  String? _applicantMembershipId;
  String? _applicantMembershipType;
  List<ResidentMoveChecklistItem> _checklist = const [];
  final Set<String> _checkedChecklistIds = {};
  int _step = 1;
  bool _loadingChecklist = false;
  bool _submitting = false;
  bool _hasSpecialNeeds = false;
  String? _error;
  String? _checklistError;
  ResidentMoveEligibility? _eligibility;
  bool _loadingEligibility = false;

  bool get _isEditing => widget.application != null;

  @override
  void initState() {
    super.initState();
    _repository = ResidentMoveInOutRepository();
    _unitRepository = UnitDetailsRepository();
    _unitDetailsFuture = _unitRepository.loadMyUnitDetails();
    final application = widget.application;
    _applicationType = application?.applicationType ?? 'MOVE_IN';
    _ownerOrTenant = application?.ownerOrTenant ?? 'OWNER';
    _applicantMembershipId = application?.applicantMembershipId;
    _applicantMembershipType = application?.applicantMembershipType;
    _hasSpecialNeeds = application?.hasSpecialNeeds ?? false;
    _applicantName = TextEditingController(
      text: application?.applicantName ?? '',
    );
    _applicantEmail = TextEditingController(
      text: application?.applicantEmail ?? '',
    );
    _applicantPhone = TextEditingController(
      text: application?.applicantPhone ?? '',
    );
    _moveDate = TextEditingController(
      text: application == null
          ? ''
          : _dateValueFromString(application.moveInDate),
    );
    _moveTime = TextEditingController(text: application?.moveTime ?? '');
    _moverCompany =
        TextEditingController(text: application?.moverCompany ?? '');
    _aadhaar = TextEditingController(text: application?.aadhaarNumber ?? '');
    _pan = TextEditingController(text: application?.panNumber ?? '');
    _passport = TextEditingController(text: application?.passportNumber ?? '');
    _passportExpiry = TextEditingController(
      text: application?.passportExpiry ?? '',
    );
    _adults = TextEditingController(
      text: application == null || application.adultOccupants == 0
          ? ''
          : '${application.adultOccupants}',
    );
    _children = TextEditingController(
      text: application == null || application.childOccupants == 0
          ? ''
          : '${application.childOccupants}',
    );
    _pets = TextEditingController(
      text: application == null || application.petCount == 0
          ? ''
          : '${application.petCount}',
    );
    _specialNeedsDetails = TextEditingController(
      text: application?.specialNeedsDetails ?? '',
    );
    _emergencyName = TextEditingController(
      text: application?.emergencyContactName ?? '',
    );
    _emergencyPhone = TextEditingController(
      text: application?.emergencyContactPhone ?? '',
    );
    _checkedChecklistIds.addAll(
      application?.acknowledgedChecklist.map((item) => item.id) ?? const [],
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkEligibility());
  }

  @override
  void dispose() {
    _repository.close();
    _unitRepository.close();
    _applicantName.dispose();
    _applicantEmail.dispose();
    _applicantPhone.dispose();
    _moveDate.dispose();
    _moveTime.dispose();
    _moverCompany.dispose();
    _aadhaar.dispose();
    _pan.dispose();
    _passport.dispose();
    _passportExpiry.dispose();
    _adults.dispose();
    _children.dispose();
    _pets.dispose();
    _specialNeedsDetails.dispose();
    _emergencyName.dispose();
    _emergencyPhone.dispose();
    super.dispose();
  }

  void _resetChecklist() {
    _checklist = const [];
    _checkedChecklistIds.clear();
    _checklistError = null;
  }

  Future<void> _continueToChecklist() async {
    final eligibility = await _loadEligibility();
    if (!mounted) return;
    if (!eligibility.eligible) {
      setState(() {
        _eligibility = eligibility;
        _error = eligibility.displayMessage;
      });
      return;
    }
    setState(() {
      _loadingChecklist = true;
      _error = null;
      _checklistError = null;
    });
    try {
      final checklist = await _repository.loadChecklist(
        ownerTenant: _ownerOrTenant,
        requestType: _applicationType == 'MOVE_OUT' ? 'OUT' : 'IN',
      );
      if (!mounted) return;
      setState(() {
        _checklist = checklist;
        if (!_isEditing) _checkedChecklistIds.clear();
        _loadingChecklist = false;
        _step = 2;
      });
    } on ResidentMoveInOutException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingChecklist = false;
        _checklistError = error.message;
      });
    }
  }

  Future<void> _checkEligibility() async {
    try {
      final eligibility = await _loadEligibility();
      if (!mounted) return;
      setState(() {
        _eligibility = eligibility;
      });
    } on ResidentMoveInOutException catch (error) {
      if (!mounted) return;
      setState(() {
        _eligibility = null;
        _error = error.message;
      });
    }
  }

  Future<ResidentMoveEligibility> _loadEligibility() async {
    setState(() {
      _loadingEligibility = true;
      _error = null;
    });
    try {
      final eligibility = await _repository.loadEligibility(
        excludeApplicationId: widget.application?.id,
        applicationType: _applicationType,
      );
      if (mounted) {
        setState(() {
          _eligibility = eligibility;
          _loadingEligibility = false;
        });
      }
      return eligibility;
    } catch (_) {
      if (mounted) {
        setState(() => _loadingEligibility = false);
      }
      rethrow;
    }
  }

  void _continueToDetails() {
    if (_checklist.any((item) => !_checkedChecklistIds.contains(item.id))) {
      setState(() {
        _error = 'Please acknowledge all required checklist documents.';
      });
      return;
    }
    setState(() {
      _error = null;
      _step = 3;
    });
  }

  void _selectApplicant(
    ResidentUnitMember? member,
  ) {
    setState(() {
      _applicantMembershipId = member?.membershipId;
      _applicantMembershipType = member?.type;
      if (member != null) {
        _applicantName.text = member.name;
        _applicantEmail.text = member.email;
        _applicantPhone.text = member.phone ?? '';
      } else {
        _applicantName.clear();
        _applicantEmail.clear();
        _applicantPhone.clear();
      }
    });
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final current = DateTime.tryParse(controller.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => _themedPicker(context, child),
    );
    if (picked != null) controller.text = _dateValue(picked);
  }

  Future<void> _pickTime() async {
    final parts = _moveTime.text.split(':');
    final current = TimeOfDay(
      hour: int.tryParse(parts.firstOrNull ?? '') ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: current,
      builder: (context, child) => _themedPicker(context, child),
    );
    if (picked != null) {
      _moveTime.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    final selectedMember = _selectedMemberFromCurrentDetails();
    if (_applicantName.text.trim().isEmpty ||
        (!_isEditing && selectedMember == null)) {
      setState(() => _error = 'Please select an applicant.');
      return;
    }
    if (_moveDate.text.trim().isEmpty) {
      setState(() => _error = 'Please select a move date.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final payload = ResidentMoveApplicationPayload(
      applicationType: _applicationType,
      applicantName: _applicantName.text.trim(),
      ownerOrTenant: _ownerOrTenant,
      applicantMembershipType:
          selectedMember?.type ?? _applicantMembershipType ?? _ownerOrTenant,
      applicantMembershipId: selectedMember?.membershipId,
      applicantEmail: _nullable(_applicantEmail.text),
      applicantPhone: _nullable(_applicantPhone.text),
      moveInDate: _moveDate.text,
      moveTime: _nullable(_moveTime.text),
      moverCompany: _nullable(_moverCompany.text),
      aadhaarNumber: _nullable(_aadhaar.text),
      panNumber: _nullable(_pan.text),
      passportNumber: _nullable(_passport.text),
      passportExpiry: _nullable(_passportExpiry.text),
      adultOccupants: _count(_adults.text),
      childOccupants: _count(_children.text),
      petCount: _count(_pets.text),
      hasSpecialNeeds: _hasSpecialNeeds,
      specialNeedsDetails: _nullable(_specialNeedsDetails.text),
      emergencyContactName: _nullable(_emergencyName.text),
      emergencyContactPhone: _nullable(_emergencyPhone.text),
      acknowledgedChecklist: _checklist
          .where((item) => _checkedChecklistIds.contains(item.id))
          .toList(),
    );
    try {
      if (_isEditing) {
        await _repository.updateApplication(widget.application!.id, payload);
      } else {
        await _repository.createApplication(payload);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ResidentMoveInOutException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.message;
      });
    }
  }

  ResidentUnitMember? _selectedMemberFromCurrentDetails() {
    final details = _unitDetailsFutureValue;
    if (details == null || _applicantMembershipId == null) return null;
    for (final member in [...details.unitMembers, ...details.familyMembers]) {
      if (member.membershipId == _applicantMembershipId) return member;
    }
    return null;
  }

  ResidentUnitDetails? _unitDetailsFutureValue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.black,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _isEditing ? 'Edit move request' : 'New move request',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<ResidentUnitDetails>(
        future: _unitDetailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _InlineError(
              message: snapshot.error is UnitDetailsException
                  ? (snapshot.error! as UnitDetailsException).message
                  : 'Could not load unit members.',
              onRetry: () {
                setState(() {
                  _unitDetailsFuture = _unitRepository.loadMyUnitDetails();
                });
              },
            );
          }
          _unitDetailsFutureValue = snapshot.data;
          final members = [
            ...snapshot.data!.unitMembers,
            ...snapshot.data!.familyMembers,
          ];
          return Column(
            children: [
              _StepHeader(step: _step),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  child: _buildStep(members),
                ),
              ),
              _buildFooter(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStep(List<ResidentUnitMember> members) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          _InlineError(
              message: _error!, onRetry: () => setState(() => _error = null)),
          const SizedBox(height: 12),
        ],
        if (_step == 1) _buildTypeStep(),
        if (_step == 2) _buildChecklistStep(),
        if (_step == 3) _buildDetailsStep(members),
      ],
    );
  }

  Widget _buildTypeStep() {
    return _FormCard(
      title: 'Application type',
      subtitle: 'Choose the move request that you need to submit.',
      child: Column(
        children: [
          if (_loadingEligibility)
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Checking unit eligibility…',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          if (_eligibility != null && !_eligibility!.eligible)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.redTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.block_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _eligibility!.displayMessage,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          _formDropdown(
            label: 'Move request',
            value: _applicationType,
            options: const [
              ('MOVE_IN', 'Move-In'),
              ('MOVE_OUT', 'Move-Out'),
            ],
            onChanged: (value) {
              if (value == null || value == _applicationType) return;
              setState(() {
                _applicationType = value;
                _resetChecklist();
                _eligibility = null;
                _error = null;
              });
              _checkEligibility();
            },
          ),
          const SizedBox(height: 14),
          _formDropdown(
            label: 'Applicant is',
            value: _ownerOrTenant,
            options: const [
              ('OWNER', 'Owner'),
              ('TENANT', 'Tenant'),
            ],
            onChanged: (value) {
              if (value == null || value == _ownerOrTenant) return;
              setState(() {
                _ownerOrTenant = value;
                _resetChecklist();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistStep() {
    return _FormCard(
      title: 'Required checklist',
      subtitle: 'Acknowledge each required document to continue.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.blueTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Upload your documents from My Files, then confirm the checklist below.',
                  style: TextStyle(fontSize: 12),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ResidentFileManagerPage(),
                    ),
                  ),
                  icon: const Icon(Icons.folder_open_outlined, size: 17),
                  label: const Text('Open My Files'),
                  style: TextButton.styleFrom(foregroundColor: _moveAccent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_loadingChecklist)
            const Padding(
              padding: EdgeInsets.all(18),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_checklistError != null)
            Text(
              _checklistError!,
              style: const TextStyle(color: AppColors.error),
            )
          else if (_checklist.isEmpty)
            const Text(
              'No checklist documents are required for this request.',
              style: TextStyle(color: AppColors.grey),
            )
          else
            ..._checklist.map(
              (item) => CheckboxListTile(
                value: _checkedChecklistIds.contains(item.id),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _checkedChecklistIds.add(item.id);
                    } else {
                      _checkedChecklistIds.remove(item.id);
                    }
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: _moveAccent,
                contentPadding: EdgeInsets.zero,
                title: Text(item.label, style: const TextStyle(fontSize: 13)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailsStep(List<ResidentUnitMember> members) {
    final selectedMember = members
        .where((member) => member.membershipId == _applicantMembershipId)
        .firstOrNull;
    final selectedValue = selectedMember?.membershipId ?? '';
    return Column(
      children: [
        _FormCard(
          title: 'Applicant details',
          subtitle: 'Choose a resident from your unit and add move details.',
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedValue,
                isExpanded: true,
                decoration: _inputDecoration('Applicant'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Select applicant'),
                  ),
                  for (final member in members)
                    DropdownMenuItem(
                      value: member.membershipId,
                      child: Text(
                        '${member.name} (${member.relationship})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  final member = members
                      .where((item) => item.membershipId == value)
                      .firstOrNull;
                  _selectApplicant(member);
                },
              ),
              if (members.isEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'No approved unit members were found. Contact your property administrator to update your unit members.',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ],
              if (_isEditing && selectedMember == null) ...[
                const SizedBox(height: 12),
                _textField(
                  label: 'Applicant name',
                  controller: _applicantName,
                ),
              ],
              const SizedBox(height: 12),
              _textField(
                label: 'Email',
                controller: _applicantEmail,
                enabled: selectedMember == null,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _textField(
                label: 'Phone',
                controller: _applicantPhone,
                enabled: selectedMember == null,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              _dateField(
                label: 'Move date',
                controller: _moveDate,
                onTap: () => _pickDate(_moveDate),
              ),
              const SizedBox(height: 12),
              _dateField(
                label: 'Move time',
                controller: _moveTime,
                onTap: _pickTime,
                hint: 'Select time (optional)',
              ),
              const SizedBox(height: 12),
              _textField(
                label: 'Mover company name',
                controller: _moverCompany,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _FormCard(
          title: 'Additional details',
          subtitle:
              'These details help the property team plan and verify the move.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Identity details (optional)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 10),
              _textField(
                label: 'Aadhaar number',
                controller: _aadhaar,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              _textField(label: 'PAN number', controller: _pan),
              const SizedBox(height: 12),
              _textField(label: 'Passport number', controller: _passport),
              const SizedBox(height: 12),
              _dateField(
                label: 'Passport expiry',
                controller: _passportExpiry,
                onTap: () => _pickDate(_passportExpiry),
                hint: 'Select expiry date (optional)',
              ),
              const Divider(height: 28),
              const Text(
                'Number of occupants',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _textField(
                      label: 'Adults',
                      controller: _adults,
                      keyboardType: TextInputType.number,
                      digitsOnly: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _textField(
                      label: 'Children',
                      controller: _children,
                      keyboardType: TextInputType.number,
                      digitsOnly: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _textField(
                      label: 'Pets',
                      controller: _pets,
                      keyboardType: TextInputType.number,
                      digitsOnly: true,
                    ),
                  ),
                ],
              ),
              const Divider(height: 28),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: _moveAccent,
                title: const Text(
                  'Occupants with special needs',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                value: _hasSpecialNeeds,
                onChanged: (value) => setState(() => _hasSpecialNeeds = value),
              ),
              _textField(
                label: 'Special needs details',
                controller: _specialNeedsDetails,
                hint: 'Enter NA if none',
              ),
              const Divider(height: 28),
              const Text(
                'Emergency contact (optional)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 10),
              _textField(
                label: 'Contact name',
                controller: _emergencyName,
              ),
              const SizedBox(height: 12),
              _textField(
                label: 'Contact phone',
                controller: _emergencyPhone,
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.lightGrey)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_step > 1)
              OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                          _step--;
                          _error = null;
                        }),
                child: const Text('Back'),
              )
            else
              TextButton(
                onPressed: _submitting ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _moveAccent),
              onPressed: _submitting
                  ? null
                  : switch (_step) {
                      1 => _loadingEligibility ||
                              _eligibility?.eligible == false ||
                              _loadingChecklist
                          ? null
                          : _continueToChecklist,
                      2 => _checklistError != null
                          ? _continueToChecklist
                          : _continueToDetails,
                      _ => _submit,
                    },
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_step == 3
                      ? (_isEditing ? 'Save changes' : 'Submit request')
                      : _step == 2 && _checklistError != null
                          ? 'Retry checklist'
                          : 'Continue'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formDropdown({
    required String label,
    required String value,
    required List<(String, String)> options,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: _inputDecoration(label),
      items: [
        for (final option in options)
          DropdownMenuItem(value: option.$1, child: Text(option.$2)),
      ],
      onChanged: onChanged,
    );
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType? keyboardType,
    bool enabled = true,
    bool digitsOnly = false,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      inputFormatters:
          digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
      decoration: _inputDecoration(label).copyWith(hintText: hint),
    );
  }

  Widget _dateField({
    required String label,
    required TextEditingController controller,
    required VoidCallback onTap,
    String? hint,
  }) {
    return TextField(
      controller: controller,
      readOnly: true,
      onTap: onTap,
      decoration: _inputDecoration(label).copyWith(
        hintText: hint,
        suffixIcon: const Icon(Icons.calendar_month_outlined),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Request', 'Checklist', 'Details'];
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++) ...[
            Expanded(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor:
                        index + 1 <= step ? _moveAccent : AppColors.lightGrey,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            index + 1 <= step ? Colors.white : AppColors.grey,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      labels[index],
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: index + 1 == step
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: index + 1 == step
                            ? AppColors.black
                            : AppColors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (index < labels.length - 1)
              Container(
                width: 14,
                height: 1,
                color: AppColors.lightGrey,
                margin: const EdgeInsets.only(right: 8),
              ),
          ],
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

void _showApprovalHistory(
  BuildContext context,
  ResidentMoveApplication application,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Approval history',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${application.applicantName} · ${application.unitLabel}',
                style: const TextStyle(color: AppColors.grey, fontSize: 13),
              ),
              const SizedBox(height: 16),
              if (application.approvalHistory.isEmpty)
                const Text(
                  'No approval updates yet.',
                  style: TextStyle(color: AppColors.grey),
                )
              else
                ...application.approvalHistory.map(
                  (step) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          step.status == 'APPROVED'
                              ? Icons.check_circle_rounded
                              : step.status == 'REJECTED'
                                  ? Icons.cancel_rounded
                                  : step.status == 'HOLD'
                                      ? Icons.pause_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                          color: _statusColor(step.status),
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${_statusLabel(step.status)}${step.actedByName == null ? '' : ' · ${step.actedByName}'}',
                                style: const TextStyle(
                                  color: AppColors.grey,
                                  fontSize: 12,
                                ),
                              ),
                              if (step.actedByDesignation?.isNotEmpty == true)
                                Text(
                                  step.actedByDesignation!,
                                  style: const TextStyle(
                                    color: AppColors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              if (step.actedAt?.isNotEmpty == true)
                                Text(
                                  _displayDate(step.actedAt!),
                                  style: const TextStyle(
                                    color: AppColors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              if (step.comment?.isNotEmpty == true)
                                Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Text(step.comment!),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _themedPicker(BuildContext context, Widget? child) => Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: _moveAccent,
              surface: AppColors.surface,
            ),
      ),
      child: child ?? const SizedBox.shrink(),
    );

InputDecoration _inputDecoration(String label) => InputDecoration(
      labelText: label,
      isDense: true,
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    );

Color _statusColor(String status) => switch (status) {
      'APPROVED' => AppColors.success,
      'REJECTED' => AppColors.error,
      'HOLD' => AppColors.accent,
      _ => AppColors.iconBlue,
    };

String _statusLabel(String status) => switch (status) {
      'APPROVED' => 'Approved',
      'REJECTED' => 'Rejected',
      'HOLD' => 'On hold',
      'PENDING' => 'Pending',
      _ => status.replaceAll('_', ' '),
    };

String _dateValue(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _dateValueFromString(String value) {
  final parsed = DateTime.tryParse(value);
  return parsed == null ? value : _dateValue(parsed);
}

String _displayDate(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
}

String? _nullable(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

int _count(String value) => int.tryParse(value.trim()) ?? 0;
