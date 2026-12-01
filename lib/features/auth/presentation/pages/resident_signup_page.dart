import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/constants/app_colors.dart';
import 'package:jinanam_property_member/features/auth/data/resident_registration_models.dart';
import 'package:jinanam_property_member/features/auth/data/resident_registration_repository.dart';
import 'package:jinanam_property_member/features/auth/presentation/widgets/country_phone_field.dart';
import 'package:jinanam_property_member/routes/app_routes.dart';

class ResidentSignupPage extends StatefulWidget {
  const ResidentSignupPage({super.key, this.repository});

  final ResidentRegistrationRepository? repository;

  @override
  State<ResidentSignupPage> createState() => _ResidentSignupPageState();
}

class _ResidentSignupPageState extends State<ResidentSignupPage> {
  static const _membershipTypes = <(String, String)>[
    ('OWNER', 'Owner'),
    ('CO_OWNER', 'Co-Owner'),
    ('OWNER_FAMILY', 'Owner Family'),
    ('TENANT', 'Tenant'),
    ('CO_TENANT', 'Co-Tenant'),
    ('TENANT_FAMILY', 'Tenant Family'),
  ];

  late final _repository =
      widget.repository ?? ResidentRegistrationRepository();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _intercomController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  List<RegistrationSociety> _societies = const [];
  List<RegistrationUnit> _units = const [];
  String? _selectedSocietyId;
  RegistrationUnit? _selectedUnit;
  String _phone = '';
  String _membershipType = 'OWNER';
  String? _error;
  String? _unitsError;
  String? _registeredSocietyName;
  int _unitsRequestId = 0;
  bool _isLoadingSocieties = true;
  bool _isLoadingUnits = false;
  bool _isSubmitting = false;
  bool _isRegistered = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  RegistrationSociety? get _selectedSociety {
    for (final society in _societies) {
      if (society.id == _selectedSocietyId) return society;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadSocieties();
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.close();
    _nameController.dispose();
    _emailController.dispose();
    _intercomController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadSocieties() async {
    setState(() {
      _isLoadingSocieties = true;
      _error = null;
    });
    try {
      final societies = await _repository.loadSocieties();
      if (!mounted) return;
      setState(() {
        _societies = societies;
        _isLoadingSocieties = false;
      });
    } on ResidentRegistrationException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoadingSocieties = false;
      });
    }
  }

  Future<void> _loadUnits(String societyId) async {
    final requestId = ++_unitsRequestId;
    setState(() {
      _isLoadingUnits = true;
      _unitsError = null;
      _units = const [];
      _selectedUnit = null;
    });
    try {
      final units = await _repository.loadUnits(societyId);
      if (!mounted || requestId != _unitsRequestId) return;
      setState(() {
        _units = units;
        _isLoadingUnits = false;
      });
    } on ResidentRegistrationException catch (error) {
      if (!mounted || requestId != _unitsRequestId) return;
      setState(() {
        _unitsError = error.message;
        _isLoadingUnits = false;
      });
    }
  }

  Future<void> _showUnitPicker() async {
    if (_selectedSocietyId == null || _isLoadingUnits || _units.isEmpty) return;
    final searchController = TextEditingController();
    final unit = await showModalBottomSheet<RegistrationUnit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final normalizedQuery = query.trim().toLowerCase();
            final filteredUnits = _units
                .where(
                  (unit) =>
                      normalizedQuery.isEmpty ||
                      unit.label.toLowerCase().contains(normalizedQuery) ||
                      unit.number.toLowerCase().contains(normalizedQuery) ||
                      (unit.blockName ?? '')
                          .toLowerCase()
                          .contains(normalizedQuery),
                )
                .toList(growable: false);

            return SafeArea(
              top: false,
              child: FractionallySizedBox(
                heightFactor: 0.82,
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                      const SizedBox(height: 18),
                      const Text(
                        'Choose your unit',
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: searchController,
                        onChanged: (value) =>
                            setSheetState(() => query = value),
                        decoration: _decoration(
                          label: 'Search units',
                          hint: 'Search by wing or unit number',
                          icon: Icons.search_rounded,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filteredUnits.isEmpty
                            ? const Center(
                                child: Text(
                                  'No matching units.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.grey),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filteredUnits.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final unit = filteredUnits[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const CircleAvatar(
                                      backgroundColor: AppColors.authBrandLight,
                                      child: Icon(
                                        Icons.home_work_outlined,
                                        color: AppColors.authBrand,
                                      ),
                                    ),
                                    title: Text(
                                      unit.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.black,
                                      ),
                                    ),
                                    subtitle: Text(
                                      unit.unitCategory.toUpperCase(),
                                    ),
                                    onTap: () => Navigator.pop(context, unit),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    searchController.dispose();
    if (!mounted || unit == null) return;
    setState(() => _selectedUnit = unit);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    final phone = _phone.trim();
    final selectedSociety = _selectedSociety;
    final selectedUnit = _selectedUnit;
    if (selectedSociety == null || selectedUnit == null) return;

    setState(() => _isSubmitting = true);
    try {
      await _repository.registerResident(
        fullName: _nameController.text,
        email: _emailController.text,
        phone: phone,
        password: _passwordController.text,
        confirmPassword: _confirmPasswordController.text,
        societyId: selectedSociety.id,
        unitId: selectedUnit.id,
        membershipType: _membershipType,
        intercom: _intercomController.text,
      );
      if (!mounted) return;
      setState(() {
        _registeredSocietyName = selectedSociety.name;
        _isRegistered = true;
        _isSubmitting = false;
      });
    } on ResidentRegistrationException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _goToLogin() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.authBrand,
        foregroundColor: Colors.white,
        title: const Text(
          'Create Resident Account',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _isRegistered ? _buildSuccess() : _buildForm(),
      ),
    );
  }

  Widget _buildSuccess() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                height: 68,
                width: 68,
                decoration: const BoxDecoration(
                  color: AppColors.greenTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppColors.success,
                  size: 38,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Registration submitted',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.black,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your request to join ${_registeredSocietyName ?? 'the society'} is pending admin approval. You can sign in after your registration is approved.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _goToLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.authBrand,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Go to Login',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.lightGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null) ...[
                _ErrorBanner(
                  message: _error!,
                  onRetry: _societies.isEmpty && !_isLoadingSocieties
                      ? _loadSocieties
                      : null,
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  label: 'Full Name *',
                  hint: 'Enter your full name',
                  icon: Icons.person_outline_rounded,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your full name.'
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: ValueKey('signup-society-${_selectedSocietyId ?? 'none'}'),
                initialValue: _selectedSocietyId,
                isExpanded: true,
                decoration: _decoration(
                  label: 'Project / Society *',
                  hint: 'Select your project or society',
                  icon: Icons.apartment_rounded,
                ),
                items: _societies
                    .map(
                      (society) => DropdownMenuItem(
                        value: society.id,
                        child: Text(
                          society.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _isLoadingSocieties || _societies.isEmpty
                    ? null
                    : (societyId) {
                        if (societyId == null) return;
                        setState(() {
                          _selectedSocietyId = societyId;
                          _selectedUnit = null;
                          _units = const [];
                          _unitsError = null;
                          _error = null;
                        });
                        _loadUnits(societyId);
                      },
                validator: (value) =>
                    value == null ? 'Select your project or society.' : null,
              ),
              if (_isLoadingSocieties)
                const Padding(
                  padding: EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'Loading active societies…',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                )
              else if (_societies.isEmpty && _error == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'No active societies are available for registration.',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 14),
              TextFormField(
                key: ValueKey('signup-unit-${_selectedUnit?.id ?? 'none'}'),
                initialValue: _selectedUnit?.label ?? '',
                readOnly: true,
                onTap: _showUnitPicker,
                decoration: _decoration(
                  label: 'Unit *',
                  hint: _selectedSocietyId == null
                      ? 'Select a society first'
                      : _isLoadingUnits
                          ? 'Loading units…'
                          : _units.isEmpty
                              ? 'No units available'
                              : 'Search by unit number…',
                  icon: Icons.home_work_outlined,
                  suffix: _isLoadingUnits
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.arrow_drop_down_rounded),
                ),
                validator: (_) =>
                    _selectedUnit == null ? 'Please select a unit.' : null,
              ),
              if (_unitsError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _unitsError!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _selectedSocietyId == null
                            ? null
                            : () => _loadUnits(_selectedSocietyId!),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (_selectedSocietyId != null &&
                  !_isLoadingUnits &&
                  _units.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'No units are available for this society.',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ),
              if (_selectedSocietyId != null && _units.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 5, left: 4),
                  child: Text(
                    'All units (occupied and vacant) are shown so existing owners and tenants can register.',
                    style: TextStyle(color: AppColors.grey, fontSize: 11),
                  ),
                ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _membershipType,
                isExpanded: true,
                decoration: _decoration(
                  label: 'Membership Status *',
                  hint: 'Select your relationship to the unit',
                  icon: Icons.badge_outlined,
                ),
                items: _membershipTypes
                    .map(
                      (type) => DropdownMenuItem(
                        value: type.$1,
                        child: Text(type.$2),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) {
                  if (value != null) setState(() => _membershipType = value);
                },
              ),
              const SizedBox(height: 14),
              CountryPhoneField(
                value: _phone,
                onChanged: (value) => _phone = value,
                label: 'Phone *',
                validator: (value) {
                  final phone =
                      (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');
                  if (phone.length <= 3) return 'Enter your phone number.';
                  if (!RegExp(r'^\+\d{8,15}$').hasMatch(phone)) {
                    return 'Enter a valid phone number.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _intercomController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  label: 'Intercom (optional)',
                  hint: 'Enter intercom number',
                  icon: Icons.dialpad_rounded,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: _decoration(
                  label: 'Email *',
                  hint: 'Enter your email address',
                  icon: Icons.mail_outline_rounded,
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) return 'Enter your email address.';
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                    return 'Enter a valid email address.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  label: 'Password *',
                  hint: 'Create a password (at least 8 characters)',
                  icon: Icons.lock_outline_rounded,
                  suffix: IconButton(
                    tooltip:
                        _obscurePassword ? 'Show password' : 'Hide password',
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.grey,
                      size: 20,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Create a password.';
                  }
                  if (value.length < 8) {
                    return 'Password must be at least 8 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!_isSubmitting) _submit();
                },
                decoration: _decoration(
                  label: 'Confirm Password *',
                  hint: 'Enter your password again',
                  icon: Icons.lock_outline_rounded,
                  suffix: IconButton(
                    tooltip: _obscureConfirmPassword
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: () => setState(
                      () => _obscureConfirmPassword = !_obscureConfirmPassword,
                    ),
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.grey,
                      size: 20,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Confirm your password.';
                  }
                  if (value != _passwordController.text) {
                    return 'Passwords do not match.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting ? null : _goToLogin,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.authBrandDark,
                        side: const BorderSide(color: AppColors.lightGrey),
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.authBrand,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.authBrand.withValues(
                          alpha: 0.55,
                        ),
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.4,
                              ),
                            )
                          : const Text(
                              'Register',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  "Your account will be created as pending approval and appear in the society's Unapproved Users list. An admin must approve it before you can log in.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.authBrand, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.slateTint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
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
        borderSide: const BorderSide(color: AppColors.authBrand, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.redTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
          if (onRetry != null)
            IconButton(
              tooltip: 'Retry',
              visualDensity: VisualDensity.compact,
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.error),
            ),
        ],
      ),
    );
  }
}
