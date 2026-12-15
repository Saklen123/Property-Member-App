import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../data/society_admin_parking_models.dart';
import '../../data/society_admin_parking_repository.dart';

class SocietyAdminParkingPage extends StatefulWidget {
  const SocietyAdminParkingPage({
    super.key,
    this.repository,
  });

  final SocietyAdminParkingRepository? repository;

  @override
  State<SocietyAdminParkingPage> createState() =>
      _SocietyAdminParkingPageState();
}

class _SocietyAdminParkingPageState extends State<SocietyAdminParkingPage> {
  late final SocietyAdminParkingRepository _repository;
  final _searchController = TextEditingController();
  late Future<SocietyAdminParkingData> _data;
  String? _floorId;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminParkingRepository();
    _data = _repository.loadParking();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadParking();
    setState(() => _data = future);
    try {
      await future;
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_errorMessage(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Parking'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.accentLight,
              tabs: [
                Tab(text: 'Slots'),
                Tab(text: 'Cars'),
                Tab(text: 'Bikes'),
              ],
            ),
          ),
          body: FutureBuilder<SocietyAdminParkingData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _ParkingError(
                  message: _errorMessage(snapshot.error!),
                  onRetry: _reload,
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }

              final data = snapshot.data!;
              return TabBarView(
                children: [
                  _ParkingSlotsList(
                    data: data,
                    floorId: _floorId,
                    searchController: _searchController,
                    onFloorChanged: (id) => setState(() => _floorId = id),
                    onSearchChanged: () => setState(() {}),
                    onRefresh: _reload,
                  ),
                  _ParkingSlotsList(
                    data: data,
                    floorId: _floorId,
                    searchController: _searchController,
                    carsOnly: true,
                    onFloorChanged: (id) => setState(() => _floorId = id),
                    onSearchChanged: () => setState(() {}),
                    onRefresh: _reload,
                  ),
                  _ParkingBikesList(
                    data: data,
                    floorId: _floorId,
                    searchController: _searchController,
                    onFloorChanged: (id) => setState(() => _floorId = id),
                    onSearchChanged: () => setState(() {}),
                    onRefresh: _reload,
                  ),
                ],
              );
            },
          ),
        ),
      );
}

class _ParkingSlotsList extends StatelessWidget {
  const _ParkingSlotsList({
    required this.data,
    required this.floorId,
    required this.searchController,
    required this.onFloorChanged,
    required this.onSearchChanged,
    required this.onRefresh,
    this.carsOnly = false,
  });

  final SocietyAdminParkingData data;
  final String? floorId;
  final TextEditingController searchController;
  final ValueChanged<String?> onFloorChanged;
  final VoidCallback onSearchChanged;
  final Future<void> Function() onRefresh;
  final bool carsOnly;

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.trim().toLowerCase();
    final slots = data.slots.where((slot) {
      if (floorId != null && slot.floorId != floorId) return false;
      if (carsOnly && slot.assignment?.vehicleType != '4_WHEELER') {
        return false;
      }
      if (query.isEmpty) return true;
      final assignment = slot.assignment;
      return [
        slot.slotNo,
        slot.floorLabel,
        slot.comment,
        assignment?.unitLabel,
        assignment?.memberName,
        assignment?.residentName,
        assignment?.vehicleNo,
        assignment?.makeModel,
      ].whereType<String>().any(
            (value) => value.toLowerCase().contains(query),
          );
    }).toList(growable: false);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _ParkingSummary(
            title: carsOnly ? 'Registered car slots' : 'Parking slots',
            count: slots.length,
            detail: carsOnly
                ? 'Read-only vehicle records'
                : '${slots.where((slot) => slot.assignment != null).length} assigned',
          ),
          const SizedBox(height: 14),
          _ParkingFilters(
            data: data,
            floorId: floorId,
            searchController: searchController,
            onFloorChanged: onFloorChanged,
            onSearchChanged: onSearchChanged,
          ),
          const SizedBox(height: 12),
          if (slots.isEmpty)
            _ParkingEmpty(
              message: carsOnly
                  ? 'No car parking records found.'
                  : 'No parking slots found.',
            )
          else
            for (final slot in slots) _ParkingSlotCard(slot: slot),
        ],
      ),
    );
  }
}

class _ParkingBikesList extends StatelessWidget {
  const _ParkingBikesList({
    required this.data,
    required this.floorId,
    required this.searchController,
    required this.onFloorChanged,
    required this.onSearchChanged,
    required this.onRefresh,
  });

  final SocietyAdminParkingData data;
  final String? floorId;
  final TextEditingController searchController;
  final ValueChanged<String?> onFloorChanged;
  final VoidCallback onSearchChanged;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.trim().toLowerCase();
    final bikes = data.bikes.where((bike) {
      if (floorId != null && bike.floorId != floorId) return false;
      if (query.isEmpty) return true;
      return [
        bike.floorLabel,
        bike.unitLabel,
        bike.memberName,
        bike.vehicleNo,
        bike.makeModel,
        bike.color,
        bike.stickerNo,
        bike.rfid,
      ].whereType<String>().any(
            (value) => value.toLowerCase().contains(query),
          );
    }).toList(growable: false);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _ParkingSummary(
            title: 'Registered bikes',
            count: bikes.length,
            detail: 'Read-only vehicle records',
          ),
          const SizedBox(height: 14),
          _ParkingFilters(
            data: data,
            floorId: floorId,
            searchController: searchController,
            onFloorChanged: onFloorChanged,
            onSearchChanged: onSearchChanged,
          ),
          const SizedBox(height: 12),
          if (bikes.isEmpty)
            const _ParkingEmpty(message: 'No bike parking records found.')
          else
            for (final bike in bikes) _ParkingBikeCard(bike: bike),
        ],
      ),
    );
  }
}

class _ParkingFilters extends StatelessWidget {
  const _ParkingFilters({
    required this.data,
    required this.floorId,
    required this.searchController,
    required this.onFloorChanged,
    required this.onSearchChanged,
  });

  final SocietyAdminParkingData data;
  final String? floorId;
  final TextEditingController searchController;
  final ValueChanged<String?> onFloorChanged;
  final VoidCallback onSearchChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            onChanged: (_) => onSearchChanged(),
            decoration: InputDecoration(
              hintText: 'Search slot, unit, vehicle, or owner',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.lightGrey),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All floors'),
                    selected: floorId == null,
                    onSelected: (_) => onFloorChanged(null),
                  ),
                ),
                for (final floor in data.floors)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(floor.label),
                      selected: floorId == floor.id,
                      onSelected: (_) => onFloorChanged(floor.id),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
}

class _ParkingSummary extends StatelessWidget {
  const _ParkingSummary({
    required this.title,
    required this.count,
    required this.detail,
  });

  final String title;
  final int count;
  final String detail;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: ListTile(
          leading: const Icon(
            Icons.local_parking_rounded,
            color: AppColors.primary,
          ),
          title: Text(title),
          subtitle: Text(detail),
          trailing: Text(
            '$count',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

class _ParkingSlotCard extends StatelessWidget {
  const _ParkingSlotCard({required this.slot});

  final SocietyAdminParkingSlot slot;

  @override
  Widget build(BuildContext context) {
    final assignment = slot.assignment;
    return _ParkingRecordCard(
      icon: assignment?.vehicleType == '2_WHEELER'
          ? Icons.two_wheeler_rounded
          : Icons.directions_car_rounded,
      title: 'Slot ${slot.slotNo}',
      subtitle: [
        slot.floorLabel,
        if (assignment != null) 'Unit ${assignment.unitLabel}',
      ].whereType<String>().where((text) => text.isNotEmpty).join(' · '),
      status: assignment == null ? 'AVAILABLE' : 'ASSIGNED',
      details: [
        if (assignment?.vehicleNo?.isNotEmpty == true)
          'Vehicle: ${assignment!.vehicleNo}',
        if (assignment?.vehicleType?.isNotEmpty == true)
          'Type: ${_vehicleType(assignment!.vehicleType!)}',
        if (assignment?.memberName?.isNotEmpty == true)
          'Resident: ${assignment!.memberName}',
        if (assignment?.residentName?.isNotEmpty == true &&
            assignment!.residentName != assignment.memberName)
          'Owner: ${assignment.residentName}',
        if (assignment?.makeModel?.isNotEmpty == true)
          'Model: ${assignment!.makeModel}',
        if (assignment?.color?.isNotEmpty == true)
          'Color: ${assignment!.color}',
        if (assignment?.stickerNo?.isNotEmpty == true)
          'Sticker: ${assignment!.stickerNo}',
        if (assignment?.rfid?.isNotEmpty == true) 'RFID: ${assignment!.rfid}',
        if (slot.comment?.isNotEmpty == true) 'Note: ${slot.comment}',
      ],
    );
  }
}

class _ParkingBikeCard extends StatelessWidget {
  const _ParkingBikeCard({required this.bike});

  final SocietyAdminParkingBike bike;

  @override
  Widget build(BuildContext context) => _ParkingRecordCard(
        icon: Icons.two_wheeler_rounded,
        title: bike.vehicleNo?.isNotEmpty == true
            ? bike.vehicleNo!
            : 'Bike record',
        subtitle: [
          bike.floorLabel,
          'Unit ${bike.unitLabel}',
        ].whereType<String>().where((text) => text.isNotEmpty).join(' · '),
        status: 'REGISTERED',
        details: [
          if (bike.memberName?.isNotEmpty == true)
            'Resident: ${bike.memberName}',
          if (bike.makeModel?.isNotEmpty == true) 'Model: ${bike.makeModel}',
          if (bike.color?.isNotEmpty == true) 'Color: ${bike.color}',
          if (bike.stickerNo?.isNotEmpty == true) 'Sticker: ${bike.stickerNo}',
          if (bike.rfid?.isNotEmpty == true) 'RFID: ${bike.rfid}',
          if (bike.comment?.isNotEmpty == true) 'Note: ${bike.comment}',
        ],
      );
}

class _ParkingRecordCard extends StatelessWidget {
  const _ParkingRecordCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.details,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String status;
  final List<String> details;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    status,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
              ],
              if (details.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      detail,
                      style:
                          const TextStyle(color: AppColors.grey, fontSize: 12),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
}

class _ParkingEmpty extends StatelessWidget {
  const _ParkingEmpty({required this.message});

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

class _ParkingError extends StatelessWidget {
  const _ParkingError({required this.message, required this.onRetry});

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
                Icons.local_parking_outlined,
                color: AppColors.error,
              ),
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

String _errorMessage(Object error) =>
    error is Exception ? error.toString() : 'Could not load parking records.';

String _vehicleType(String type) => switch (type) {
      '2_WHEELER' => '2 Wheeler',
      '4_WHEELER' => '4 Wheeler',
      _ => type,
    };
