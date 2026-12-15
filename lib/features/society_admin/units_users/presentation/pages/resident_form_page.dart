import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../../../auth/presentation/widgets/country_phone_field.dart';
import '../../data/units_users_models.dart';
import '../../data/units_users_repository.dart';

class ResidentFormPage extends StatefulWidget {
  const ResidentFormPage({
    super.key,
    required this.repository,
    required this.units,
    this.resident,
  });

  final SocietyAdminUnitsUsersRepository repository;
  final List<SocietyAdminUnit> units;
  final SocietyAdminResident? resident;

  @override
  State<ResidentFormPage> createState() => _ResidentFormPageState();
}

class _ResidentFormPageState extends State<ResidentFormPage> {
  static const _membershipTypes = [
    'OWNER',
    'CO_OWNER',
    'OWNER_FAMILY',
    'TENANT',
    'CO_TENANT',
    'TENANT_FAMILY',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _intercomController;
  late String _membershipType;
  String _phone = '';
  String? _unitId;
  bool _saving = false;

  bool get _isEditing => widget.resident != null;

  @override
  void initState() {
    super.initState();
    final resident = widget.resident;
    _nameController = TextEditingController(text: resident?.name ?? '');
    _emailController = TextEditingController(text: resident?.email ?? '');
    _phone = resident?.phone ?? '';
    _intercomController = TextEditingController(text: resident?.intercom ?? '');
    _membershipType = resident?.type ?? 'OWNER';
    _unitId = widget.units.isEmpty ? null : widget.units.first.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _intercomController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final resident = widget.resident;
      if (resident == null) {
        final unitId = _unitId;
        if (unitId == null) return;
        await widget.repository.createResident(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          unitId: unitId,
          type: _membershipType,
          phone: _phone.trim(),
          intercom: _intercomController.text.trim(),
        );
      } else {
        await widget.repository.updateResident(
          membershipId: resident.membershipId,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          type: _membershipType,
          phone: _phone.trim(),
          intercom: _intercomController.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resident = widget.resident;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          _isEditing ? 'Edit resident' : 'Add resident',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (resident == null)
              DropdownButtonFormField<String>(
                initialValue: _unitId,
                decoration: const InputDecoration(labelText: 'Unit'),
                items: widget.units
                    .map(
                      (unit) => DropdownMenuItem(
                        value: unit.id,
                        child: Text(unit.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _unitId = value),
                validator: (value) => value == null ? 'Select a unit.' : null,
              )
            else
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Unit'),
                child: Text(
                  resident.unitLabel,
                  style: const TextStyle(color: AppColors.grey),
                ),
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (value) {
                final name = value?.trim() ?? '';
                if (name.isEmpty) return 'Enter a name.';
                if (name.length > 120) return 'Use 120 characters or fewer.';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: _validateEmail,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _membershipType,
              decoration: const InputDecoration(labelText: 'Resident type'),
              items: _membershipTypes
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(_membershipTypeLabel(type)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _membershipType = value);
              },
            ),
            const SizedBox(height: 14),
            CountryPhoneField(
              value: _phone,
              onChanged: (value) => _phone = value,
              label: 'Mobile Number *',
              validator: (value) {
                final phone = (value ?? '').replaceAll(
                  RegExp(r'[\s()-]'),
                  '',
                );
                if (phone.length <= 3) return 'Enter your mobile number.';
                if (!RegExp(r'^\+\d{8,15}$').hasMatch(phone)) {
                  return 'Enter a valid mobile number.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _intercomController,
              decoration: const InputDecoration(
                labelText: 'Intercom',
                hintText: 'Optional',
              ),
              maxLength: 20,
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEditing ? 'Save changes' : 'Add resident'),
            ),
          ],
        ),
      ),
    );
  }
}

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter an email address.';
  if (email.length > 200 ||
      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address.';
  }
  return null;
}

String _membershipTypeLabel(String type) => switch (type) {
      'OWNER' => 'Owner',
      'CO_OWNER' => 'Co-owner',
      'OWNER_FAMILY' => 'Owner family',
      'TENANT' => 'Tenant',
      'CO_TENANT' => 'Co-tenant',
      'TENANT_FAMILY' => 'Tenant family',
      _ => type,
    };
