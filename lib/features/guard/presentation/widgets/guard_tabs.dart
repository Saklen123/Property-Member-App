import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../features/auth/data/auth_models.dart';
import '../../../../features/auth/presentation/widgets/country_phone_field.dart';
import '../../../../features/visitors/data/visitor_purposes.dart';
import '../../data/guard_repository.dart';

class GuardStaffTab extends StatefulWidget {
  const GuardStaffTab({
    required this.repository,
    required this.gateId,
    super.key,
  });

  final GuardRepository repository;
  final String? gateId;

  @override
  State<GuardStaffTab> createState() => _GuardStaffTabState();
}

class _GuardStaffTabState extends State<GuardStaffTab> {
  final _searchController = TextEditingController();
  List<GuardStaffPresence> _staff = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'ALL';
  String _staffCategory = 'RESIDENT_STAFF';
  String? _workingId;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final staff = await widget.repository.loadStaffPresence();
      if (!mounted) return;
      setState(() {
        _staff = staff;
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
        _error = 'Invalid staff list: ${error.message}';
        _loading = false;
      });
    }
  }

  Future<void> _togglePresence(GuardStaffPresence staff) async {
    if (!staff.isInside && widget.gateId == null) {
      _message('Select a gate before checking staff in.');
      return;
    }
    setState(() => _workingId = staff.id);
    try {
      if (staff.isInside) {
        await widget.repository.checkOutStaff(staff.id);
      } else {
        await widget.repository.checkInStaff(staff.id, gateId: widget.gateId);
      }
      if (mounted) setState(() => _workingId = null);
      await _load();
      if (mounted) {
        _message(staff.isInside ? 'Staff checked out.' : 'Staff checked in.');
      }
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() => _workingId = null);
      _message(error.message);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final staff = _staff.where((member) {
      final matchesCategory = member.staffType == _staffCategory;
      final matchesFilter = _filter == 'ALL' ||
          (_filter == 'INSIDE' && member.isInside) ||
          (_filter == 'OUTSIDE' && !member.isInside);
      final matchesQuery = query.isEmpty ||
          member.name.toLowerCase().contains(query) ||
          member.code.toLowerCase().contains(query) ||
          (member.phone?.contains(query) ?? false) ||
          (member.unitNumber?.toLowerCase().contains(query) ?? false);
      return matchesCategory && matchesFilter && matchesQuery;
    }).toList(growable: false);

    return DefaultTabController(
      length: 2,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          children: [
            const _SectionHeading(
              title: 'Staff',
              subtitle: 'Staff entry and exit at this gate',
            ),
            const SizedBox(height: 12),
            TabBar(
              onTap: (index) {
                setState(() {
                  _staffCategory = index == 0 ? 'RESIDENT_STAFF' : 'SITE_STAFF';
                });
              },
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.grey,
              indicatorColor: AppColors.primary,
              tabs: const [
                Tab(text: 'Resident staff'),
                Tab(text: 'Site staff'),
              ],
            ),
            const SizedBox(height: 16),
            _SearchField(
              controller: _searchController,
              hint: 'Search name, staff code, or phone',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            _FilterChips(
              options: const ['ALL', 'INSIDE', 'OUTSIDE'],
              labels: const ['All', 'Inside', 'Outside'],
              selected: _filter,
              onSelected: (filter) => setState(() => _filter = filter),
            ),
            const SizedBox(height: 14),
            if (_loading && _staff.isEmpty)
              const _LoadingIndicator()
            else if (_error != null && _staff.isEmpty)
              _ErrorPanel(message: _error!, onRetry: _load)
            else if (staff.isEmpty)
              const _EmptyPanel(
                icon: Icons.badge_outlined,
                title: 'No staff found',
                message: 'Try another search or change the status filter.',
              )
            else ...[
              if (_error != null) _InlineWarning(text: _error!),
              ...staff.map(
                (member) => _StaffCard(
                  staff: member,
                  busy: _workingId == member.id,
                  onAction: () => _togglePresence(member),
                ),
              ),
            ],
            if (_loading && _staff.isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(14),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.staff,
    required this.busy,
    required this.onAction,
  });

  final GuardStaffPresence staff;
  final bool busy;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final inside = staff.isInside;
    final inactive = staff.status == 'RETIRED' || staff.status == 'BLACKLISTED';
    final details = <String>[
      staff.staffType.replaceAll('_', ' ').toLowerCase(),
      if (staff.designation?.isNotEmpty == true) staff.designation!,
      if (staff.unitNumbers.isNotEmpty) staff.unitNumbers.join(', '),
      if (staff.unitNumbers.isEmpty && staff.unitNumber?.isNotEmpty == true)
        staff.unitNumber!,
      staff.code,
      staff.status.toLowerCase(),
    ];
    return _CardSurface(
      margin: const EdgeInsets.only(bottom: 11),
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _GuardStaffDetailsPage(staff: staff),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _AvatarIcon(
                      icon: Icons.person_outline_rounded,
                      tint: AppColors.blueTint,
                      color: AppColors.iconBlue,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            staff.name,
                            style: const TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: details.join('  ·  ')),
                                if (staff.phone?.isNotEmpty == true)
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: InkWell(
                                        key: ValueKey(
                                          'call-staff-${staff.id}',
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                        onTap: () => unawaited(
                                          _dialPhone(context, staff.phone!),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 3,
                                            horizontal: 2,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                staff.phone!,
                                                style: const TextStyle(
                                                  color: AppColors.primary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusPill(
                      label: inside ? 'Inside' : 'Outside',
                      color: inside ? AppColors.success : AppColors.grey,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: busy || (!inside && inactive) ? null : onAction,
                    icon: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            inside ? Icons.logout_rounded : Icons.login_rounded,
                          ),
                    label: Text(
                      inside
                          ? 'Check out'
                          : inactive
                              ? 'Inactive staff'
                              : 'Check in',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          inside ? AppColors.error : AppColors.primary,
                      side: BorderSide(
                        color: inside
                            ? AppColors.error.withValues(alpha: .35)
                            : AppColors.lightGrey,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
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
}

class _GuardStaffDetailsPage extends StatelessWidget {
  const _GuardStaffDetailsPage({required this.staff});

  final GuardStaffPresence staff;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Staff details'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _CardSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _AvatarIcon(
                        icon: Icons.person_outline_rounded,
                        tint: AppColors.blueTint,
                        color: AppColors.iconBlue,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          staff.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _StatusPill(
                        label: staff.isInside ? 'Inside' : 'Outside',
                        color:
                            staff.isInside ? AppColors.success : AppColors.grey,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _CardSurface(
              child: Column(
                children: [
                  _ProfileDetail(
                    label: 'Staff category',
                    value: staff.staffType == 'RESIDENT_STAFF'
                        ? 'Resident staff'
                        : 'Site staff',
                  ),
                  _ProfileDetail(
                    label: 'Designation',
                    value: staff.designation?.isNotEmpty == true
                        ? staff.designation!
                        : 'Not provided',
                  ),
                  _ProfileDetail(
                    label: 'Unit',
                    value: staff.unitNumbers.isNotEmpty
                        ? staff.unitNumbers.join(', ')
                        : staff.unitNumber?.isNotEmpty == true
                            ? staff.unitNumber!
                            : 'Not assigned',
                  ),
                  _ProfileDetail(label: 'Staff code', value: staff.code),
                  _ProfileDetail(
                    label: 'Status',
                    value: staff.status.toLowerCase(),
                  ),
                  if (staff.phone?.isNotEmpty == true)
                    Material(
                      color: Colors.transparent,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.call_outlined,
                          color: AppColors.primary,
                        ),
                        title: const Text('Phone'),
                        subtitle: Text(staff.phone!),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            unawaited(_dialPhone(context, staff.phone!)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}

class GuardVisitorTab extends StatefulWidget {
  const GuardVisitorTab({
    required this.repository,
    required this.gateId,
    required this.isActive,
    super.key,
  });

  final GuardRepository repository;
  final String? gateId;
  final bool isActive;

  @override
  State<GuardVisitorTab> createState() => _GuardVisitorTabState();
}

enum _VisitorMode { register, pending, inside, upcoming, history }

class _GuardVisitorTabState extends State<GuardVisitorTab> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _customPurposeController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _noteController = TextEditingController();
  final _codeController = TextEditingController();
  final _searchController = TextEditingController();

  Timer? _visitorLookupDebounce;
  int _visitorLookupRequestId = 0;
  List<GuardUnit> _units = const [];
  List<GuardVisitor> _visitors = const [];
  List<GuardUpcomingVisitor> _upcomingVisitors = const [];
  String? _unitId;
  String? _purpose;
  String? _subPurpose;
  int _guestCount = 1;
  int _formVersion = 0;
  String _mobileNumber = '+91';
  XFile? _photo;
  _VisitorMode _mode = _VisitorMode.register;
  bool _loadingLookups = true;
  bool _loadingVisitors = false;
  bool _submitting = false;
  bool _uploadingPhoto = false;
  bool _lookingUpVisitor = false;
  String? _error;
  String? _unitError;
  String? _lookupError;
  String? _lookupMessage;
  String? _visitorCode;
  String? _expectedVisitorId;
  List<GuardVisitorLookup> _lookupMatches = const [];
  String? _workingVisitorId;
  Timer? _pollTimer;

  List<GuardUnit> get _displayableUnits =>
      _units.where((unit) => unit.isDisplayable).toList(growable: false);

  @override
  void initState() {
    super.initState();
    unawaited(_loadLookups());
  }

  @override
  void didUpdateWidget(covariant GuardVisitorTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) _syncPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _visitorLookupDebounce?.cancel();
    _nameController.dispose();
    _customPurposeController.dispose();
    _vehicleController.dispose();
    _noteController.dispose();
    _codeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLookups() async {
    setState(() {
      _loadingLookups = true;
      _error = null;
    });
    try {
      final units = await widget.repository.loadUnits();
      if (!mounted) return;
      setState(() {
        _units = units;
        _loadingLookups = false;
      });
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loadingLookups = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Invalid visitor setup: ${error.message}';
        _loadingLookups = false;
      });
    }
  }

  Future<void> _loadVisitors() async {
    setState(() {
      _loadingVisitors = true;
      _error = null;
    });
    try {
      if (_mode == _VisitorMode.upcoming) {
        final upcomingVisitors = await widget.repository.loadUpcomingVisitors();
        if (!mounted) return;
        setState(() {
          _visitors = const [];
          _upcomingVisitors = upcomingVisitors;
          _loadingVisitors = false;
        });
        return;
      }
      final visitors = switch (_mode) {
        _VisitorMode.pending => await widget.repository.loadPendingVisitors(),
        _VisitorMode.inside => await widget.repository.loadVisitorsInside(),
        _VisitorMode.history =>
          await widget.repository.loadCheckedOutVisitors(),
        _VisitorMode.register ||
        _VisitorMode.upcoming =>
          const <GuardVisitor>[],
      };
      if (!mounted) return;
      setState(() {
        _visitors = visitors;
        _upcomingVisitors = const [];
        _loadingVisitors = false;
      });
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _visitors = const [];
        _upcomingVisitors = const [];
        _loadingVisitors = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Invalid visitor response: ${error.message}';
        _visitors = const [];
        _upcomingVisitors = const [];
        _loadingVisitors = false;
      });
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final result = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      if (!mounted || result == null) return;
      setState(() {
        _photo = result;
        _error = null;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not open camera: ${error.message}');
    } on FileSystemException {
      if (!mounted) return;
      setState(() => _error = 'Could not read the captured visitor photo.');
    }
  }

  Future<void> _previewPhoto() async {
    final photo = _photo;
    if (photo == null) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Visitor photo',
                      style: TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close preview',
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * .6,
                child: InteractiveViewer(
                  child: Image.file(
                    File(photo.path),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Text('This photo could not be displayed.'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<GuardUnit?> _pickUnit() async {
    return showModalBottomSheet<GuardUnit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GuardUnitPickerSheet(
        units: _displayableUnits,
        selectedUnitId: _unitId,
      ),
    );
  }

  Future<void> _selectUnit() async {
    final unit = await _pickUnit();
    if (unit == null || !mounted) return;
    setState(() {
      _unitId = unit.id;
      _unitError = null;
      _error = null;
    });
  }

  Future<void> _submitVisitor() async {
    if (_unitId == null) {
      setState(() => _unitError = 'Select the resident unit.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (widget.gateId == null) {
      setState(() => _error = 'Select your gate before submitting a visitor.');
      return;
    }
    if (_photo == null) {
      setState(() => _error = 'A visitor photo is required before submission.');
      return;
    }
    final isPreApproved = _expectedVisitorId != null;
    _visitorLookupDebounce?.cancel();
    _visitorLookupRequestId++;
    setState(() {
      _submitting = true;
      _uploadingPhoto = true;
      _error = null;
    });
    try {
      final photoUrl = await widget.repository.uploadVisitorPhoto(_photo!);
      if (!mounted) return;
      setState(() => _uploadingPhoto = false);
      await widget.repository.checkInVisitor(
        unitId: _unitId!,
        name: _nameController.text.trim(),
        mobileNumber: _mobileNumber.trim(),
        photoUrl: photoUrl,
        gateId: widget.gateId,
        purpose: _purpose,
        subPurpose: _customPurposeController.text.trim().isNotEmpty
            ? _customPurposeController.text.trim()
            : _subPurpose,
        vehicleNumber: _vehicleController.text.trim().isEmpty
            ? null
            : _vehicleController.text.trim(),
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        numberOfGuests: _guestCount,
        visitorCode: _visitorCode,
        expectedVisitorId: _expectedVisitorId,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _mode = isPreApproved ? _VisitorMode.inside : _VisitorMode.pending;
        _visitors = const [];
        _formVersion++;
        _nameController.clear();
        _mobileNumber = '+91';
        _customPurposeController.clear();
        _vehicleController.clear();
        _noteController.clear();
        _guestCount = 1;
        _photo = null;
        _unitId = null;
        _unitError = null;
        _purpose = null;
        _subPurpose = null;
        _visitorCode = null;
        _expectedVisitorId = null;
        _lookupMessage = null;
        _lookupError = null;
        _lookupMatches = const [];
        _codeController.clear();
      });
      _syncPolling();
      _message(
        isPreApproved
            ? 'Pre-approved visitor checked in.'
            : 'Visitor sent to the resident for approval.',
      );
      await _loadVisitors();
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _submitting = false;
        _uploadingPhoto = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not submit visitor: ${error.message}';
        _submitting = false;
        _uploadingPhoto = false;
      });
    }
  }

  Future<void> _lookupVisitorByCode() async {
    final query = _codeController.text.trim();
    if (query.isEmpty) {
      setState(() => _lookupError = 'Enter a visitor pass code.');
      return;
    }
    _visitorLookupDebounce?.cancel();
    await _loadVisitorDetails(query, missingIsError: true);
  }

  void _onMobileNumberChanged(String value) {
    _scheduleMobileLookup(value);
    setState(() {
      _mobileNumber = value;
      _lookingUpVisitor = false;
      _lookupError = null;
      _lookupMessage = null;
      _lookupMatches = const [];
      _visitorCode = null;
      _expectedVisitorId = null;
    });
  }

  void _scheduleMobileLookup(String value) {
    _visitorLookupDebounce?.cancel();
    final requestId = ++_visitorLookupRequestId;
    final digitCount = value.replaceAll(RegExp(r'\D'), '').length;
    if (digitCount < 10) return;

    _visitorLookupDebounce = Timer(const Duration(milliseconds: 400), () {
      _visitorLookupDebounce = null;
      unawaited(
        _loadVisitorDetails(
          value.trim(),
          missingIsError: false,
          requestId: requestId,
        ),
      );
    });
  }

  Future<void> _loadVisitorDetails(
    String query, {
    required bool missingIsError,
    int? requestId,
  }) async {
    final activeRequestId = requestId ?? ++_visitorLookupRequestId;
    setState(() {
      _lookingUpVisitor = true;
      _lookupError = null;
      _lookupMessage = null;
      _lookupMatches = const [];
      _visitorCode = null;
      _expectedVisitorId = null;
    });
    try {
      final matches = await widget.repository.lookupVisitors(query);
      if (!mounted || activeRequestId != _visitorLookupRequestId) return;
      if (matches.isEmpty) {
        setState(() {
          if (missingIsError) {
            _lookupError = 'No visitor found for this code or mobile number.';
          } else {
            _lookupMessage =
                'No previous visitor record found — continue entering details.';
          }
        });
      } else if (matches.length == 1) {
        _applyVisitorLookup(matches.single);
      } else {
        setState(() {
          _lookupMatches = matches;
          _lookupMessage = 'Multiple matches found — choose one.';
        });
      }
    } on GuardException catch (error) {
      if (!mounted || activeRequestId != _visitorLookupRequestId) return;
      setState(() => _lookupError = error.message);
    } on FormatException catch (error) {
      if (!mounted || activeRequestId != _visitorLookupRequestId) return;
      setState(
        () =>
            _lookupError = 'Invalid visitor lookup response: ${error.message}',
      );
    } finally {
      if (mounted && activeRequestId == _visitorLookupRequestId) {
        setState(() => _lookingUpVisitor = false);
      }
    }
  }

  void _applyVisitorLookup(GuardVisitorLookup visitor) {
    if (!_displayableUnits.any((unit) => unit.id == visitor.unitId)) {
      setState(() {
        _lookupError =
            'The visitor pass belongs to a unit unavailable at this gate.';
      });
      return;
    }

    final purposeIsKnown = visitorPurposes.contains(visitor.purpose);
    final purpose = purposeIsKnown ? visitor.purpose : 'Other';
    final storedSubPurpose = visitor.subPurpose?.trim() ?? '';
    final knownSubPurposes =
        visitorSubPurposeOptions[visitor.purpose] ?? const <String>[];
    final subPurposeIsKnown = knownSubPurposes.contains(storedSubPurpose);
    final subPurpose = storedSubPurpose.isEmpty
        ? null
        : subPurposeIsKnown
            ? storedSubPurpose
            : 'Other';
    final customPurpose = !purposeIsKnown
        ? visitor.purpose
        : storedSubPurpose.isNotEmpty && !subPurposeIsKnown
            ? storedSubPurpose
            : '';

    setState(() {
      _unitId = visitor.unitId;
      _unitError = null;
      _nameController.text = visitor.visitorName;
      _mobileNumber = '${visitor.countryCode} ${visitor.mobileNumber}'.trim();
      _vehicleController.text = visitor.vehicleNumber?.trim() ?? '';
      _noteController.text = visitor.notes?.trim() ?? '';
      _guestCount = visitor.numberOfGuests < 1 ? 1 : visitor.numberOfGuests;
      _purpose = purpose;
      _subPurpose = subPurpose;
      _customPurposeController.text = customPurpose;
      _expectedVisitorId =
          visitor.source == 'PRE_APPROVED' ? visitor.expectedVisitorId : null;
      _visitorCode = visitor.visitorCode?.trim().isNotEmpty == true
          ? visitor.visitorCode!.trim()
          : null;
      _lookupMatches = const [];
      _lookupError = null;
      _lookupMessage = visitor.source == 'PRE_APPROVED'
          ? 'Pre-approved pass loaded for ${visitor.visitorName} (${visitor.unitLabel}) — capture a photo and submit.'
          : 'Returning visitor details loaded for ${visitor.visitorName} (${visitor.unitLabel}) — capture a photo and submit.';
      _codeController.clear();
    });
  }

  Future<void> _visitorAction(
    GuardVisitor visitor,
    Future<void> Function(String) action, {
    required String successMessage,
  }) async {
    setState(() => _workingVisitorId = visitor.id);
    try {
      await action(visitor.id);
      if (mounted) setState(() => _workingVisitorId = null);
      await _loadVisitors();
      if (mounted) _message(successMessage);
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() => _workingVisitorId = null);
      _message(error.message);
    }
  }

  Future<void> _declineVisitor(GuardVisitor visitor) async {
    final shouldDecline = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decline visitor?'),
        content: Text('Decline ${visitor.name} and end this visit request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep visitor'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Decline'),
          ),
        ],
      ),
    );
    if (shouldDecline != true || !mounted) return;
    await _visitorAction(
      visitor,
      widget.repository.declineVisitor,
      successMessage: 'Visitor declined.',
    );
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  void _selectMode(_VisitorMode mode) {
    setState(() {
      _mode = mode;
      _searchController.clear();
      _visitors = const [];
      _upcomingVisitors = const [];
      _error = null;
    });
    if (mode != _VisitorMode.register) unawaited(_loadVisitors());
    _syncPolling();
  }

  void _syncPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (widget.isActive && _mode == _VisitorMode.pending) {
      _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        if (!_loadingVisitors) unawaited(_loadVisitors());
      });
    }
  }

  InputDecoration _visitorInputDecoration({
    String? labelText,
    String? hintText,
  }) {
    OutlineInputBorder outline(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      isDense: true,
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.grey),
      floatingLabelStyle:
          const TextStyle(fontSize: 13, color: AppColors.primary),
      border: outline(AppColors.lightGrey),
      enabledBorder: outline(AppColors.lightGrey),
      focusedBorder: outline(AppColors.primary, width: 1.5),
      errorBorder: outline(AppColors.error),
      focusedErrorBorder: outline(AppColors.error, width: 1.5),
    );
  }

  Widget _guestCountSelector() {
    return InputDecorator(
      decoration: _visitorInputDecoration(labelText: 'Guests *'),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            tooltip: 'Remove one guest',
            onPressed:
                _guestCount <= 1 ? null : () => setState(() => _guestCount--),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          Text(
            '$_guestCount',
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          IconButton(
            tooltip: 'Add one guest',
            onPressed:
                _guestCount >= 99 ? null : () => setState(() => _guestCount++),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredVisitors = _visitors.where((visitor) {
      return query.isEmpty ||
          visitor.name.toLowerCase().contains(query) ||
          visitor.mobileNumber.contains(query) ||
          visitor.unitLabel.toLowerCase().contains(query);
    }).toList(growable: false);
    final filteredUpcomingVisitors = _upcomingVisitors.where((visitor) {
      final unitLabel = _unitLabelFor(visitor.unitId);
      return query.isEmpty ||
          visitor.expectedName.toLowerCase().contains(query) ||
          (visitor.phone ?? '').contains(query) ||
          unitLabel.toLowerCase().contains(query) ||
          (visitor.visitorCode ?? '').toLowerCase().contains(query);
    }).toList(growable: false);

    return RefreshIndicator(
      onRefresh: () =>
          _mode == _VisitorMode.register ? _loadLookups() : _loadVisitors(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          const _SectionHeading(
            title: 'Visitors',
            subtitle: 'Register arrivals and manage gate activity',
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<_VisitorMode>(
              segments: const [
                ButtonSegment(
                  value: _VisitorMode.register,
                  label: Text('Register'),
                  icon: Icon(Icons.person_add_alt_1_outlined),
                ),
                ButtonSegment(
                  value: _VisitorMode.pending,
                  label: Text('Pending'),
                  icon: Icon(Icons.hourglass_top_rounded),
                ),
                ButtonSegment(
                  value: _VisitorMode.inside,
                  label: Text('Inside'),
                  icon: Icon(Icons.login_rounded),
                ),
                ButtonSegment(
                  value: _VisitorMode.upcoming,
                  label: Text('Upcoming Visitor'),
                  icon: Icon(Icons.event_available_outlined),
                ),
                ButtonSegment(
                  value: _VisitorMode.history,
                  label: Text('History'),
                  icon: Icon(Icons.history_rounded),
                ),
              ],
              selected: {_mode},
              showSelectedIcon: false,
              onSelectionChanged: (selection) => _selectMode(selection.first),
            ),
          ),
          const SizedBox(height: 16),
          if (_mode == _VisitorMode.register)
            _buildRegistration()
          else if (_mode == _VisitorMode.upcoming)
            _buildUpcomingVisitorList(filteredUpcomingVisitors)
          else
            _buildVisitorList(filteredVisitors),
        ],
      ),
    );
  }

  String _unitLabelFor(String unitId) {
    for (final unit in _units) {
      if (unit.id == unitId) return unit.label;
    }
    return 'Unit unavailable';
  }

  Widget _buildRegistration() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardTitle(
                icon: Icons.qr_code_2_rounded,
                title: 'Pre-approved visitor',
              ),
              const SizedBox(height: 6),
              const Text(
                'Enter a visitor pass code or mobile number to load visitor details.',
                style: TextStyle(color: AppColors.grey, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('visitor-lookup-code'),
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _lookupVisitorByCode(),
                      onChanged: (_) {
                        _visitorLookupDebounce?.cancel();
                        _visitorLookupRequestId++;
                        setState(() {
                          _lookingUpVisitor = false;
                          _lookupError = null;
                          _lookupMessage = null;
                          _lookupMatches = const [];
                          _visitorCode = null;
                          _expectedVisitorId = null;
                        });
                      },
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.black,
                      ),
                      decoration: _visitorInputDecoration(
                        hintText: 'Pass code or mobile number',
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  FilledButton(
                    onPressed:
                        _loadingLookups || _lookingUpVisitor || _submitting
                            ? null
                            : _lookupVisitorByCode,
                    child: Text(
                      _lookingUpVisitor ? 'Fetching...' : 'Fetch details',
                    ),
                  ),
                ],
              ),
              if (_lookupMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _lookupMessage!,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                  ),
                ),
              ],
              if (_lookupError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _lookupError!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        if (_lookupMatches.isNotEmpty) ...[
          const SizedBox(height: 12),
          _CardSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Multiple matches found — choose one',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                for (final visitor in _lookupMatches)
                  ListTile(
                    key: ValueKey('visitor-lookup-match-${visitor.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(visitor.visitorName),
                    subtitle: Text(
                      '${visitor.unitLabel} · ${visitor.countryCode} ${visitor.mobileNumber}',
                    ),
                    trailing: Text(
                      visitor.source == 'PRE_APPROVED'
                          ? 'Pre-approved'
                          : 'History',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                      ),
                    ),
                    onTap: () => _applyVisitorLookup(visitor),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _CardSurface(
          child: Form(
            key: _formKey,
            child: Column(
              key: ValueKey(_formVersion),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _CardTitle(
                  icon: Icons.person_add_alt_1_rounded,
                  title: 'Register walk-in visitor',
                ),
                const SizedBox(height: 5),
                const Text(
                  'The resident will be asked to approve this arrival.',
                  style: TextStyle(color: AppColors.grey, fontSize: 12),
                ),
                const SizedBox(height: 17),
                CountryPhoneField(
                  key: const ValueKey('visitor-mobile-number'),
                  value: _mobileNumber,
                  label: 'Mobile number *',
                  onChanged: _onMobileNumberChanged,
                  validator: (value) {
                    final digits = (value ?? '').replaceAll(
                      RegExp(r'\D'),
                      '',
                    );
                    return digits.length < 7
                        ? 'Enter a valid mobile number.'
                        : null;
                  },
                ),
                const SizedBox(height: 13),
                if (_loadingLookups)
                  const LinearProgressIndicator(minHeight: 2)
                else if (_displayableUnits.isEmpty)
                  const _InlineWarning(
                    text: 'No units are available for this society.',
                  )
                else
                  Builder(
                    builder: (context) {
                      final matchingUnits =
                          _displayableUnits.where((unit) => unit.id == _unitId);
                      final selected =
                          matchingUnits.isEmpty ? null : matchingUnits.first;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _loadingLookups ? null : _selectUnit,
                        child: InputDecorator(
                          isEmpty: selected == null,
                          decoration: _visitorInputDecoration(
                            labelText: 'Resident unit *',
                          ).copyWith(errorText: _unitError),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selected?.label ?? "",
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: selected == null
                                        ? AppColors.grey
                                        : AppColors.black,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.arrow_drop_down_rounded,
                                color: AppColors.grey,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 14, color: AppColors.black),
                  decoration:
                      _visitorInputDecoration(labelText: 'Visitor name *'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter the visitor name.'
                      : null,
                ),
                const SizedBox(height: 13),
                DropdownButtonFormField<String>(
                  initialValue: _purpose,
                  isExpanded: true,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.black,
                  ),
                  decoration: _visitorInputDecoration(labelText: 'Purpose *'),
                  items: visitorPurposes
                      .map(
                        (purpose) => DropdownMenuItem(
                          value: purpose,
                          child: Text(purpose),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _purpose = value;
                      _subPurpose = null;
                      _customPurposeController.clear();
                    });
                  },
                  validator: (value) =>
                      value == null ? 'Select the purpose of visit.' : null,
                ),
                if (visitorSubPurposeOptions[_purpose] case final options?) ...[
                  const SizedBox(height: 13),
                  DropdownButtonFormField<String>(
                    key: ValueKey('sub-purpose-$_purpose'),
                    initialValue: _subPurpose,
                    isExpanded: true,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.black,
                    ),
                    decoration: _visitorInputDecoration(
                      labelText: 'Provider / brand *',
                    ),
                    items: options
                        .map(
                          (option) => DropdownMenuItem(
                            value: option,
                            child: Text(option),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _subPurpose = value;
                        if (value != 'Other') {
                          _customPurposeController.clear();
                        }
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Select a provider or brand.' : null,
                  ),
                ],
                if (_purpose == 'Other' || _subPurpose == 'Other') ...[
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _customPurposeController,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.black,
                    ),
                    decoration: _visitorInputDecoration(
                      labelText: _purpose == 'Other'
                          ? 'Specify purpose *'
                          : 'Provider / company *',
                    ),
                    validator: (value) =>
                        (_purpose == 'Other' || _subPurpose == 'Other') &&
                                (value == null || value.trim().isEmpty)
                            ? _purpose == 'Other'
                                ? 'Enter the purpose of visit.'
                                : 'Enter the provider or company.'
                            : null,
                  ),
                ],
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _guestCountSelector(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _vehicleController,
                        textCapitalization: TextCapitalization.characters,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.black,
                        ),
                        decoration: _visitorInputDecoration(
                          labelText: 'Vehicle number',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 14, color: AppColors.black),
                  decoration:
                      _visitorInputDecoration(labelText: 'Note (optional)'),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _pickPhoto,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(
                    _photo == null
                        ? 'Take visitor photo *'
                        : 'Retake visitor photo',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_photo != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_photo!.path),
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 48,
                            height: 48,
                            color: AppColors.lightGrey,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              size: 20,
                              color: AppColors.grey,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Photo captured',
                          style: TextStyle(
                            color: AppColors.black,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _previewPhoto,
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: const Text('Preview'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 7),
                const Text(
                  'A camera photo is required before the resident can approve entry.',
                  style: TextStyle(color: AppColors.grey, fontSize: 11),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _submitting ||
                          _loadingLookups ||
                          _displayableUnits.isEmpty
                      ? null
                      : _submitVisitor,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _submitting
                        ? _uploadingPhoto
                            ? 'Uploading photo…'
                            : 'Sending for approval…'
                        : 'Send for approval',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null && _loadingLookups)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _ErrorPanel(message: _error!, onRetry: _loadLookups),
          ),
      ],
    );
  }

  Widget _buildVisitorList(List<GuardVisitor> visitors) {
    final title = switch (_mode) {
      _VisitorMode.pending => 'Waiting for resident approval',
      _VisitorMode.inside => 'Currently inside',
      _VisitorMode.upcoming => 'Upcoming visitors',
      _VisitorMode.history => 'Checked-out history',
      _VisitorMode.register => '',
    };
    if (_error != null && visitors.isEmpty && !_loadingVisitors) {
      return _ErrorPanel(message: _error!, onRetry: _loadVisitors);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SearchField(
          controller: _searchController,
          hint: 'Search visitor or unit',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Text(
          _mode == _VisitorMode.pending ? 'Pending visitor approval' : title,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (_loadingVisitors && visitors.isEmpty)
          const _LoadingIndicator()
        else if (visitors.isEmpty)
          _EmptyPanel(
            icon: _mode == _VisitorMode.pending
                ? Icons.hourglass_empty_rounded
                : _mode == _VisitorMode.upcoming
                    ? Icons.event_available_outlined
                    : Icons.people_outline,
            title: _mode == _VisitorMode.pending
                ? 'No pending approvals'
                : _mode == _VisitorMode.inside
                    ? 'No visitors inside'
                    : _mode == _VisitorMode.upcoming
                        ? 'No upcoming visitors'
                        : 'No visitor history',
            message: 'Pull down to refresh this list.',
          )
        else
          ...visitors.map(
            (visitor) => _VisitorCard(
              visitor: visitor,
              mode: _mode,
              busy: _workingVisitorId == visitor.id,
              onCheckOut: () => _visitorAction(
                visitor,
                widget.repository.checkOutVisitor,
                successMessage: 'Visitor checked out.',
              ),
              onApprove: () => _visitorAction(
                visitor,
                widget.repository.approveVisitor,
                successMessage: 'Visitor approved.',
              ),
              onDecline: () => _declineVisitor(visitor),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildUpcomingVisitorList(List<GuardUpcomingVisitor> visitors) {
    if (_error != null && visitors.isEmpty && !_loadingVisitors) {
      return _ErrorPanel(message: _error!, onRetry: _loadVisitors);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SearchField(
          controller: _searchController,
          hint: 'Search upcoming visitor or unit',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        const Text(
          'Visitors expected at this gate',
          style: TextStyle(
            color: AppColors.black,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (_loadingVisitors && visitors.isEmpty)
          const _LoadingIndicator()
        else if (visitors.isEmpty)
          const _EmptyPanel(
            icon: Icons.event_available_outlined,
            title: 'No upcoming visitors',
            message: 'Pull down to refresh this list.',
          )
        else
          ...visitors.map(
            (visitor) => _UpcomingVisitorCard(visitor: visitor),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

class _GuardUnitPickerSheet extends StatefulWidget {
  const _GuardUnitPickerSheet({
    required this.units,
    required this.selectedUnitId,
  });

  final List<GuardUnit> units;
  final String? selectedUnitId;

  @override
  State<_GuardUnitPickerSheet> createState() => _GuardUnitPickerSheetState();
}

class _GuardUnitPickerSheetState extends State<_GuardUnitPickerSheet> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final matches = widget.units
        .where(
          (unit) =>
              query.isEmpty ||
              unit.label.toLowerCase().contains(query) ||
              unit.number.toLowerCase().contains(query),
        )
        .toList(growable: false);

    return FractionallySizedBox(
      heightFactor: 0.82,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.lightGrey,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 17),
            const Text(
              'Select resident unit',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search unit',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                filled: true,
                fillColor: AppColors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.lightGrey),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.lightGrey),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: matches.isEmpty
                  ? const Center(
                      child: Text(
                        'No matching units found.',
                        style: TextStyle(color: AppColors.grey),
                      ),
                    )
                  : ListView.separated(
                      itemCount: matches.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final unit = matches[index];
                        return Material(
                          color: AppColors.white,
                          child: ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            title: Text(
                              unit.label,
                              style: const TextStyle(
                                color: AppColors.black,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            trailing: unit.id == widget.selectedUnitId
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primary,
                                  )
                                : null,
                            onTap: () => Navigator.pop(context, unit),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingVisitorCard extends StatelessWidget {
  const _UpcomingVisitorCard({required this.visitor});

  final GuardUpcomingVisitor visitor;

  @override
  Widget build(BuildContext context) {
    final unitLabel =
        visitor.unitLabel.isNotEmpty ? visitor.unitLabel : visitor.unitId;
    final details = [
      if (visitor.purpose?.trim().isNotEmpty == true) visitor.purpose!.trim(),
      if (visitor.vehicleNumber?.trim().isNotEmpty == true)
        visitor.vehicleNumber!.trim(),
      if (visitor.guestCount != null) '${visitor.guestCount} guests',
    ];

    return _CardSurface(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: ValueKey('upcoming-visitor-${visitor.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _GuardUpcomingVisitorDetailsPage(
                visitor: visitor,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _AvatarIcon(
                      icon: Icons.person_outline,
                      tint: AppColors.purpleTint,
                      color: AppColors.iconPurple,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            visitor.expectedName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: unitLabel),
                                if (visitor.phone?.trim().isNotEmpty == true)
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: InkWell(
                                        key: ValueKey(
                                          'call-upcoming-visitor-${visitor.id}',
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                        onTap: () => unawaited(
                                          _dialPhone(
                                            context,
                                            visitor.phone!.trim(),
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 3,
                                            horizontal: 2,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.call_outlined,
                                                size: 13,
                                                color: AppColors.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                visitor.phone!.trim(),
                                                style: const TextStyle(
                                                  color: AppColors.primary,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Expected ${_formatExpectedVisit(visitor.expectedDate, visitor.expectedTime)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _StatusPill(
                      label: 'Upcoming',
                      color: AppColors.primary,
                    ),
                  ],
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Text(
                    details.join('  ·  '),
                    style: const TextStyle(fontSize: 12, color: AppColors.grey),
                  ),
                ],
                if (visitor.visitorCode?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Pass code: ${visitor.visitorCode!.trim()}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.grey,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuardUpcomingVisitorDetailsPage extends StatelessWidget {
  const _GuardUpcomingVisitorDetailsPage({required this.visitor});

  final GuardUpcomingVisitor visitor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Visitor details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _CardSurface(
            child: Row(
              children: [
                const _AvatarIcon(
                  icon: Icons.person_outline,
                  tint: AppColors.purpleTint,
                  color: AppColors.iconPurple,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    visitor.expectedName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const _StatusPill(
                  label: 'Upcoming',
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _CardSurface(
            child: Column(
              children: [
                _ProfileDetail(
                  label: 'Resident unit',
                  value: visitor.unitLabel.isNotEmpty
                      ? visitor.unitLabel
                      : visitor.unitId,
                ),
                _ProfileDetail(
                  label: 'Expected',
                  value: _formatExpectedVisit(
                    visitor.expectedDate,
                    visitor.expectedTime,
                  ),
                ),
                if (visitor.purpose?.trim().isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Purpose',
                    value: visitor.purpose!.trim(),
                  ),
                if (visitor.guestCount != null)
                  _ProfileDetail(
                    label: 'Guests',
                    value: visitor.guestCount.toString(),
                  ),
                if (visitor.vehicleNumber?.trim().isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Vehicle',
                    value: visitor.vehicleNumber!.trim(),
                  ),
                if (visitor.visitorCode?.trim().isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Pass code',
                    value: visitor.visitorCode!.trim(),
                  ),
                if (visitor.phone?.trim().isNotEmpty == true)
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.call_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text('Phone'),
                      subtitle: Text(visitor.phone!.trim()),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => unawaited(
                        _dialPhone(context, visitor.phone!.trim()),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitorCard extends StatelessWidget {
  const _VisitorCard({
    required this.visitor,
    required this.mode,
    required this.busy,
    required this.onCheckOut,
    required this.onApprove,
    required this.onDecline,
  });

  final GuardVisitor visitor;
  final _VisitorMode mode;
  final bool busy;
  final VoidCallback onCheckOut;
  final VoidCallback onApprove;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final isPending = mode == _VisitorMode.pending;
    final isInside = mode == _VisitorMode.inside;
    return _CardSurface(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _GuardVisitorDetailsPage(
                visitor: visitor,
                mode: mode,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (visitor.photoUrl?.isNotEmpty == true)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.network(
                          visitor.photoUrl!,
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _AvatarIcon(
                            icon: Icons.person_outline,
                            tint: AppColors.purpleTint,
                            color: AppColors.iconPurple,
                          ),
                        ),
                      )
                    else
                      const _AvatarIcon(
                        icon: Icons.person_outline,
                        tint: AppColors.purpleTint,
                        color: AppColors.iconPurple,
                      ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            visitor.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: visitor.unitLabel),
                                if (visitor.mobileNumber.isNotEmpty)
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: InkWell(
                                        key: ValueKey(
                                            'call-visitor-${visitor.id}'),
                                        borderRadius: BorderRadius.circular(4),
                                        onTap: () => unawaited(
                                          _dialPhone(
                                              context, visitor.mobileNumber),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 3,
                                            horizontal: 2,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.call_outlined,
                                                size: 13,
                                                color: AppColors.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                visitor.mobileNumber,
                                                style: const TextStyle(
                                                  color: AppColors.primary,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.grey,
                            ),
                          ),
                          if (visitor.entryReasonName != null ||
                              visitor.vehicleNumber != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (visitor.entryReasonName != null)
                                  visitor.entryReasonName!,
                                if (visitor.vehicleNumber != null)
                                  visitor.vehicleNumber!,
                              ].join('  ·  '),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    _StatusPill(
                      label: isPending
                          ? 'Pending'
                          : isInside
                              ? 'Inside'
                              : 'Exited',
                      color: isPending
                          ? AppColors.iconAmber
                          : isInside
                              ? AppColors.success
                              : AppColors.grey,
                    ),
                  ],
                ),
                if (visitor.purpose?.isNotEmpty == true ||
                    visitor.subPurpose?.isNotEmpty == true) ...[
                  const SizedBox(height: 9),
                  Text(
                    [
                      if (visitor.purpose?.isNotEmpty == true) visitor.purpose!,
                      if (visitor.subPurpose?.isNotEmpty == true)
                        visitor.subPurpose!,
                    ].join(' · '),
                    style: const TextStyle(fontSize: 12, color: AppColors.grey),
                  ),
                ],
                if (isInside) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : onCheckOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Check out'),
                    ),
                  ),
                ],
                if (isPending) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: busy ? null : onDecline,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                          ),
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: busy ? null : onApprove,
                          child: busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Accept'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuardVisitorDetailsPage extends StatelessWidget {
  const _GuardVisitorDetailsPage({
    required this.visitor,
    required this.mode,
  });

  final GuardVisitor visitor;
  final _VisitorMode mode;

  @override
  Widget build(BuildContext context) {
    final isPending = mode == _VisitorMode.pending;
    final isInside = mode == _VisitorMode.inside;
    final status = isPending
        ? 'Pending'
        : isInside
            ? 'Inside'
            : 'Exited';
    final statusColor = isPending
        ? AppColors.iconAmber
        : isInside
            ? AppColors.success
            : AppColors.grey;
    final visitDetails = [
      visitor.entryReasonName,
      visitor.purpose,
      visitor.subPurpose,
    ]
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(', ');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Visitor details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _CardSurface(
            child: Row(
              children: [
                if (visitor.photoUrl?.isNotEmpty == true)
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: ValueKey('view-visitor-photo-${visitor.id}'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => unawaited(
                        _viewVisitorPhoto(context, visitor.photoUrl!),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          visitor.photoUrl!,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _AvatarIcon(
                            icon: Icons.person_outline,
                            tint: AppColors.purpleTint,
                            color: AppColors.iconPurple,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const _AvatarIcon(
                    icon: Icons.person_outline,
                    tint: AppColors.purpleTint,
                    color: AppColors.iconPurple,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    visitor.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _StatusPill(label: status, color: statusColor),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _CardSurface(
            child: Column(
              children: [
                _ProfileDetail(
                    label: 'Resident unit', value: visitor.unitLabel),
                if (visitDetails.isNotEmpty)
                  _ProfileDetail(
                    label: 'Visit details',
                    value: visitDetails,
                  ),
                if (visitor.note?.trim().isNotEmpty == true)
                  _ProfileDetail(label: 'Note', value: visitor.note!.trim()),
                if (visitor.vehicleNumber?.isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Vehicle',
                    value: visitor.vehicleNumber!,
                  ),
                if (visitor.createdByName?.isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Registered by',
                    value: visitor.createdByName!,
                  ),
                if (visitor.approvedByName?.isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Approved by',
                    value: visitor.approvedByName!,
                  ),
                if (visitor.createdAt?.isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Created',
                    value: _formatDate(visitor.createdAt!),
                  ),
                if (visitor.arrivedAt?.isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Arrived',
                    value: _formatDate(visitor.arrivedAt!),
                  ),
                if (visitor.checkedInAt?.isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Checked in',
                    value: _formatDate(visitor.checkedInAt!),
                  ),
                if (visitor.checkedOutAt?.isNotEmpty == true)
                  _ProfileDetail(
                    label: 'Checked out',
                    value: _formatDate(visitor.checkedOutAt!),
                  ),
                if (visitor.overdue)
                  const _ProfileDetail(label: 'Visit', value: 'Overdue'),
                if (visitor.mobileNumber.isNotEmpty)
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.call_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text('Phone'),
                      subtitle: Text(visitor.mobileNumber),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          unawaited(_dialPhone(context, visitor.mobileNumber)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _viewVisitorPhoto(BuildContext context, String photoUrl) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog.fullscreen(
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: const Text('Visitor photo'),
          actions: [
            IconButton(
              tooltip: 'Close photo',
              onPressed: () => Navigator.pop(dialogContext),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Image.network(
              photoUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Could not load visitor photo.',
                  style: TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class GuardVehiclesTab extends StatefulWidget {
  const GuardVehiclesTab({required this.repository, super.key});

  final GuardRepository repository;

  @override
  State<GuardVehiclesTab> createState() => _GuardVehiclesTabState();
}

class _GuardVehiclesTabState extends State<GuardVehiclesTab> {
  final _searchController = TextEditingController();
  GuardVehiclesData? _data;
  bool _loading = true;
  String? _error;
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.repository.loadVehicles();
      if (!mounted) return;
      setState(() {
        _data = data;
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
        _error = 'Invalid vehicle response: ${error.message}';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final vehicles = (_data?.vehicles ?? []).where((vehicle) {
      final matchesType = _filter == 'ALL' || vehicle.vehicleType == _filter;
      final matchesSearch = query.isEmpty ||
          vehicle.vehicleNumber.toLowerCase().contains(query) ||
          vehicle.ownerName.toLowerCase().contains(query) ||
          vehicle.unitLabel.toLowerCase().contains(query);
      return matchesType && matchesSearch;
    }).toList(growable: false);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          const _SectionHeading(
            title: 'Vehicles',
            subtitle: 'Society parking and registered vehicle directory',
          ),
          const SizedBox(height: 16),
          if (_data != null) _VehicleSummary(stats: _data!.stats),
          const SizedBox(height: 15),
          _SearchField(
            controller: _searchController,
            hint: 'Search vehicle, owner, or unit',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          _FilterChips(
            options: const ['ALL', 'CAR', 'BIKE'],
            labels: const ['All', 'Cars', 'Bikes'],
            selected: _filter,
            onSelected: (filter) => setState(() => _filter = filter),
          ),
          const SizedBox(height: 13),
          if (_loading && _data == null)
            const _LoadingIndicator()
          else if (_error != null && _data == null)
            _ErrorPanel(message: _error!, onRetry: _load)
          else if (vehicles.isEmpty)
            const _EmptyPanel(
              icon: Icons.directions_car_outlined,
              title: 'No vehicles found',
              message: 'Try another search or vehicle type.',
            )
          else ...[
            if (_error != null) _InlineWarning(text: _error!),
            ...vehicles.map((vehicle) => _VehicleCard(vehicle: vehicle)),
          ],
        ],
      ),
    );
  }
}

class _VehicleSummary extends StatelessWidget {
  const _VehicleSummary({required this.stats});

  final Map<String, int> stats;

  @override
  Widget build(BuildContext context) {
    const items = [
      ('totalVehicles', 'Vehicles', Icons.directions_car_outlined),
      ('assignedSlots', 'Assigned', Icons.local_parking_outlined),
      ('vacantSlots', 'Vacant', Icons.event_seat_outlined),
      ('guestSlots', 'Guest', Icons.group_outlined),
      ('cars', 'Cars', Icons.directions_car_filled_outlined),
      ('bikes', 'Bikes', Icons.two_wheeler_outlined),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: items
          .map(
            (item) => SizedBox(
              width: (MediaQuery.sizeOf(context).width - 48) / 3,
              child: _CardSurface(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
                child: Column(
                  children: [
                    Icon(item.$3, size: 17, color: AppColors.primary),
                    const SizedBox(height: 3),
                    Text(
                      '${stats[item.$1] ?? 0}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      item.$2,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle});

  final GuardVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          _AvatarIcon(
            icon: vehicle.vehicleType == 'CAR'
                ? Icons.directions_car_rounded
                : Icons.two_wheeler_rounded,
            tint: AppColors.blueTint,
            color: AppColors.iconBlue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle.vehicleNumber,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${vehicle.ownerName}  ·  ${vehicle.unitLabel}',
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    vehicle.residentType,
                    if (vehicle.vehicleModel?.isNotEmpty == true)
                      vehicle.vehicleModel!,
                    if (vehicle.vehicleColor?.isNotEmpty == true)
                      vehicle.vehicleColor!,
                    if (vehicle.parkingFloor?.isNotEmpty == true)
                      vehicle.parkingFloor!,
                    if (vehicle.slotNumber?.isNotEmpty == true)
                      vehicle.slotNumber!,
                  ].join('  ·  '),
                  style: const TextStyle(fontSize: 11, color: AppColors.grey),
                ),
              ],
            ),
          ),
          if (vehicle.phone?.isNotEmpty == true)
            IconButton(
              tooltip: vehicle.phone,
              onPressed: () => _showPhone(context, vehicle),
              icon: const Icon(Icons.call_outlined, color: AppColors.primary),
            ),
        ],
      ),
    );
  }

  void _showPhone(BuildContext context, GuardVehicle vehicle) {
    unawaited(_dialPhone(context, vehicle.phone!));
  }
}

class GuardDirectoryTab extends StatefulWidget {
  const GuardDirectoryTab({required this.repository, super.key});

  final GuardRepository repository;

  @override
  State<GuardDirectoryTab> createState() => _GuardDirectoryTabState();
}

class _GuardDirectoryTabState extends State<GuardDirectoryTab> {
  final _searchController = TextEditingController();
  List<GuardDirectoryResident> _residents = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final residents = await widget.repository.loadDirectory();
      if (!mounted) return;
      setState(() {
        _residents = residents;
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
        _error = 'Invalid directory response: ${error.message}';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final residents = _residents.where((resident) {
      return query.isEmpty ||
          resident.name.toLowerCase().contains(query) ||
          resident.unitLabel.toLowerCase().contains(query) ||
          (resident.phone?.contains(query) ?? false);
    }).toList(growable: false);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          const _SectionHeading(
            title: 'Directory',
            subtitle: 'Find residents, units, and contact details',
          ),
          const SizedBox(height: 16),
          _SearchField(
            controller: _searchController,
            hint: 'Search resident, unit, or phone',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          if (_loading && _residents.isEmpty)
            const _LoadingIndicator()
          else if (_error != null && _residents.isEmpty)
            _ErrorPanel(message: _error!, onRetry: _load)
          else if (residents.isEmpty)
            const _EmptyPanel(
              icon: Icons.menu_book_outlined,
              title: 'No residents found',
              message: 'Try a different name, unit, or phone number.',
            )
          else ...[
            if (_error != null) _InlineWarning(text: _error!),
            ...residents.map(
              (resident) => _ResidentCard(
                resident: resident,
                onNotes: () => _openNotes(resident),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openNotes(GuardDirectoryResident resident) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DirectoryNotesSheet(
        repository: widget.repository,
        resident: resident,
      ),
    );
  }
}

class _ResidentCard extends StatelessWidget {
  const _ResidentCard({required this.resident, required this.onNotes});

  final GuardDirectoryResident resident;
  final VoidCallback onNotes;

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const _AvatarIcon(
            icon: Icons.home_outlined,
            tint: AppColors.greenTint,
            color: AppColors.iconGreen,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resident.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    resident.unitLabel,
                    resident.type.replaceAll('_', ' ').toLowerCase(),
                    if (resident.intercom?.isNotEmpty == true)
                      'Intercom ${resident.intercom}',
                    if (resident.phone?.isNotEmpty == true) resident.phone!,
                  ].join('  ·  '),
                  style: const TextStyle(fontSize: 11, color: AppColors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onNotes,
            tooltip: 'Unit notes',
            icon: const Icon(
              Icons.sticky_note_2_outlined,
              color: AppColors.primary,
            ),
          ),
          if (resident.phone?.isNotEmpty == true)
            IconButton(
              onPressed: () => _showPhone(context, resident),
              tooltip: 'Show phone',
              icon: const Icon(Icons.call_outlined, color: AppColors.primary),
            ),
        ],
      ),
    );
  }

  void _showPhone(BuildContext context, GuardDirectoryResident resident) {
    unawaited(_dialPhone(context, resident.phone!));
  }
}

class _DirectoryNotesSheet extends StatefulWidget {
  const _DirectoryNotesSheet({
    required this.repository,
    required this.resident,
  });

  final GuardRepository repository;
  final GuardDirectoryResident resident;

  @override
  State<_DirectoryNotesSheet> createState() => _DirectoryNotesSheetState();
}

class _DirectoryNotesSheetState extends State<_DirectoryNotesSheet> {
  final _controller = TextEditingController();
  List<GuardDirectoryNote> _notes = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notes =
          await widget.repository.loadDirectoryNotes(widget.resident.unitId);
      if (!mounted) return;
      setState(() {
        _notes = notes;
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
        _error = 'Invalid notes response: ${error.message}';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    final note = _controller.text.trim();
    if (note.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.addDirectoryNote(
        unitId: widget.resident.unitId,
        membershipId: widget.resident.membershipId,
        note: note,
      );
      if (!mounted) return;
      _controller.clear();
      await _load();
      if (mounted) setState(() => _saving = false);
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .82,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          16,
          18,
          18 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.lightGrey,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${widget.resident.unitLabel} · Notes',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.resident.name,
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Add a note for this unit',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: IconButton(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 7),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            Flexible(
              child: _loading && _notes.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _notes.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'No notes for this unit.',
                              style: TextStyle(color: AppColors.grey),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: _notes.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final note = _notes[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.sticky_note_2_outlined,
                                color: AppColors.iconAmber,
                              ),
                              title: Text(note.note),
                              subtitle: Text(_formatDate(note.createdAt)),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class GuardProfileTab extends StatelessWidget {
  const GuardProfileTab({
    required this.shift,
    required this.profile,
    this.guardName,
    this.onOpenDirectory,
    this.onOpenMoveInOut,
    required this.gateName,
    required this.onLockShift,
    required this.onSignOut,
    required this.signingOut,
    super.key,
  });

  final GuardShiftSession? shift;
  final AuthProfile profile;
  final String? guardName;
  final VoidCallback? onOpenDirectory;
  final VoidCallback? onOpenMoveInOut;
  final String? gateName;
  final VoidCallback? onLockShift;
  final VoidCallback onSignOut;
  final bool signingOut;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        const _SectionHeading(
          title: 'Profile',
          subtitle: 'Current security access and shift details',
        ),
        const SizedBox(height: 16),
        _CardSurface(
          child: Column(
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.primaryTint,
                child: Icon(
                  Icons.shield_outlined,
                  color: AppColors.primary,
                  size: 34,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                guardName ?? shift?.name ?? profile.sublabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (shift?.designation?.isNotEmpty == true ||
                  shift?.department?.isNotEmpty == true) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (shift?.designation?.isNotEmpty == true)
                      shift!.designation!,
                    if (shift?.department?.isNotEmpty == true)
                      shift!.department!,
                  ].join(' · '),
                  style: const TextStyle(color: AppColors.grey, fontSize: 13),
                ),
              ],
              const Divider(height: 28),
              _ProfileDetail(label: 'Society', value: profile.label),
              _ProfileDetail(
                label: 'Security profile',
                value: profile.sublabel,
              ),
              _ProfileDetail(
                  label: 'Assigned gate', value: gateName ?? 'Not selected'),
            ],
          ),
        ),
        if (onOpenDirectory != null || onOpenMoveInOut != null) ...[
          const SizedBox(height: 18),
          const _SectionHeading(
            title: 'Security tools',
            subtitle: 'Directory and resident move requests',
          ),
          const SizedBox(height: 10),
          _CardSurface(
            child: Column(
              children: [
                if (onOpenDirectory != null)
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: const Icon(
                        Icons.menu_book_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text('Directory'),
                      subtitle: const Text('Find residents and unit details'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onOpenDirectory,
                    ),
                  ),
                if (onOpenDirectory != null && onOpenMoveInOut != null)
                  const Divider(height: 1, indent: 16, endIndent: 16),
                if (onOpenMoveInOut != null)
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: const Icon(
                        Icons.move_down_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text('Move In/Out'),
                      subtitle: const Text('Handle approved gate requests'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onOpenMoveInOut,
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: signingOut ? null : onSignOut,
          icon: signingOut
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout_rounded),
          label: const Text('Sign out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: BorderSide(color: AppColors.error.withValues(alpha: .35)),
          ),
        ),
      ],
    );
  }
}

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
      ],
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ],
    );
  }
}

class _CardSurface extends StatelessWidget {
  const _CardSurface({
    required this.child,
    this.margin,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey.withValues(alpha: .75)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AvatarIcon extends StatelessWidget {
  const _AvatarIcon({
    required this.icon,
    required this.tint,
    required this.color,
  });

  final IconData icon;
  final Color tint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 45,
      height: 45,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 23),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.options,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: List.generate(
        options.length,
        (index) => ChoiceChip(
          label: Text(labels[index]),
          selected: selected == options[index],
          onSelected: (_) => onSelected(options[index]),
          selectedColor: AppColors.primaryTintStrong,
          labelStyle: TextStyle(
            color:
                selected == options[index] ? AppColors.primary : AppColors.grey,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          side: BorderSide(
            color: selected == options[index]
                ? AppColors.primaryLight
                : AppColors.lightGrey,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: Column(
        children: [
          Icon(icon, size: 33, color: AppColors.grey),
          const SizedBox(height: 9),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 30),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Center(child: CircularProgressIndicator()),
      );
}

class _InlineWarning extends StatelessWidget {
  const _InlineWarning({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.amberTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}

String _formatDate(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return value;
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'AM' : 'PM';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} $hour:$minute $period';
}

String _formatExpectedVisit(String? dateValue, String? timeValue) {
  final date = dateValue == null ? null : DateTime.tryParse(dateValue);
  final dateLabel = date == null
      ? dateValue ?? 'Not specified'
      : '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/${date.year}';
  final time = timeValue?.trim() ?? '';
  if (time.isEmpty) return dateLabel;
  return '$dateLabel, ${time.length >= 5 ? time.substring(0, 5) : time}';
}

Future<void> _dialPhone(BuildContext context, String phone) async {
  try {
    final dialable = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final opened = await launchUrl(Uri(scheme: 'tel', path: dialable));
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone dialer.')),
      );
    }
  } on PlatformException catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('Could not open the phone dialer: ${error.message}')),
    );
  }
}
