import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_profile_repository.dart';

class SocietyAdminProfilePage extends StatefulWidget {
  const SocietyAdminProfilePage({
    super.key,
    this.repository,
    this.openChangePasswordOnOpen = false,
  });

  final SocietyAdminProfileRepository? repository;
  final bool openChangePasswordOnOpen;

  @override
  State<SocietyAdminProfilePage> createState() =>
      _SocietyAdminProfilePageState();
}

class _SocietyAdminProfilePageState extends State<SocietyAdminProfilePage> {
  late final SocietyAdminProfileRepository _repository;
  late final bool _ownsRepository;
  late Future<SocietyAdminProfile> _profile;
  bool _changingPassword = false;
  bool _openedInitialPasswordChange = false;

  @override
  void initState() {
    super.initState();
    _ownsRepository = widget.repository == null;
    _repository = widget.repository ?? SocietyAdminProfileRepository();
    _profile = _repository.load();
  }

  @override
  void dispose() {
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    final future = _repository.load();
    setState(() => _profile = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _changePassword() async {
    final values = await showDialog<_PasswordValues>(
      context: context,
      builder: (context) => const _ChangePasswordDialog(),
    );
    if (values == null || !mounted) return;

    setState(() => _changingPassword = true);
    try {
      await _repository.changePassword(
        currentPassword: values.currentPassword,
        newPassword: values.newPassword,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully.')),
      );
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Profile'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: FutureBuilder<SocietyAdminProfile>(
          future: _profile,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _ProfileError(
                message: snapshot.error is SocietyAdminApiException
                    ? (snapshot.error! as SocietyAdminApiException).message
                    : 'Could not load your profile.',
                onRetry: _refresh,
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            final profile = snapshot.data!;
            if (widget.openChangePasswordOnOpen &&
                !_openedInitialPasswordChange) {
              _openedInitialPasswordChange = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _changePassword();
              });
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: AppColors.white,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 34,
                            backgroundColor: AppColors.primaryTint,
                            child: _profileAvatar(profile),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            profile.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.role.replaceAll('_', ' '),
                            style: const TextStyle(color: AppColors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: AppColors.white,
                    elevation: 0,
                    child: Column(
                      children: [
                        _ProfileDetail(
                          label: 'Name',
                          value: profile.name,
                          icon: Icons.person_outline_rounded,
                        ),
                        const Divider(height: 1, indent: 56),
                        _ProfileDetail(
                          label: 'Email',
                          value: profile.email,
                          icon: Icons.email_outlined,
                        ),
                        const Divider(height: 1, indent: 56),
                        _ProfileDetail(
                          label: 'Phone',
                          value: profile.phone,
                          icon: Icons.phone_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: AppColors.white,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Security',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Update your sign-in password.',
                            style: TextStyle(color: AppColors.grey),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed:
                                _changingPassword ? null : _changePassword,
                            icon: _changingPassword
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.lock_reset_rounded),
                            label: const Text('Change password'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(8, 8, 8, 20),
                    child: Text(
                      'To update your name, email, or phone number, '
                      'please contact your account administrator.',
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
            );
          },
        ),
      );
}

Widget _profileAvatar(SocietyAdminProfile profile) {
  final photoUrl = profile.profilePhotoUrl;
  if (photoUrl != null && Uri.tryParse(photoUrl)?.scheme == 'https') {
    return ClipOval(
      child: Image.network(
        photoUrl,
        width: 68,
        height: 68,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _profileInitials(profile.name),
      ),
    );
  }
  return _profileInitials(profile.name);
}

Widget _profileInitials(String name) => Text(
      _initials(name),
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    );

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String? value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          label,
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
        subtitle: Text(
          value?.trim().isNotEmpty == true ? value!.trim() : 'Not provided',
          style: const TextStyle(color: AppColors.black),
        ),
      );
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.message, required this.onRetry});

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

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Change password'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _currentPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                    ),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter your current password.'
                        : null,
                  ),
                  TextFormField(
                    controller: _newPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                    ),
                    validator: (value) => value == null || value.length < 8
                        ? 'Use at least 8 characters.'
                        : null,
                  ),
                  TextFormField(
                    controller: _confirmPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                    ),
                    validator: (value) => value != _newPassword.text
                        ? 'Passwords do not match.'
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(
                context,
                _PasswordValues(
                  currentPassword: _currentPassword.text,
                  newPassword: _newPassword.text,
                ),
              );
            },
            child: const Text('Update'),
          ),
        ],
      );
}

class _PasswordValues {
  const _PasswordValues({
    required this.currentPassword,
    required this.newPassword,
  });

  final String currentPassword;
  final String newPassword;
}

String _initials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
  final first = parts.take(2).map((part) => part[0]).join();
  return first.isEmpty ? '?' : first.toUpperCase();
}
