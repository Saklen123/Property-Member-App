import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/pet_models.dart';
import '../../data/pet_repository.dart';
import 'resident_pet_agreement_page.dart';

class ManagePetsPage extends StatefulWidget {
  const ManagePetsPage({super.key});

  @override
  State<ManagePetsPage> createState() => _ManagePetsPageState();
}

class _ManagePetsPageState extends State<ManagePetsPage> {
  final PetRepository _repository = PetRepository();
  List<ResidentPet> _pets = const [];
  ResidentPetAgreementStatus? _agreementStatus;
  String? _unitId;
  String _unitLabel = '—';
  String? _error;
  String? _agreementError;
  bool _isLoading = true;
  bool _agreementLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _loadPets({bool refreshing = false}) async {
    if (!refreshing) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    setState(() {
      _agreementLoading = true;
      _agreementError = null;
    });
    try {
      final result = await _repository.loadMyPets();
      ResidentPetAgreementStatus? agreementStatus;
      String? agreementError;
      try {
        agreementStatus = await _repository.loadPetAgreementStatus(
          unitId: result.unitId,
        );
      } on PetManagementException catch (error) {
        agreementError = error.message;
      }
      if (!mounted) return;
      setState(() {
        _unitId = result.unitId;
        _unitLabel = result.unitLabel;
        _pets = result.pets;
        _agreementStatus = agreementStatus;
        _agreementError = agreementError;
        _isLoading = false;
        _agreementLoading = false;
        _error = null;
      });
    } on PetManagementException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _agreementLoading = false;
        _error = error.message;
      });
    }
  }

  Future<void> _openForm({ResidentPet? pet}) async {
    final unitId = _unitId;
    if (unitId == null) return;
    final status = _agreementStatus;
    if (_agreementLoading || status == null) {
      _showMessage(
        _agreementError ?? 'Could not verify the pet agreement. Please retry.',
      );
      return;
    }
    if (!status.enablePetOption) {
      _showMessage('Pet registration is disabled by your society.');
      return;
    }
    if (status.hasPublishedAgreement && !status.acceptedCurrentVersion) {
      final acceptedAt = await _openAgreement();
      if (acceptedAt == null || !mounted) return;
      setState(() {
        _agreementStatus = status.withAcceptance(acceptedAt);
      });
    }
    final savedPet = await showModalBottomSheet<ResidentPet>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _PetFormSheet(
        repository: _repository,
        unitId: unitId,
        pet: pet,
      ),
    );
    if (!mounted || savedPet == null) return;
    setState(() {
      final index = _pets.indexWhere((item) => item.id == savedPet.id);
      if (index < 0) {
        _pets = [..._pets, savedPet];
      } else {
        final updated = [..._pets];
        updated[index] = savedPet;
        _pets = updated;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          pet == null ? 'Pet registered successfully.' : 'Pet details updated.',
        ),
      ),
    );
  }

  Future<String?> _openAgreement() async {
    final unitId = _unitId;
    if (unitId == null) return null;
    final acceptedAt = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => ResidentPetAgreementPage(
          unitId: unitId,
          unitLabel: _unitLabel,
        ),
      ),
    );
    if (acceptedAt != null && mounted) {
      _showMessage('Pet agreement accepted.');
    }
    return acceptedAt;
  }

  Future<void> _openDocument(String? url, String title) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      _showMessage('This document link is invalid.');
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) _showMessage('Could not open $title.');
    } on PlatformException catch (error) {
      if (mounted) _showMessage('Could not open $title: ${error.message}');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool get _canManagePets =>
      !_agreementLoading && _agreementStatus?.enablePetOption == true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Manage Pets'),
        actions: [
          if (!_isLoading &&
              _error == null &&
              _unitId != null &&
              _canManagePets)
            IconButton(
              tooltip: 'Add pet',
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _PetErrorState(
                  message: _error!,
                  onRetry: () => _loadPets(),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadPets(refreshing: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      const Text(
                        'Keep your household pet information up to date.',
                        style: TextStyle(
                          color: AppColors.grey,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_agreementLoading)
                        const LinearProgressIndicator(minHeight: 2)
                      else if (_agreementStatus != null)
                        Card(
                          color: AppColors.white,
                          elevation: 0,
                          child: ListTile(
                            leading: Icon(
                              _agreementStatus!.acceptedCurrentVersion
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.description_outlined,
                              color: _agreementStatus!.acceptedCurrentVersion
                                  ? AppColors.success
                                  : AppColors.primary,
                            ),
                            title: const Text(
                              'Pet Agreement',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              _agreementStatus!.acceptedCurrentVersion
                                  ? 'Accepted'
                                  : _agreementStatus!.hasPublishedAgreement
                                      ? 'Review and accept the current version'
                                      : 'No agreement published',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: _openAgreement,
                          ),
                        )
                      else if (_agreementError != null)
                        Card(
                          color: AppColors.redTint,
                          elevation: 0,
                          child: ListTile(
                            title: const Text('Could not load Pet Agreement'),
                            subtitle: Text(_agreementError!),
                            trailing: IconButton(
                              tooltip: 'Retry',
                              onPressed: () => _loadPets(refreshing: true),
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ),
                        ),
                      if (_agreementLoading ||
                          _agreementStatus != null ||
                          _agreementError != null)
                        const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Registered pets',
                              style: TextStyle(
                                color: AppColors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${_pets.length}',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_pets.isEmpty)
                        _PetEmptyState(onAdd: () => _openForm())
                      else
                        ..._pets.map(
                          (pet) => _PetCard(
                            pet: pet,
                            onEdit: () => _openForm(pet: pet),
                            onOpenDocument: _openDocument,
                          ),
                        ),
                    ],
                  ),
                ),
      floatingActionButton:
          !_isLoading && _error == null && _unitId != null && _canManagePets
              ? FloatingActionButton.extended(
                  onPressed: () => _openForm(),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Pet'),
                )
              : null,
    );
  }
}

class _PetCard extends StatelessWidget {
  const _PetCard({
    required this.pet,
    required this.onEdit,
    required this.onOpenDocument,
  });

  final ResidentPet pet;
  final VoidCallback onEdit;
  final Future<void> Function(String? url, String title) onOpenDocument;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PetAvatar(photoUrl: pet.photoUrl, size: 62),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (pet.species?.isNotEmpty == true) pet.species!,
                        pet.breed,
                      ].join(' • '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),
                    _VaccinationBadge(vaccinated: pet.vaccinated),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (pet.color?.isNotEmpty == true)
                _PetInfoChip(
                  icon: Icons.palette_outlined,
                  label: pet.color!,
                ),
              if (pet.gender != null)
                _PetInfoChip(
                  icon: Icons.wc_outlined,
                  label: pet.gender == 'MALE' ? 'Male' : 'Female',
                ),
              if (pet.dob != null)
                _PetInfoChip(
                  icon: Icons.cake_outlined,
                  label: _formatPetDate(pet.dob),
                ),
            ],
          ),
          if (pet.info?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Text(
              pet.info!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.lightGrey),
          const SizedBox(height: 11),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PetDocumentChip(
                label: 'Vaccination cert',
                url: pet.vaccinationCertUrl,
                onTap: () => onOpenDocument(
                  pet.vaccinationCertUrl,
                  'vaccination certificate',
                ),
              ),
              _PetDocumentChip(
                label: 'Adoption cert',
                url: pet.adoptionCertUrl,
                onTap: () => onOpenDocument(
                  pet.adoptionCertUrl,
                  'adoption certificate',
                ),
              ),
              _PetDocumentChip(
                label: 'Neuter cert',
                url: pet.neuterCertUrl,
                onTap: () => onOpenDocument(
                  pet.neuterCertUrl,
                  'neuter certificate',
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.lightGrey),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PetAvatar extends StatelessWidget {
  const _PetAvatar({required this.photoUrl, required this.size});

  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    if (url != null && url.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder(),
        ),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.greenTint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.pets_rounded,
          color: AppColors.success,
          size: 30,
        ),
      );
}

class _VaccinationBadge extends StatelessWidget {
  const _VaccinationBadge({required this.vaccinated});

  final bool vaccinated;

  @override
  Widget build(BuildContext context) {
    final color = vaccinated ? AppColors.success : AppColors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        vaccinated ? 'Vaccinated' : 'Not vaccinated',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PetInfoChip extends StatelessWidget {
  const _PetInfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.slateTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.grey),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetDocumentChip extends StatelessWidget {
  const _PetDocumentChip({
    required this.label,
    required this.url,
    required this.onTap,
  });

  final String label;
  final String? url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final available = url?.isNotEmpty == true;
    final color = available ? AppColors.success : AppColors.grey;
    return InkWell(
      onTap: available ? onTap : null,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: available ? AppColors.greenTint : AppColors.slateTint,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              available ? Icons.description_outlined : Icons.circle,
              size: 13,
              color: color,
            ),
            const SizedBox(width: 5),
            Text(
              available ? label : 'No ${label.toLowerCase()}',
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PetEmptyState extends StatelessWidget {
  const _PetEmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.pets_rounded, color: AppColors.grey, size: 44),
          const SizedBox(height: 12),
          const Text(
            'No pets registered for your unit yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.grey, fontSize: 13),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Pet'),
          ),
        ],
      ),
    );
  }
}

class _PetErrorState extends StatelessWidget {
  const _PetErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.pets_outlined, color: AppColors.grey, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PetFormSheet extends StatefulWidget {
  const _PetFormSheet({
    required this.repository,
    required this.unitId,
    this.pet,
  });

  final PetRepository repository;
  final String unitId;
  final ResidentPet? pet;

  @override
  State<_PetFormSheet> createState() => _PetFormSheetState();
}

class _PetFormSheetState extends State<_PetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _speciesController;
  late final TextEditingController _breedController;
  late final TextEditingController _colorController;
  late final TextEditingController _infoController;
  String? _gender;
  DateTime? _dob;
  bool _vaccinated = false;
  PlatformFile? _photo;
  PlatformFile? _vaccinationCertificate;
  PlatformFile? _adoptionCertificate;
  PlatformFile? _neuterCertificate;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final pet = widget.pet;
    _nameController = TextEditingController(text: pet?.name ?? '');
    _speciesController = TextEditingController(text: pet?.species ?? '');
    _breedController = TextEditingController(text: pet?.breed ?? '');
    _colorController = TextEditingController(text: pet?.color ?? '');
    _infoController = TextEditingController(text: pet?.info ?? '');
    _gender = pet?.gender;
    _dob = pet?.dob == null ? null : DateTime.tryParse(pet!.dob!);
    _vaccinated = pet?.vaccinated ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _speciesController.dispose();
    _breedController.dispose();
    _colorController.dispose();
    _infoController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.image,
      );
      if (files.isEmpty || !mounted) return;
      setState(() {
        _photo = files.first;
        _error = null;
      });
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not select photo: ${error.message}');
      }
    }
  }

  Future<void> _pickCertificate(String type) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      );
      if (files.isEmpty || !mounted) return;
      setState(() {
        switch (type) {
          case 'vaccination':
            _vaccinationCertificate = files.first;
          case 'adoption':
            _adoptionCertificate = files.first;
          case 'neuter':
            _neuterCertificate = files.first;
        }
        _error = null;
      });
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not select document: ${error.message}');
      }
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: _dob == null || _dob!.isAfter(now) ? now : _dob!,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Pet date of birth',
    );
    if (value == null || !mounted) return;
    setState(() => _dob = value);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final input = PetFormInput(
      name: _nameController.text,
      species: _speciesController.text,
      breed: _breedController.text,
      color: _colorController.text,
      gender: _gender,
      dob: _dob == null ? null : _dateOnly(_dob!),
      vaccinated: _vaccinated,
      info: _infoController.text,
      photo: _photo == null ? null : PetUploadFile.fromPlatformFile(_photo!),
      vaccinationCertificate: _vaccinationCertificate == null
          ? null
          : PetUploadFile.fromPlatformFile(_vaccinationCertificate!),
      adoptionCertificate: _adoptionCertificate == null
          ? null
          : PetUploadFile.fromPlatformFile(_adoptionCertificate!),
      neuterCertificate: _neuterCertificate == null
          ? null
          : PetUploadFile.fromPlatformFile(_neuterCertificate!),
    );
    try {
      final pet = widget.pet;
      final saved = pet == null
          ? await widget.repository.createPet(
              unitId: widget.unitId,
              input: input,
            )
          : await widget.repository.updatePet(
              existingPet: pet,
              input: input,
            );
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on PetManagementException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _isSaving = false;
        });
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _error = 'Could not read the selected file: ${error.message}';
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: FractionallySizedBox(
        heightFactor: 0.94,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
                child: Row(
                  children: [
                    Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        color: AppColors.greenTint,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.pets_rounded,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        pet == null ? 'Add New Pet' : 'Edit Pet',
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                    children: [
                      _FilePickerField(
                        label: 'Pet photo',
                        selectedFile: _photo,
                        existingUrl: pet?.photoUrl,
                        onPick: _pickPhoto,
                        onClear: _photo == null
                            ? null
                            : () => setState(() => _photo = null),
                      ),
                      const SizedBox(height: 14),
                      _textField(
                        controller: _nameController,
                        label: 'Pet name',
                        isRequired: true,
                        maxLength: 80,
                      ),
                      const SizedBox(height: 12),
                      _textField(
                        controller: _speciesController,
                        label: 'Pet type',
                        isRequired: true,
                        maxLength: 40,
                        hint: 'e.g. Dog, Cat',
                      ),
                      const SizedBox(height: 12),
                      _textField(
                        controller: _breedController,
                        label: 'Pet breed',
                        isRequired: true,
                        maxLength: 80,
                      ),
                      const SizedBox(height: 12),
                      _textField(
                        controller: _colorController,
                        label: 'Pet color',
                        isRequired: true,
                        maxLength: 40,
                      ),
                      const SizedBox(height: 12),
                      _dateField(),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _gender,
                        decoration: _decoration('Pet gender'),
                        hint: const Text('Select gender'),
                        items: const [
                          DropdownMenuItem(
                            value: 'MALE',
                            child: Text('Male'),
                          ),
                          DropdownMenuItem(
                            value: 'FEMALE',
                            child: Text('Female'),
                          ),
                        ],
                        validator: (value) =>
                            value == null ? 'Select pet gender.' : null,
                        onChanged: (value) => setState(() => _gender = value),
                      ),
                      const SizedBox(height: 12),
                      _vaccinationField(),
                      const SizedBox(height: 12),
                      _textField(
                        controller: _infoController,
                        label: 'Pet info',
                        isRequired: true,
                        maxLength: 1000,
                        maxLines: 4,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Documents (optional)',
                        style: TextStyle(
                          color: AppColors.black,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _FilePickerField(
                        label: 'Vaccination certificate',
                        selectedFile: _vaccinationCertificate,
                        existingUrl: pet?.vaccinationCertUrl,
                        onPick: () => _pickCertificate('vaccination'),
                        onClear: _vaccinationCertificate == null
                            ? null
                            : () => setState(
                                  () => _vaccinationCertificate = null,
                                ),
                      ),
                      const SizedBox(height: 10),
                      _FilePickerField(
                        label: 'Adoption certificate',
                        selectedFile: _adoptionCertificate,
                        existingUrl: pet?.adoptionCertUrl,
                        onPick: () => _pickCertificate('adoption'),
                        onClear: _adoptionCertificate == null
                            ? null
                            : () => setState(
                                  () => _adoptionCertificate = null,
                                ),
                      ),
                      const SizedBox(height: 10),
                      _FilePickerField(
                        label: 'Neuter certificate',
                        selectedFile: _neuterCertificate,
                        existingUrl: pet?.neuterCertUrl,
                        onPick: () => _pickCertificate('neuter'),
                        onClear: _neuterCertificate == null
                            ? null
                            : () => setState(() => _neuterCertificate = null),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSaving ? null : _submit,
                        child: _isSaving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(pet == null ? 'Add Pet' : 'Save Changes'),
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

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required bool isRequired,
    required int maxLength,
    String? hint,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLength: maxLength,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: _decoration(label).copyWith(hintText: hint),
      validator: isRequired
          ? (value) => value == null || value.trim().isEmpty
              ? '$label is required.'
              : null
          : null,
    );
  }

  Widget _dateField() {
    return InkWell(
      onTap: _pickDob,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: _decoration('Date of birth (optional)').copyWith(
          suffixIcon: _dob == null
              ? const Icon(Icons.calendar_today_outlined, size: 18)
              : IconButton(
                  tooltip: 'Clear date',
                  onPressed: () => setState(() => _dob = null),
                  icon: const Icon(Icons.close, size: 18),
                ),
        ),
        child: Text(
          _dob == null ? 'Select date' : _formatPetDate(_dateOnly(_dob!)),
          style: TextStyle(
            color: _dob == null ? AppColors.grey : AppColors.black,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _vaccinationField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Vaccination status',
              style: TextStyle(
                color: AppColors.black,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            _vaccinated ? 'Vaccinated' : 'Not vaccinated',
            style: TextStyle(
              color: _vaccinated ? AppColors.success : AppColors.grey,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          Switch.adaptive(
            value: _vaccinated,
            activeTrackColor: AppColors.success,
            onChanged: (value) => setState(() => _vaccinated = value),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      );
}

class _FilePickerField extends StatelessWidget {
  const _FilePickerField({
    required this.label,
    required this.selectedFile,
    required this.existingUrl,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final PlatformFile? selectedFile;
  final String? existingUrl;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final selected = selectedFile?.name;
    final hasExisting = existingUrl?.isNotEmpty == true;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 8, 11),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.attach_file_rounded,
            color: AppColors.grey,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  selected ??
                      (hasExisting ? 'Current file saved' : 'No file selected'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          if (onClear != null)
            IconButton(
              tooltip: 'Clear selected file',
              onPressed: onClear,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18),
            ),
          TextButton(
            onPressed: onPick,
            child:
                Text(selected == null && !hasExisting ? 'Choose' : 'Replace'),
          ),
        ],
      ),
    );
  }
}

String _dateOnly(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _formatPetDate(String? value) {
  if (value == null || value.isEmpty) return '—';
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
