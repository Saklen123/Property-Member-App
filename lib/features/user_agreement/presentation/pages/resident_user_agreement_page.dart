import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/agreement_pdf.dart';
import '../../../../core/widgets/agreement_html_content.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/data/resident_profile_repository.dart';
import '../../data/user_agreement_repository.dart';

class ResidentUserAgreementPage extends StatefulWidget {
  const ResidentUserAgreementPage({
    super.key,
    this.isLoginGate = false,
    this.repository,
    this.profileRepository,
  });

  final bool isLoginGate;
  final ResidentUserAgreementRepository? repository;
  final ResidentProfileRepository? profileRepository;

  @override
  State<ResidentUserAgreementPage> createState() =>
      _ResidentUserAgreementPageState();
}

class _ResidentUserAgreementPageState extends State<ResidentUserAgreementPage> {
  late final ResidentUserAgreementRepository _repository;
  late final ResidentProfileRepository _profileRepository;
  late Future<ResidentUserAgreementStatus> _status;
  Future<ResidentProfile>? _residentProfile;
  bool _accepted = false;
  bool _saving = false;
  bool _continueScheduled = false;
  ResidentUserAgreementAcceptance? _newAcceptance;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ResidentUserAgreementRepository();
    _profileRepository =
        widget.profileRepository ?? ResidentProfileRepository();
    _status = _repository.loadStatus();
  }

  @override
  void dispose() {
    _repository.close();
    _profileRepository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadStatus();
    setState(() {
      _status = future;
      _residentProfile = null;
    });
    await future;
  }

  void _continueAfterAcceptance() {
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      widget.isLoginGate ? AppRoutes.residentRulesGate : AppRoutes.residentHome,
      (_) => false,
    );
  }

  void _scheduleContinueAfterAcceptance() {
    if (!mounted || _continueScheduled) return;
    _continueScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _continueAfterAcceptance();
    });
  }

  Future<void> _accept(ResidentUserAgreement agreement) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final acceptance = await _repository.accept(agreement.id);
      if (!mounted) return;
      setState(() {
        _accepted = true;
        _newAcceptance = acceptance;
        _saving = false;
      });
      if (widget.isLoginGate) {
        _continueAfterAcceptance();
      }
    } on ResidentUserAgreementException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
      setState(() => _saving = false);
    }
  }

  Future<Uint8List> _buildPdf(
    ResidentUserAgreementStatus status,
    ResidentProfile profile,
  ) {
    final agreement = status.agreement!;
    final acceptance = _newAcceptance ?? status.acceptance;
    return buildAgreementPdf(
      pageTitle: 'User Agreement',
      agreementTitle: agreement.title,
      version: agreement.version,
      unitLabel: _agreementUnitLabel(profile),
      residentLabel: _agreementResidentLabel(profile, acceptance.memberType),
      acceptedLabel: _formatDate(acceptance.acceptedAt) ?? 'Accepted',
      memberType: acceptance.memberType ?? '—',
      content: agreement.content,
    );
  }

  Future<void> _printAgreement(
    ResidentUserAgreementStatus status,
    ResidentProfile profile,
  ) async {
    final bytes = await _buildPdf(status, profile);
    await Printing.layoutPdf(
      name: 'User-Agreement-${status.agreement!.version}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  Future<void> _exportAgreement(
    ResidentUserAgreementStatus status,
    ResidentProfile profile,
  ) async {
    try {
      final bytes = await _buildPdf(status, profile);
      final version =
          status.agreement!.version.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '-');
      final savedUri = await FilePicker.saveFile(
        fileName: 'User-Agreement-$version.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
      );
      if (mounted && savedUri != null) _showMessage('User Agreement saved.');
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not export the agreement: ${error.message}');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<ResidentUserAgreementStatus>(
        future: _status,
        builder: (context, snapshot) {
          final status = snapshot.data;
          final hideLoginGateHeader = widget.isLoginGate &&
              !snapshot.hasError &&
              (!snapshot.hasData ||
                  status!.accepted ||
                  status.agreement == null ||
                  _accepted);

          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: hideLoginGateHeader
                ? null
                : AppBar(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    title: const Text('User Agreement'),
                    automaticallyImplyLeading: !widget.isLoginGate,
                  ),
            body: _buildBody(snapshot),
          );
        },
      );

  Widget _buildBody(AsyncSnapshot<ResidentUserAgreementStatus> snapshot) {
    if (snapshot.hasError) {
      return _AgreementError(
        message: snapshot.error is ResidentUserAgreementException
            ? (snapshot.error! as ResidentUserAgreementException).message
            : 'Could not load the user agreement.',
        onRetry: _reload,
      );
    }
    if (!snapshot.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final status = snapshot.data!;
    if (status.agreement == null) {
      if (widget.isLoginGate) {
        _scheduleContinueAfterAcceptance();
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      }
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No user agreement is currently published.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (status.accepted || _accepted) {
      if (widget.isLoginGate) {
        _scheduleContinueAfterAcceptance();
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      }
      final profileFuture = _residentProfile ??= _profileRepository.load();
      return FutureBuilder<ResidentProfile>(
        future: profileFuture,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.hasError) {
            return _AgreementError(
              message: profileSnapshot.error is ResidentProfileException
                  ? (profileSnapshot.error! as ResidentProfileException).message
                  : 'Could not load your resident details.',
              onRetry: _reload,
            );
          }
          if (!profileSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          final profile = profileSnapshot.data!;
          return _AcceptedAgreementView(
            agreement: status.agreement!,
            acceptance: _newAcceptance ?? status.acceptance,
            residentProfile: profile,
            onPrint: () => _printAgreement(status, profile),
            onExport: () => _exportAgreement(status, profile),
            onClose: () => Navigator.pop(context),
          );
        },
      );
    }
    return _AgreementAcceptanceView(
      agreement: status.agreement!,
      saving: _saving,
      onAccept: () => _accept(status.agreement!),
    );
  }
}

class _AgreementAcceptanceView extends StatelessWidget {
  const _AgreementAcceptanceView({
    required this.agreement,
    required this.saving,
    required this.onAccept,
  });

  final ResidentUserAgreement agreement;
  final bool saving;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Card(
                  color: AppColors.white,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          agreement.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Version ${agreement.version}',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 12,
                          ),
                        ),
                        const Divider(height: 28),
                        AgreementHtmlContent(
                          html: agreement.htmlContent,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              color: AppColors.white,
              child: FilledButton(
                onPressed: saving ? null : onAccept,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(saving ? 'Saving...' : 'I Agree'),
              ),
            ),
          ],
        ),
      );
}

class _AcceptedAgreementView extends StatelessWidget {
  const _AcceptedAgreementView({
    required this.agreement,
    required this.acceptance,
    required this.residentProfile,
    required this.onPrint,
    required this.onExport,
    this.onClose,
  });

  final ResidentUserAgreement agreement;
  final ResidentUserAgreementAcceptance acceptance;
  final ResidentProfile residentProfile;
  final VoidCallback onPrint;
  final VoidCallback onExport;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final acceptedAt = _formatDate(acceptance.acceptedAt) ?? 'Accepted';
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Chip(
                avatar: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 18,
                ),
                label: Text('Accepted: $acceptedAt'),
                backgroundColor: AppColors.greenTint,
                side: BorderSide.none,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: onPrint,
              icon: const Icon(Icons.print_outlined),
              label: const Text('Print PDF'),
            ),
            FilledButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.download_outlined),
              label: const Text('Export PDF'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          color: AppColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE6ECE8)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'User Agreement',
                  style: TextStyle(
                    color: Color(0xFF1E7E43),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  residentProfile.societyName?.trim().isNotEmpty == true
                      ? residentProfile.societyName!
                      : 'My Society',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(
                  height: 1,
                  thickness: 1.5,
                  color: Color(0xFF1E7E43),
                ),
                const SizedBox(height: 12),
                _AgreementMetadata(
                  title: agreement.title,
                  version: agreement.version,
                  unit: _agreementUnitLabel(residentProfile),
                  resident: _agreementResidentLabel(
                    residentProfile,
                    acceptance.memberType,
                  ),
                  acceptedAt: acceptedAt,
                  memberType: acceptance.memberType,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: AgreementHtmlContent(
                    html: agreement.htmlContent,
                  ),
                ),
                if (onClose != null) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: onClose,
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AgreementMetadata extends StatelessWidget {
  const _AgreementMetadata({
    required this.title,
    required this.version,
    required this.unit,
    required this.resident,
    required this.acceptedAt,
    required this.memberType,
  });

  final String title;
  final String version;
  final String? unit;
  final String? resident;
  final String acceptedAt;
  final String? memberType;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 650
              ? 3
              : constraints.maxWidth >= 380
                  ? 2
                  : 1;
          final width = (constraints.maxWidth - ((columns - 1) * 8)) / columns;
          final rows = <(String, String?)>[
            ('Agreement', title),
            ('Version', version),
            ('Block / Unit', unit),
            ('Resident', resident),
            ('Accepted', acceptedAt),
            ('Member Type', memberType),
          ];
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final row in rows)
                SizedBox(
                  width: width,
                  child: _AgreementMetadataCell(
                    label: row.$1,
                    value: row.$2,
                  ),
                ),
            ],
          );
        },
      );
}

class _AgreementMetadataCell extends StatelessWidget {
  const _AgreementMetadataCell({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(color: AppColors.black, fontSize: 12),
            children: [
              TextSpan(
                text: '$label: ',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: value?.isNotEmpty == true ? value! : '—',
              ),
            ],
          ),
        ),
      );
}

String _agreementUnitLabel(ResidentProfile profile) {
  final number = profile.unitNumber?.trim() ?? '';
  if (number.isEmpty) return '—';
  final category = profile.unitCategory.trim().toUpperCase();
  if (category == 'SHOP' || category == 'OFFICE') {
    return '${category == 'SHOP' ? 'Shop' : 'Office'} · $number';
  }
  final block = profile.blockName
          ?.trim()
          .replaceFirst(RegExp(r'^(block|wing)\s+', caseSensitive: false), '')
          .trim() ??
      '';
  return 'Block ${block.isEmpty ? '—' : block} · Unit $number';
}

String _agreementResidentLabel(ResidentProfile profile, String? memberType) {
  final name = profile.name.trim();
  if (memberType?.isNotEmpty != true) return name;
  return '$name ($memberType)';
}

String? _formatDate(DateTime? date) {
  if (date == null) return null;
  final ist = date.toUtc().add(const Duration(hours: 5, minutes: 30));
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  final hour = ist.hour % 12 == 0 ? 12 : ist.hour % 12;
  final period = ist.hour >= 12 ? 'PM' : 'AM';
  return '${twoDigits(ist.day)}/${twoDigits(ist.month)}/${ist.year}, '
      '${twoDigits(hour)}:${twoDigits(ist.minute)} $period';
}

class _AgreementError extends StatelessWidget {
  const _AgreementError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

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
