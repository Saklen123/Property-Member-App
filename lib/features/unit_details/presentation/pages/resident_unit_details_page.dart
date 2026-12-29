import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../parking/data/parking_models.dart';
import '../../../pets/data/pet_models.dart';
import '../../../pets/presentation/pages/manage_pets_page.dart';
import '../../../user_agreement/presentation/pages/resident_user_agreement_page.dart';
import '../../../staff_manager/data/staff_manager_repository.dart';
import '../../data/unit_details_models.dart';
import '../../data/unit_details_repository.dart';

class ResidentUnitDetailsPage extends StatefulWidget {
  const ResidentUnitDetailsPage({super.key});

  @override
  State<ResidentUnitDetailsPage> createState() =>
      _ResidentUnitDetailsPageState();
}

class _ResidentUnitDetailsPageState extends State<ResidentUnitDetailsPage> {
  final UnitDetailsRepository _repository = UnitDetailsRepository();
  ResidentUnitDetails? _details;
  String? _error;
  bool _isLoading = true;
  final Set<String> _expandedSections = {
    'unit-members',
    'family-members',
    'vehicles',
    'staff',
    'documents',
    'pets',
  };
  final Set<String> _downloading = {};

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _loadDetails({bool refreshing = false}) async {
    if (!refreshing) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final details = await _repository.loadMyUnitDetails();
      if (!mounted) return;
      setState(() {
        _details = details;
        _isLoading = false;
        _error = null;
      });
    } on UnitDetailsException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.message;
      });
    }
  }

  void _toggle(String key) {
    setState(() {
      if (!_expandedSections.add(key)) _expandedSections.remove(key);
    });
  }

  Future<void> _openManagePets() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ManagePetsPage(),
      ),
    );
    if (mounted) await _loadDetails(refreshing: true);
  }

  Future<void> _openUserAgreement() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ResidentUserAgreementPage(),
      ),
    );
  }

  Future<void> _downloadDocument(ResidentUnitDocument document) async {
    if (!_downloading.add(document.id)) return;
    setState(() {});
    try {
      final file = await _repository.downloadDocument(document);
      if (!mounted) return;
      final savedUri = await FilePicker.saveFile(
        fileName: file.fileName,
        bytes: file.bytes,
        mimeType: file.contentType,
      );
      if (!mounted || savedUri == null) return;
      _showMessage('${file.fileName} saved.');
    } on UnitDetailsException catch (error) {
      if (mounted) _showMessage(error.message);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not save document: ${error.message}');
      }
    } finally {
      if (mounted) {
        setState(() => _downloading.remove(document.id));
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Personal Details'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _UnitDetailsError(
                  message: _error!,
                  onRetry: () => _loadDetails(),
                )
              : details == null
                  ? _UnitDetailsError(
                      message:
                          'Unable to load your unit. Make sure your resident account has an active unit.',
                      onRetry: () => _loadDetails(),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _loadDetails(refreshing: true),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        children: [
                          _UnitSummaryCard(unit: details.unit),
                          const SizedBox(height: 16),
                          _memberSection(
                            key: 'unit-members',
                            title: 'Unit Members',
                            icon: Icons.people_outline_rounded,
                            members: details.unitMembers,
                            emptyMessage: 'No unit members.',
                            unitIdentifier: details.unit.identifier,
                          ),
                          _memberSection(
                            key: 'family-members',
                            title: 'Family Members',
                            icon: Icons.family_restroom_rounded,
                            members: details.familyMembers,
                            emptyMessage: 'No family members.',
                            isFamily: true,
                            unitIdentifier: details.unit.identifier,
                          ),
                          _vehiclesSection(details),
                          _staffSection(details),
                          _documentsSection(details),
                          _petsSection(details),
                          Card(
                            color: AppColors.white,
                            elevation: 0,
                            child: ListTile(
                              leading: const Icon(
                                Icons.description_outlined,
                                color: AppColors.primary,
                              ),
                              title: const Text(
                                'User Agreement',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: const Text(
                                'Review your society agreement',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: _openUserAgreement,
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }

  Widget _memberSection({
    required String key,
    required String title,
    required IconData icon,
    required List<ResidentUnitMember> members,
    required String emptyMessage,
    required String unitIdentifier,
    bool isFamily = false,
  }) {
    return _ExpandableSection(
      title: title,
      count: members.length,
      icon: icon,
      expanded: _expandedSections.contains(key),
      onToggle: () => _toggle(key),
      child: members.isEmpty
          ? _SectionEmpty(message: emptyMessage)
          : Column(
              children: members
                  .map(
                    (member) => _MemberRow(
                      member: member,
                      unitIdentifier: unitIdentifier,
                      isFamily: isFamily,
                    ),
                  )
                  .toList(growable: false),
            ),
    );
  }

  Widget _vehiclesSection(ResidentUnitDetails details) {
    final items = <ResidentParkingItem>[
      ...details.slots.map(ResidentParkingItem.fromSlot),
      ...details.bikes.map(ResidentParkingItem.fromBike),
    ];
    return _ExpandableSection(
      title: 'Vehicles',
      count: items.length,
      icon: Icons.local_parking_outlined,
      expanded: _expandedSections.contains('vehicles'),
      disabled: items.isEmpty,
      onToggle: () => _toggle('vehicles'),
      child: items.isEmpty
          ? const _SectionEmpty(message: 'No vehicles registered.')
          : Column(
              children: items
                  .map((item) => _VehicleRow(item: item))
                  .toList(growable: false),
            ),
    );
  }

  Widget _staffSection(ResidentUnitDetails details) {
    return _ExpandableSection(
      title: 'Staff',
      count: details.staff.length,
      icon: Icons.handyman_outlined,
      expanded: _expandedSections.contains('staff'),
      onToggle: () => _toggle('staff'),
      child: details.staff.isEmpty
          ? const _SectionEmpty(
              message: 'No resident staff assigned to this unit yet.',
            )
          : Column(
              children: details.staff
                  .map((member) => _StaffRow(member: member))
                  .toList(growable: false),
            ),
    );
  }

  Widget _documentsSection(ResidentUnitDetails details) {
    return _ExpandableSection(
      title: 'Documents',
      count: details.documents.length,
      icon: Icons.folder_open_outlined,
      expanded: _expandedSections.contains('documents'),
      disabled: details.documents.isEmpty,
      onToggle: () => _toggle('documents'),
      child: details.documents.isEmpty
          ? const _SectionEmpty(message: 'No documents available.')
          : Column(
              children: details.documents
                  .map(
                    (document) => _DocumentRow(
                      document: document,
                      isDownloading: _downloading.contains(document.id),
                      onTap: () => _downloadDocument(document),
                    ),
                  )
                  .toList(growable: false),
            ),
    );
  }

  Widget _petsSection(ResidentUnitDetails details) {
    return _ExpandableSection(
      title: 'Pets',
      count: details.pets.length,
      icon: Icons.pets_outlined,
      expanded: _expandedSections.contains('pets'),
      onToggle: () => _toggle('pets'),
      child: Column(
        children: [
          if (details.pets.isEmpty)
            const _SectionEmpty(message: 'No pets registered.')
          else
            ...details.pets.map(
              (pet) => _PetRow(
                pet: pet,
                onManage: _openManagePets,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _openManagePets,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(
                  details.pets.isEmpty ? 'Add New Pet' : 'Manage Pets',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitSummaryCard extends StatelessWidget {
  const _UnitSummaryCard({required this.unit});

  final ResidentUnit unit;

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      if (unit.unitType?.isNotEmpty == true) unit.unitType!,
      if (unit.floor != null) 'Floor ${unit.floor}',
      if (unit.areaSqft != null) '${_formatNumber(unit.areaSqft!)} sqft',
    ];
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.apartment_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unit.identifier,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    details.join('  •  '),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.title,
    required this.count,
    required this.icon,
    required this.expanded,
    required this.onToggle,
    required this.child,
    this.disabled = false,
  });

  final String title;
  final int count;
  final IconData icon;
  final bool expanded;
  final bool disabled;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: disabled ? null : onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    height: 34,
                    width: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: AppColors.primary),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      '$title ($count)',
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.grey,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1, color: AppColors.lightGrey),
            child,
          ],
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.unitIdentifier,
    required this.isFamily,
  });

  final ResidentUnitMember member;
  final String unitIdentifier;
  final bool isFamily;

  @override
  Widget build(BuildContext context) {
    final statusColor =
        member.approval == 'APPROVED' ? AppColors.success : AppColors.iconAmber;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.primaryTint,
            child: Text(
              member.name.isEmpty ? '?' : member.name[0].toUpperCase(),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (member.isCommittee) ...[
                      const SizedBox(width: 6),
                      const _SmallBadge(
                        label: 'Committee',
                        color: AppColors.success,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  isFamily
                      ? member.email
                      : '$unitIdentifier, ${member.relationship}\n'
                          '${member.email}'
                          '${member.designation?.isNotEmpty == true ? ' · ${member.designation}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 10.5,
                    height: 1.4,
                  ),
                ),
                if (!isFamily && member.phone?.isNotEmpty == true) ...[
                  const SizedBox(height: 2),
                  Text(
                    member.phone!,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _SmallBadge(
            label: _title(member.approval),
            color: statusColor,
          ),
        ],
      ),
    );
  }
}

class _VehicleRow extends StatelessWidget {
  const _VehicleRow({required this.item});

  final ResidentParkingItem item;

  @override
  Widget build(BuildContext context) {
    final icon = item.vehicleType == ParkingVehicleType.twoWheeler
        ? Icons.two_wheeler_rounded
        : Icons.directions_car_outlined;
    final description = [
      item.vehicleType.label,
      if (item.makeModel != '—') item.makeModel,
      if (item.rfid != '—') 'RFID: ${item.rfid}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    if (item.slotLabel != '—') item.slotLabel,
                    if (item.registrationNumber != '—') item.registrationNumber,
                  ].join(' · ').isEmpty
                      ? 'No plate'
                      : [
                          if (item.slotLabel != '—') item.slotLabel,
                          if (item.registrationNumber != '—')
                            item.registrationNumber,
                        ].join(' · '),
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (item.ownerName != '—') ...[
                  const SizedBox(height: 2),
                  Text(
                    item.ownerName,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 10.5,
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

class _StaffRow extends StatelessWidget {
  const _StaffRow({required this.member});

  final ResidentStaffMember member;

  @override
  Widget build(BuildContext context) {
    final color = switch (member.status) {
      'ACTIVE' => AppColors.success,
      'TEMPORARY' => AppColors.iconAmber,
      'BLACKLISTED' => AppColors.error,
      _ => AppColors.grey,
    };
    final details = [
      if (member.designation?.isNotEmpty == true) member.designation!,
      if (member.phone?.isNotEmpty == true) member.phone!,
      if (member.startDate.isNotEmpty) _formatDate(member.startDate),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.slateTint,
            child: Icon(Icons.person_outline_rounded,
                size: 18, color: AppColors.grey),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    details,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _SmallBadge(label: _title(member.status), color: color),
        ],
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    required this.document,
    required this.isDownloading,
    required this.onTap,
  });

  final ResidentUnitDocument document;
  final bool isDownloading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (document.description?.isNotEmpty == true) document.description!,
      if (document.uploadedByName.isNotEmpty)
        'Uploaded by ${document.uploadedByName}',
      _formatDate(document.updatedAt),
    ].join(' · ');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          color: AppColors.blueTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.description_outlined,
          size: 19,
          color: AppColors.iconBlue,
        ),
      ),
      title: Text(
        document.fileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.black,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: meta.isEmpty
          ? null
          : Text(
              meta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.grey, fontSize: 10),
            ),
      trailing: isDownloading
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : IconButton(
              tooltip: 'Save document',
              onPressed: onTap,
              icon: const Icon(Icons.download_outlined),
            ),
      onTap: isDownloading ? null : onTap,
    );
  }
}

class _PetRow extends StatelessWidget {
  const _PetRow({
    required this.pet,
    required this.onManage,
  });

  final ResidentPet pet;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (pet.species?.isNotEmpty == true) pet.species,
      pet.breed,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: pet.photoUrl?.isNotEmpty == true
                ? Image.network(
                    pet.photoUrl!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _petPlaceholder(),
                  )
                : _petPlaceholder(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet.name,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  details,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          if (pet.vaccinated)
            const _SmallBadge(label: 'Vaccinated', color: AppColors.success),
          IconButton(
            tooltip: 'Manage pets',
            onPressed: onManage,
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _petPlaceholder() => Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: AppColors.slateTint,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.pets_outlined, color: AppColors.grey, size: 20),
      );
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SectionEmpty extends StatelessWidget {
  const _SectionEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          message,
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
      ),
    );
  }
}

class _UnitDetailsError extends StatelessWidget {
  const _UnitDetailsError({required this.message, required this.onRetry});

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
            const Icon(
              Icons.apartment_outlined,
              color: AppColors.grey,
              size: 44,
            ),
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

String _title(String value) {
  if (value.isEmpty) return value;
  return value
      .toLowerCase()
      .split('_')
      .map((part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _formatDate(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

String _formatNumber(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : '$value';
