import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/emergency_contact_models.dart';
import '../../data/emergency_contacts_repository.dart';

class ResidentEmergencyContactsPage extends StatefulWidget {
  const ResidentEmergencyContactsPage({
    super.key,
    this.repository,
  });

  final ResidentEmergencyContactsRepository? repository;

  @override
  State<ResidentEmergencyContactsPage> createState() =>
      _ResidentEmergencyContactsPageState();
}

class _ResidentEmergencyContactsPageState
    extends State<ResidentEmergencyContactsPage> {
  late final ResidentEmergencyContactsRepository _repository;
  bool _loading = true;
  String? _error;
  List<ResidentEmergencyContact> _contacts = const [];

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ResidentEmergencyContactsRepository();
    _loadContacts();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final contacts = await _repository.loadContacts();
      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _loading = false;
      });
    } on EmergencyContactsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _call(String number) async {
    try {
      final opened = await launchUrl(
        Uri(scheme: 'tel', path: number),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        _showMessage('Could not open the phone app.', isError: true);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(
          'Could not open the phone app: ${error.message}',
          isError: true,
        );
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.primary,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Emergency Contacts'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadContacts,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? _EmergencyContactsError(
                  message: _error!,
                  onRetry: _loadContacts,
                )
              : _contacts.isEmpty
                  ? const _EmergencyContactsEmpty()
                  : ListView.separated(
                      padding: const EdgeInsets.all(18),
                      itemCount: _contacts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final contact = _contacts[index];
                        return _EmergencyContactCard(
                          contact: contact,
                          onCall: _call,
                        );
                      },
                    ),
    );
  }
}

class _EmergencyContactCard extends StatelessWidget {
  const _EmergencyContactCard({
    required this.contact,
    required this.onCall,
  });

  final ResidentEmergencyContact contact;
  final ValueChanged<String> onCall;

  @override
  Widget build(BuildContext context) {
    final description = contact.description?.trim();
    final alternateNumber = contact.alternateNumber?.trim();

    return Card(
      color: Colors.white,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              contact.name,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (description != null && description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 12),
            _CallNumberRow(
              number: contact.number,
              label: 'Primary',
              onTap: () => onCall(contact.number),
            ),
            if (alternateNumber != null && alternateNumber.isNotEmpty) ...[
              const SizedBox(height: 8),
              _CallNumberRow(
                number: alternateNumber,
                label: 'Alternate',
                onTap: () => onCall(alternateNumber),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CallNumberRow extends StatelessWidget {
  const _CallNumberRow({
    required this.number,
    required this.label,
    required this.onTap,
  });

  final String number;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.call_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      number,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmergencyContactsEmpty extends StatelessWidget {
  const _EmergencyContactsEmpty();

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.contact_phone_outlined,
                color: AppColors.grey,
                size: 42,
              ),
              SizedBox(height: 12),
              Text(
                'No emergency contacts configured.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.grey),
              ),
            ],
          ),
        ),
      );
}

class _EmergencyContactsError extends StatelessWidget {
  const _EmergencyContactsError({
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
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 42,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.grey),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}
