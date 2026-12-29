import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/agreement_pdf.dart';
import '../../../../core/utils/html_to_plain_text.dart';
import '../../../../core/widgets/agreement_html_content.dart';
import '../../../auth/data/resident_profile_repository.dart';
import '../../data/pet_models.dart';
import '../../data/pet_repository.dart';

class ResidentPetAgreementPage extends StatefulWidget {
  const ResidentPetAgreementPage({
    super.key,
    required this.unitId,
    required this.unitLabel,
    this.repository,
    this.profileRepository,
  });

  final String unitId;
  final String unitLabel;
  final PetRepository? repository;
  final ResidentProfileRepository? profileRepository;

  @override
  State<ResidentPetAgreementPage> createState() =>
      _ResidentPetAgreementPageState();
}

class _ResidentPetAgreementPageState extends State<ResidentPetAgreementPage> {
  late final PetRepository _repository;
  late final ResidentProfileRepository _profileRepository;
  late Future<ResidentPetAgreementStatus> _status;
  Future<_PetAgreementContext>? _details;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PetRepository();
    _profileRepository =
        widget.profileRepository ?? ResidentProfileRepository();
    _status = _repository.loadPetAgreementStatus(unitId: widget.unitId);
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.close();
    if (widget.profileRepository == null) _profileRepository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadPetAgreementStatus(unitId: widget.unitId);
    setState(() {
      _status = future;
      _details = null;
    });
    await future;
  }

  Future<_PetAgreementContext> _loadDetails() async {
    final profile = await _profileRepository.load();
    final unit = await _repository.loadMyPets();
    if (unit.unitId != widget.unitId) {
      throw const PetManagementException(
        'The selected unit no longer matches your active unit. Please reopen the agreement.',
      );
    }
    return _PetAgreementContext(profile: profile, unit: unit);
  }

  Future<void> _accept(ResidentPetAgreementStatus status) async {
    final version = status.agreementVersion;
    final versionId = status.agreementVersionId;
    if (version == null || versionId == null) {
      _showMessage('The published pet agreement is incomplete. Please retry.');
      return;
    }
    setState(() => _saving = true);
    try {
      final acceptedAt = await _repository.acceptPetAgreement(
        unitId: status.unitId,
        agreementVersion: version,
        agreementVersionId: versionId,
      );
      if (!mounted) return;
      Navigator.pop(context, acceptedAt);
    } on PetManagementException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(error.message);
    }
  }

  Future<Uint8List> _pdfBytes(
    ResidentPetAgreementStatus status,
    _PetAgreementContext details,
  ) {
    final title = status.agreementTitle ?? 'Pet Ownership Agreement';
    return buildAgreementPdf(
      pageTitle: 'Pet Agreement',
      agreementTitle: title,
      version: status.agreementVersion ?? '—',
      societyName: details.profile.societyName ?? '—',
      unitLabel: _unitLabel(details),
      residentLabel: _residentLabel(details),
      acceptedLabel: _formatDate(status.acceptedAt) ??
          (status.acceptedCurrentVersion ? 'Accepted' : 'Not accepted yet'),
      memberType: _memberType(details),
      content: htmlToPlainText(status.agreementHtml ?? ''),
    );
  }

  Future<void> _print(
    ResidentPetAgreementStatus status,
    _PetAgreementContext details,
  ) async {
    final bytes = await _pdfBytes(status, details);
    await Printing.layoutPdf(
      name: 'Pet-Agreement-${status.agreementVersion ?? 'current'}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  Future<void> _export(
    ResidentPetAgreementStatus status,
    _PetAgreementContext details,
  ) async {
    try {
      final bytes = await _pdfBytes(status, details);
      final version = (status.agreementVersion ?? 'current')
          .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '-');
      final savedUri = await FilePicker.saveFile(
        fileName: 'Pet-Agreement-$version.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
      );
      if (mounted && savedUri != null) _showMessage('Pet Agreement saved.');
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
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Row(
            children: [
              Icon(Icons.pets_rounded, size: 22),
              SizedBox(width: 8),
              Text('Pets Agreement'),
            ],
          ),
        ),
        body: FutureBuilder<ResidentPetAgreementStatus>(
          future: _status,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _AgreementError(
                message: snapshot.error is PetManagementException
                    ? (snapshot.error! as PetManagementException).message
                    : 'Could not load the pet agreement.',
                onRetry: _reload,
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return _agreementBody(snapshot.data!);
          },
        ),
      );

  Widget _agreementBody(ResidentPetAgreementStatus status) {
    if (!status.hasPublishedAgreement ||
        status.agreementHtml == null ||
        status.agreementHtml!.trim().isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No pet agreement is currently published by your society.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final detailsFuture = _details ??= _loadDetails();
    return FutureBuilder<_PetAgreementContext>(
      future: detailsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          return _AgreementError(
            message: error is PetManagementException
                ? error.message
                : error is ResidentProfileException
                    ? error.message
                    : 'Could not load your resident and unit details.',
            onRetry: _reload,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return _agreementContent(status, snapshot.data!);
      },
    );
  }

  Widget _agreementContent(
    ResidentPetAgreementStatus status,
    _PetAgreementContext details,
  ) {
    final acceptedAt = _formatDate(status.acceptedAt) ??
        (status.acceptedCurrentVersion ? 'Accepted' : 'Not accepted yet');
    final statusLabel = status.acceptedCurrentVersion
        ? 'Accepted: $acceptedAt'
        : status.hasPreviouslyAcceptedOlderVersion
            ? 'Agreement update pending acceptance'
            : 'Not accepted yet';
    final statusColor =
        status.acceptedCurrentVersion ? AppColors.success : AppColors.iconAmber;
    final statusTint = status.acceptedCurrentVersion
        ? const Color(0xFFECFDF3)
        : AppColors.amberTint;
    final statusChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: statusTint,
        border: Border.all(
          color: status.acceptedCurrentVersion
              ? const Color(0xFFD1FAE5)
              : const Color(0xFFFDE68A),
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status.acceptedCurrentVersion
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            size: 13,
            color: statusColor,
          ),
          const SizedBox(width: 6),
          Text(
            statusLabel,
            style: TextStyle(
              color: statusColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    final actionButtons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          onPressed: () => _print(status, details),
          icon: const Icon(Icons.print_outlined, size: 16),
          label: const Text('Print PDF'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.grey,
            side: const BorderSide(color: Color(0xFFE2E8F0)),
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => _export(status, details),
          icon: const Icon(Icons.download_outlined, size: 16),
          label: const Text('Export PDF'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
      ],
    );
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text(
                  'Review and accept the Pet Ownership Agreement published by your society.',
                  style: TextStyle(color: AppColors.grey, fontSize: 13),
                ),
              ),
              LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth >= 840
                    ? Row(
                        children: [
                          statusChip,
                          const Spacer(),
                          actionButtons,
                        ],
                      )
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [statusChip, actionButtons],
                      ),
              ),
              const SizedBox(height: 18),
              Card(
                color: AppColors.white,
                elevation: 0,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: Color(0xFFE6ECE8)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pet Ownership Agreement',
                        style: TextStyle(
                          color: Color(0xFF1E7E43),
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        details.profile.societyName ?? '—',
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const Divider(
                        height: 22,
                        thickness: 1.5,
                        color: Color(0xFF1E7E43),
                      ),
                      _AgreementMetadataTable(
                        unitLabel: _unitLabel(details),
                        residentLabel: _residentLabel(details),
                        acceptedLabel: _formatDate(status.acceptedAt) ?? '—',
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                            color: const Color(0xFFE6ECE8),
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AgreementHtmlContent(
                          html: status.agreementHtml!,
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!status.acceptedCurrentVersion && status.enablePetOption)
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              color: AppColors.white,
              child: FilledButton(
                onPressed: _saving ? null : () => _accept(status),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(_saving ? 'Saving...' : 'I Agree'),
              ),
            ),
          ),
        if (!status.enablePetOption)
          const SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Pet registration is disabled by your society.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.grey),
              ),
            ),
          ),
      ],
    );
  }

  String _unitLabel(_PetAgreementContext details) {
    final label = details.unit.unitLabel.trim();
    return label.isEmpty || label == '—' ? widget.unitLabel : label;
  }

  String _residentLabel(_PetAgreementContext details) {
    final members = details.unit.members;
    if (members.isEmpty) return details.profile.name;
    return members
        .map((member) => '${member.name} (${member.type})')
        .join(', ');
  }

  String _memberType(_PetAgreementContext details) {
    for (final member in details.unit.members) {
      if (member.name.trim().toLowerCase() ==
          details.profile.name.trim().toLowerCase()) {
        return member.type;
      }
    }
    return details.profile.membershipType ?? '—';
  }
}

class _PetAgreementContext {
  const _PetAgreementContext({required this.profile, required this.unit});

  final ResidentProfile profile;
  final ResidentUnitPets unit;
}

class _AgreementMetadataTable extends StatelessWidget {
  const _AgreementMetadataTable({
    required this.unitLabel,
    required this.residentLabel,
    required this.acceptedLabel,
  });

  final String unitLabel;
  final String residentLabel;
  final String acceptedLabel;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          final cells = [
            _AgreementMetadataCell(
              label: 'Block / Unit',
              value: unitLabel,
              showVerticalDivider: wide,
              showBottomDivider: !wide,
            ),
            _AgreementMetadataCell(
              label: 'Resident',
              value: residentLabel,
              showVerticalDivider: wide,
              showBottomDivider: !wide,
            ),
            _AgreementMetadataCell(
              label: 'Accepted',
              value: acceptedLabel,
            ),
          ];
          return Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFD9DEDC)),
            ),
            child: wide
                ? IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: cells
                          .map((cell) => Expanded(child: cell))
                          .toList(growable: false),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: cells,
                  ),
          );
        },
      );
}

class _AgreementMetadataCell extends StatelessWidget {
  const _AgreementMetadataCell({
    required this.label,
    required this.value,
    this.showVerticalDivider = false,
    this.showBottomDivider = false,
  });

  final String label;
  final String value;
  final bool showVerticalDivider;
  final bool showBottomDivider;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          border: Border(
            right: showVerticalDivider
                ? const BorderSide(color: Color(0xFFD9DEDC))
                : BorderSide.none,
            bottom: showBottomDivider
                ? const BorderSide(color: Color(0xFFD9DEDC))
                : BorderSide.none,
          ),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$label: ',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: value),
            ],
          ),
          style: const TextStyle(
            color: Color(0xFF475569),
            fontSize: 11,
            height: 1.35,
          ),
        ),
      );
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

String? _formatDate(String? value) {
  final date = value == null
      ? null
      : DateTime.tryParse(value)
          ?.toUtc()
          .add(const Duration(hours: 5, minutes: 30));
  if (date == null) return null;
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final meridiem = date.hour < 12 ? 'AM' : 'PM';
  return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year}, '
      '${twoDigits(hour)}:${twoDigits(date.minute)} $meridiem';
}
