import 'package:flutter/material.dart';

import 'package:jinanam_property_member/core/constants/app_colors.dart';
import 'package:jinanam_property_member/features/auth/presentation/widgets/country_phone_field.dart';
import 'package:jinanam_property_member/features/enquiry/data/enquiry_portal_repository.dart';
import 'package:jinanam_property_member/features/enquiry/data/enquiry_project_models.dart';
import 'package:jinanam_property_member/routes/app_routes.dart';

class EnquirySignupPage extends StatefulWidget {
  const EnquirySignupPage({super.key, this.repository});

  final EnquiryPortalRepository? repository;

  @override
  State<EnquirySignupPage> createState() => _EnquirySignupPageState();
}

class _EnquirySignupPageState extends State<EnquirySignupPage> {
  late final _repository = widget.repository ?? EnquiryPortalRepository();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  List<EnquiryProject> _projects = const [];
  final Set<String> _selectedProjectIds = {};
  String _phone = '';
  String? _projectsError;
  String? _error;
  bool _isLoadingProjects = true;
  bool _isSubmitting = false;
  bool _showPassword = false;
  bool _agreeTerms = false;

  List<EnquiryProject> get _selectedProjects => _projects
      .where((project) => _selectedProjectIds.contains(project.id))
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.close();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    setState(() {
      _isLoadingProjects = true;
      _projectsError = null;
    });
    try {
      final projects = await _repository.loadActiveProjects();
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _isLoadingProjects = false;
      });
    } on EnquiryPortalException catch (error) {
      if (!mounted) return;
      setState(() {
        _projectsError = error.message;
        _isLoadingProjects = false;
      });
    }
  }

  Future<void> _showProjectPicker() async {
    if (_isLoadingProjects || _projects.isEmpty) return;
    final searchController = TextEditingController();
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        var query = '';
        final selected = Set<String>.of(_selectedProjectIds);
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final normalizedQuery = query.trim().toLowerCase();
            final filteredProjects = _projects
                .where(
                  (project) =>
                      project.name.toLowerCase().contains(normalizedQuery) ||
                      (project.city ?? '')
                          .toLowerCase()
                          .contains(normalizedQuery),
                )
                .toList(growable: false);

            return SafeArea(
              top: false,
              child: FractionallySizedBox(
                heightFactor: 0.84,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD8DED9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 17),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Select Projects',
                              style: TextStyle(
                                color: Color(0xFF1F2937),
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, selected),
                            child: const Text('Done'),
                          ),
                        ],
                      ),
                      TextField(
                        controller: searchController,
                        onChanged: (value) =>
                            setSheetState(() => query = value),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search_rounded),
                          hintText: 'Search by project name',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: filteredProjects.isEmpty
                            ? const Center(
                                child: Text(
                                  'No projects available.',
                                  style: TextStyle(color: Color(0xFF6B7280)),
                                ),
                              )
                            : ListView.separated(
                                itemCount: filteredProjects.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final project = filteredProjects[index];
                                  final isSelected =
                                      selected.contains(project.id);
                                  return CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    activeColor: AppColors.authBrand,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(
                                      project.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: project.city == null
                                        ? null
                                        : Text(project.city!),
                                    value: isSelected,
                                    onChanged: (checked) {
                                      setSheetState(() {
                                        if (checked == true) {
                                          selected.add(project.id);
                                        } else {
                                          selected.remove(project.id);
                                        }
                                      });
                                    },
                                  );
                                },
                              ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context, selected),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.authBrand,
                            foregroundColor: Colors.white,
                          ),
                          child: Text('Done (${selected.length} selected)'),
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
    if (!mounted || result == null) return;
    setState(() {
      _selectedProjectIds
        ..clear()
        ..addAll(result);
      _error = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProjectIds.isEmpty) {
      setState(() => _error = 'Please select at least one project.');
      return;
    }
    if (!_agreeTerms) {
      setState(
        () => _error =
            'Please agree to the Terms & Conditions and Privacy Policy.',
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await _repository.registerEnquiry(
        fullName: _nameController.text,
        phone: _phone,
        email: _emailController.text,
        selectedProjectIds: _selectedProjectIds.toList(growable: false),
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.enquiryDashboard,
        (route) => false,
      );
    } on EnquiryPortalException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.authBrand,
        foregroundColor: Colors.white,
        title: const Text(
          'New Enquiry – Sign Up',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                decoration: BoxDecoration(
                  color: AppColors.authBrand,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New Enquiry – Sign Up',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Share your details to explore our ongoing projects.',
                      style: TextStyle(
                        color: Color(0xD9FFFFFF),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_error != null) ...[
                        _SignupError(message: _error!),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: _decoration(
                          label: 'Full Name',
                          hint: 'e.g. Arjun Mehta',
                          icon: Icons.person_outline_rounded,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Please enter your full name.'
                                : null,
                      ),
                      const SizedBox(height: 16),
                      CountryPhoneField(
                        value: _phone,
                        onChanged: (value) => _phone = value,
                        label: 'Mobile Number',
                        validator: (value) {
                          final phone =
                              (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');
                          if (phone == '+91' || phone.isEmpty) {
                            return 'Please enter your mobile number.';
                          }
                          if (!RegExp(r'^\+\d{8,15}$').hasMatch(phone)) {
                            return 'Enter a valid mobile number.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: _decoration(
                          label: 'Email Address',
                          hint: 'arjun@example.com',
                          icon: Icons.mail_outline_rounded,
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(email)) {
                            return 'Please enter a valid email address.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildProjectSelector(),
                      if (_projectsError != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _projectsError!,
                                style: const TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed:
                                  _isLoadingProjects ? null : _loadProjects,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ],
                      if (_selectedProjects.isNotEmpty) ...[
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 7,
                          runSpacing: 4,
                          children: _selectedProjects
                              .map(
                                (project) => InputChip(
                                  label: Text(project.name),
                                  selected: true,
                                  selectedColor: AppColors.authBrandLight,
                                  onDeleted: () {
                                    setState(() {
                                      _selectedProjectIds.remove(project.id);
                                    });
                                  },
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: !_showPassword,
                        decoration: _decoration(
                          label: 'Set Password',
                          hint: 'At least 8 characters',
                          icon: Icons.lock_outline_rounded,
                          suffix: IconButton(
                            tooltip: _showPassword
                                ? 'Hide password'
                                : 'Show password',
                            onPressed: () => setState(
                              () => _showPassword = !_showPassword,
                            ),
                            icon: Icon(
                              _showPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 8) {
                            return 'Password must be at least 8 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _agreeTerms,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.authBrand,
                        title: const Text(
                          'I agree to the Terms & Conditions and Privacy Policy.',
                          style: TextStyle(
                            color: Color(0xFF4B5563),
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _agreeTerms = value ?? false;
                            if (_agreeTerms) _error = null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.authBrand,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                AppColors.authBrand.withValues(alpha: 0.6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            _isSubmitting ? 'Creating account…' : 'Sign Up',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Back to sign up options'),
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
    );
  }

  Widget _buildProjectSelector() {
    final selectedCount = _selectedProjectIds.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 2, bottom: 7),
          child: Text(
            'Select Projects (Multi Select)',
            style: TextStyle(
              color: Color(0xFF202923),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        InkWell(
          onTap: _showProjectPicker,
          borderRadius: BorderRadius.circular(9),
          child: InputDecorator(
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.apartment_rounded,
                color: AppColors.authBrand,
              ),
              suffixIcon: _isLoadingProjects
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : const Icon(Icons.arrow_drop_down_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: Color(0xFFD1D5D2)),
              ),
            ),
            child: Text(
              selectedCount == 0
                  ? 'Search by project name…'
                  : '$selectedCount project${selectedCount == 1 ? '' : 's'} selected',
              style: TextStyle(
                color: selectedCount == 0
                    ? const Color(0xFF8A938C)
                    : const Color(0xFF202923),
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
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
      prefixIcon: Icon(icon, color: AppColors.authBrand),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFD1D5D2)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFD1D5D2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: AppColors.authBrand, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFDC2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
      ),
    );
  }
}

class _SignupError extends StatelessWidget {
  const _SignupError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        border: Border.all(color: const Color(0xFFFECACA)),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Color(0xFFB91C1C),
          fontSize: 13,
        ),
      ),
    );
  }
}
