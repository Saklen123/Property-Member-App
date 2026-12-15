import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/state/selected_flat.dart';
import '../../../../routes/app_routes.dart';
import '../../data/resident_units_models.dart';
import '../../data/resident_units_repository.dart';

class ResidentUnitSwitcherPage extends StatefulWidget {
  const ResidentUnitSwitcherPage({super.key});

  @override
  State<ResidentUnitSwitcherPage> createState() =>
      _ResidentUnitSwitcherPageState();
}

class _ResidentUnitSwitcherPageState extends State<ResidentUnitSwitcherPage> {
  final ResidentUnitsRepository _repository = ResidentUnitsRepository();
  List<ResidentUnit> _units = const [];
  String? _activeUnitId;
  String? _error;
  String? _switchingUnitId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _loadUnits() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await _repository.loadMyUnits();
      if (!mounted) return;
      setState(() {
        _units = result.units;
        _activeUnitId = result.activeUnitId;
        _isLoading = false;
      });
      final activeUnit = _unitForId(result.activeUnitId);
      if (activeUnit != null) _updateDisplayedUnit(activeUnit);
    } on ResidentUnitsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  ResidentUnit? _unitForId(String? unitId) {
    if (unitId == null) return null;
    for (final unit in _units) {
      if (unit.unitId == unitId) return unit;
    }
    return null;
  }

  void _updateDisplayedUnit(ResidentUnit unit) {
    SelectedFlat.set(
      flatName: unit.unitLabel,
      towerName: unit.blockName?.trim().isNotEmpty == true
          ? unit.blockName!.trim()
          : unit.societyName,
      category: unit.unitCategory ?? 'FLAT',
    );
  }

  Future<void> _switchTo(ResidentUnit unit) async {
    if (unit.unitId == _activeUnitId || _switchingUnitId != null) return;
    setState(() => _switchingUnitId = unit.unitId);
    try {
      final session = await _repository.switchUnit(unit.unitId);
      if (!mounted) return;
      _updateDisplayedUnit(unit);
      _activeUnitId = session.profile.unitId;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.dashboard,
        (route) => false,
      );
    } on ResidentUnitsException catch (error) {
      if (!mounted) return;
      setState(() {
        _switchingUnitId = null;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Switch Unit',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              onRefresh: _loadUnits,
              child: _buildContent(),
            ),
    );
  }

  Widget _buildContent() {
    if (_error != null && _units.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 90),
          const Icon(
            Icons.error_outline_rounded,
            size: 44,
            color: AppColors.error,
          ),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.grey, height: 1.4),
          ),
          const SizedBox(height: 18),
          Center(
            child: OutlinedButton.icon(
              onPressed: _loadUnits,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ),
        ],
      );
    }
    if (_units.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 100),
          Icon(
            Icons.home_work_outlined,
            size: 44,
            color: AppColors.grey,
          ),
          SizedBox(height: 12),
          Text(
            'No approved units are assigned to your account.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.grey, height: 1.4),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const Text(
          'Your units',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Choose an assigned unit to view its community and account details.',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.grey,
            height: 1.4,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Text(
            _error!,
            style: const TextStyle(color: AppColors.error, fontSize: 13),
          ),
        ],
        const SizedBox(height: 18),
        for (final unit in _units) ...[
          _UnitCard(
            unit: unit,
            isActive: unit.unitId == _activeUnitId,
            isSwitching: unit.unitId == _switchingUnitId,
            isDisabled: _switchingUnitId != null,
            onTap: () => _switchTo(unit),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({
    required this.unit,
    required this.isActive,
    required this.isSwitching,
    required this.isDisabled,
    required this.onTap,
  });

  final ResidentUnit unit;
  final bool isActive;
  final bool isSwitching;
  final bool isDisabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = isActive ? AppColors.primary : AppColors.lightGrey;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: isActive || isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.primaryTintStrong
                      : AppColors.slateTint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.home_work_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unit.title,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      unit.societyName,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      unit.membershipType.replaceAll('_', ' '),
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isSwitching)
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              else if (isActive)
                const Icon(Icons.check_circle, color: AppColors.success)
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.grey,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
