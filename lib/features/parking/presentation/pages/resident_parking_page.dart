import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/parking_models.dart';
import '../../data/parking_repository.dart';

class ResidentParkingPage extends StatefulWidget {
  const ResidentParkingPage({super.key});

  @override
  State<ResidentParkingPage> createState() => _ResidentParkingPageState();
}

class _ResidentParkingPageState extends State<ResidentParkingPage> {
  final ResidentParkingRepository _repository = ResidentParkingRepository();
  final TextEditingController _searchController = TextEditingController();
  List<ResidentParkingItem> _vehicles = const [];
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadParking();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadParking({bool refreshing = false}) async {
    if (!refreshing) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final data = await _repository.loadMyParking();
      if (!mounted) return;
      setState(() {
        _vehicles = [
          ...data.slots.map(ResidentParkingItem.fromSlot),
          ...data.bikes.map(ResidentParkingItem.fromBike),
        ];
        _isLoading = false;
        _error = null;
      });
    } on ResidentParkingException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.message;
      });
    }
  }

  List<ResidentParkingItem> get _filteredVehicles {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _vehicles;
    return _vehicles.where((vehicle) {
      final searchable = [
        vehicle.registrationNumber,
        vehicle.slotLabel,
        vehicle.makeModel,
        vehicle.color,
        vehicle.ownerName,
        vehicle.rfid,
        vehicle.stickerNo,
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList(growable: false);
  }

  int get _allottedSlots => _vehicles
      .where(
        (vehicle) =>
            vehicle.kind == ResidentParkingItemKind.slot && vehicle.isAssigned,
      )
      .length;

  int get _fourWheelers => _vehicles
      .where((vehicle) => vehicle.vehicleType == ParkingVehicleType.fourWheeler)
      .length;

  int get _twoWheelers => _vehicles
      .where((vehicle) => vehicle.vehicleType == ParkingVehicleType.twoWheeler)
      .length;

  @override
  Widget build(BuildContext context) {
    final filteredVehicles = _filteredVehicles;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Parking'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ParkingErrorState(
                  message: _error!,
                  onRetry: () => _loadParking(),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadParking(refreshing: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      const Text(
                        'Vehicles and allotted parking slots registered to '
                        'your unit.',
                        style: TextStyle(
                          color: AppColors.grey,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ParkingSummaryGrid(
                        totalVehicles: _vehicles.length,
                        allottedSlots: _allottedSlots,
                        fourWheelers: _fourWheelers,
                        twoWheelers: _twoWheelers,
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search number, model, or slot...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          filled: true,
                          fillColor: AppColors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Vehicles & parking',
                              style: TextStyle(
                                color: AppColors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${filteredVehicles.length}',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (filteredVehicles.isEmpty)
                        _ParkingEmptyState(
                          hasSearch: _searchController.text.trim().isNotEmpty,
                        )
                      else
                        ...filteredVehicles.map(
                          (vehicle) => _ParkingVehicleCard(vehicle: vehicle),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _ParkingSummaryGrid extends StatelessWidget {
  const _ParkingSummaryGrid({
    required this.totalVehicles,
    required this.allottedSlots,
    required this.fourWheelers,
    required this.twoWheelers,
  });

  final int totalVehicles;
  final int allottedSlots;
  final int fourWheelers;
  final int twoWheelers;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.75,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _ParkingSummaryCard(
          title: 'Total vehicles',
          value: totalVehicles,
          icon: Icons.directions_car_outlined,
          tint: AppColors.amberTint,
          color: AppColors.iconAmber,
        ),
        _ParkingSummaryCard(
          title: 'Allotted slots',
          value: allottedSlots,
          icon: Icons.local_parking_rounded,
          tint: AppColors.blueTint,
          color: AppColors.iconBlue,
        ),
        _ParkingSummaryCard(
          title: '4 wheelers',
          value: fourWheelers,
          icon: Icons.directions_car_filled_outlined,
          tint: AppColors.purpleTint,
          color: AppColors.iconPurple,
        ),
        _ParkingSummaryCard(
          title: '2 wheelers',
          value: twoWheelers,
          icon: Icons.two_wheeler_rounded,
          tint: AppColors.redTint,
          color: AppColors.iconRed,
        ),
      ],
    );
  }
}

class _ParkingSummaryCard extends StatelessWidget {
  const _ParkingSummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.tint,
    required this.color,
  });

  final String title;
  final int value;
  final IconData icon;
  final Color tint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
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

class _ParkingVehicleCard extends StatelessWidget {
  const _ParkingVehicleCard({required this.vehicle});

  final ResidentParkingItem vehicle;

  @override
  Widget build(BuildContext context) {
    final statusColor = vehicle.isAssigned ? AppColors.success : AppColors.grey;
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
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  vehicle.vehicleType == ParkingVehicleType.twoWheeler
                      ? Icons.two_wheeler_rounded
                      : Icons.directions_car_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.registrationNumber,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      vehicle.makeModel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(
                label: vehicle.isAssigned ? 'Active' : 'Unassigned',
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DetailChip(
                icon: Icons.local_parking_outlined,
                label: vehicle.slotLabel,
              ),
              _DetailChip(
                icon: vehicle.vehicleType == ParkingVehicleType.twoWheeler
                    ? Icons.two_wheeler_rounded
                    : Icons.directions_car_outlined,
                label: vehicle.vehicleType.label,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.lightGrey),
          const SizedBox(height: 11),
          _DetailLine(
            icon: Icons.person_outline_rounded,
            label: 'Owner',
            value: vehicle.ownerName,
          ),
          const SizedBox(height: 8),
          _DetailLine(
            icon: Icons.palette_outlined,
            label: 'Color',
            value: vehicle.color,
          ),
          const SizedBox(height: 8),
          _DetailLine(
            icon: Icons.nfc_rounded,
            label: 'RFID',
            value: vehicle.rfid,
          ),
          const SizedBox(height: 8),
          _DetailLine(
            icon: Icons.confirmation_number_outlined,
            label: 'Sticker',
            value: vehicle.stickerNo,
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.label});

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

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.grey),
        const SizedBox(width: 8),
        SizedBox(
          width: 62,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.grey, fontSize: 11.5),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _ParkingErrorState extends StatelessWidget {
  const _ParkingErrorState({required this.message, required this.onRetry});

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
              Icons.local_parking_outlined,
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

class _ParkingEmptyState extends StatelessWidget {
  const _ParkingEmptyState({required this.hasSearch});

  final bool hasSearch;

  @override
  Widget build(BuildContext context) {
    final message = hasSearch
        ? 'No vehicles match your search.'
        : 'No vehicles or parking slots are registered to your unit yet.';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.local_parking_outlined,
            color: AppColors.grey,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
