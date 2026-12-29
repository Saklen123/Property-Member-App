import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/widgets/in_app_file_preview.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../data/society_admin_pets_repository.dart';
import '../../../data/society_admin_api.dart';
import 'society_admin_pet_agreement_page.dart';

class SocietyAdminPetsPage extends StatefulWidget {
  const SocietyAdminPetsPage({
    super.key,
    this.repository,
  });

  final SocietyAdminPetsRepository? repository;

  @override
  State<SocietyAdminPetsPage> createState() => _SocietyAdminPetsPageState();
}

class _SocietyAdminPetsPageState extends State<SocietyAdminPetsPage> {
  late final SocietyAdminPetsRepository _repository;
  final _searchController = TextEditingController();
  List<SocietyAdminRegisteredPet> _pets = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminPetsRepository();
    _loadPets();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPets() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pets = await _repository.loadPets();
      if (!mounted) return;
      setState(() {
        _pets = pets;
        _loading = false;
      });
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  List<SocietyAdminRegisteredPet> get _filteredPets {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _pets;
    return _pets.where((row) {
      final pet = row.pet;
      return [
        pet.name,
        pet.species,
        pet.breed,
        pet.color,
        row.ownerName,
        row.residenceAddress,
      ].whereType<String>().any(
            (value) => value.toLowerCase().contains(query),
          );
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final pets = _filteredPets;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Manage Pets'),
        actions: [
          IconButton(
            tooltip: 'Pet agreement',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SocietyAdminPetAgreementPage(),
              ),
            ),
            icon: const Icon(Icons.description_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadPets,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? _PetsError(message: _error!, onRetry: _loadPets)
              : RefreshIndicator(
                  onRefresh: _loadPets,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: AppColors.white,
                        elevation: 0,
                        child: ListTile(
                          leading: const Icon(
                            Icons.pets_outlined,
                            color: AppColors.primary,
                          ),
                          title: const Text('Registered pets'),
                          subtitle: const Text('Society-wide,  '),
                          trailing: Text(
                            '${_pets.length}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search pets, owners, or units',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: AppColors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.lightGrey),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (pets.isEmpty)
                        _PetsEmpty(
                          message: _searchController.text.trim().isEmpty
                              ? 'No pets are registered in this society.'
                              : 'No pets match your search.',
                        )
                      else
                        for (final row in pets) _RegisteredPetCard(row: row),
                    ],
                  ),
                ),
    );
  }
}

class _RegisteredPetCard extends StatelessWidget {
  const _RegisteredPetCard({required this.row});

  final SocietyAdminRegisteredPet row;

  @override
  Widget build(BuildContext context) {
    final pet = row.pet;
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PetPhoto(url: pet.photoUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pet.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        pet.vaccinated ? 'Vaccinated' : 'Not vaccinated',
                        style: TextStyle(
                          color: pet.vaccinated
                              ? AppColors.success
                              : AppColors.error,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (pet.species?.isNotEmpty == true) pet.species!,
                      pet.breed,
                      if (pet.color?.isNotEmpty == true) pet.color!,
                    ].join(' · '),
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PetDetail(label: 'Owner', value: row.ownerName),
                  _PetDetail(label: 'Residence', value: row.residenceAddress),
                  if (pet.gender != null)
                    _PetDetail(label: 'Gender', value: pet.gender!),
                  if (pet.dob != null)
                    _PetDetail(label: 'Date of birth', value: pet.dob!),
                  if (pet.info?.isNotEmpty == true)
                    _PetDetail(label: 'Notes', value: pet.info!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PetPhoto extends StatelessWidget {
  const _PetPhoto({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final photo = url;
    if (photo == null || photo.isEmpty) {
      return const CircleAvatar(
        radius: 27,
        backgroundColor: AppColors.primaryTint,
        child: Icon(Icons.pets_outlined, color: AppColors.primary),
      );
    }
    return ClipOval(
      child: InkWell(
        onTap: () => showInAppFilePreview(context, photo, title: 'Pet photo'),
        child: Image.network(
          photo,
          width: 54,
          height: 54,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.primaryTint,
            child: Icon(Icons.pets_outlined, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

class _PetDetail extends StatelessWidget {
  const _PetDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          '$label: $value',
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
      );
}

class _PetsEmpty extends StatelessWidget {
  const _PetsEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey),
            ),
          ),
        ),
      );
}

class _PetsError extends StatelessWidget {
  const _PetsError({required this.message, required this.onRetry});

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
