import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/guard_repository.dart';

class GuardPatrolTab extends StatefulWidget {
  const GuardPatrolTab({required this.repository, super.key});

  final GuardRepository repository;

  @override
  State<GuardPatrolTab> createState() => _GuardPatrolTabState();
}

class _GuardPatrolTabState extends State<GuardPatrolTab> {
  List<GuardPatrolCheckpoint> _checkpoints = const [];
  List<GuardPatrolScan> _recentScans = const [];
  bool _loading = true;
  bool _loadingRecent = false;
  bool _recording = false;
  String? _error;
  String? _recentError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final checkpoints = await widget.repository.loadPatrolCheckpoints();
      final recentScans = await widget.repository.loadRecentPatrolScans();
      if (!mounted) return;
      setState(() {
        _checkpoints = checkpoints.where((item) => item.isActive).toList();
        _recentScans = recentScans;
        _loading = false;
        _recentError = null;
      });
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Invalid patrol response: ${error.message}';
        _loading = false;
      });
    }
  }

  Future<void> _loadRecentScans() async {
    setState(() {
      _loadingRecent = true;
      _recentError = null;
    });
    try {
      final scans = await widget.repository.loadRecentPatrolScans();
      if (!mounted) return;
      setState(() {
        _recentScans = scans;
        _loadingRecent = false;
      });
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _recentError = error.message;
        _loadingRecent = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _recentError = 'Invalid patrol scans response: ${error.message}';
        _loadingRecent = false;
      });
    }
  }

  Future<void> _scanCheckpoint() async {
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const _PatrolScannerDialog(),
    );
    if (code == null || !mounted) return;

    GuardPatrolCheckpoint? checkpoint;
    for (final item in _checkpoints) {
      if (item.id == code) {
        checkpoint = item;
        break;
      }
    }
    if (checkpoint == null) {
      _showMessage('This QR code is not an active patrol checkpoint.');
      return;
    }

    setState(() => _recording = true);
    try {
      final position = await _bestEffortPosition();
      final scannedAt = await widget.repository.recordPatrolScan(
        checkpointId: checkpoint.id,
        scanLatitude: position?.latitude,
        scanLongitude: position?.longitude,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.primary,
            size: 42,
          ),
          title: const Text('Patrol scan recorded'),
          content: Text(
            '${checkpoint!.name}\n${_formatScanTime(scannedAt)}',
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      await _loadRecentScans();
    } on GuardException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _recording = false);
    }
  }

  Future<Position?> _bestEffortPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } on LocationServiceDisabledException {
      return null;
    } on PermissionDeniedException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final activeCheckpoints = _checkpoints;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          const _PatrolSectionHeading(
            title: 'Guard Patrolling',
            subtitle: 'Scan a checkpoint QR code to log a patrol point.',
          ),
          const SizedBox(height: 16),
          _PatrolCard(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.qr_code_scanner_rounded,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Checkpoint scan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _loading
                      ? 'Loading patrol checkpoints…'
                      : '${activeCheckpoints.length} active checkpoint${activeCheckpoints.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        _loading || _recording || activeCheckpoints.isEmpty
                            ? null
                            : _scanCheckpoint,
                    icon: _recording
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.qr_code_scanner_rounded),
                    label: Text(
                      _recording ? 'Recording scan…' : 'Scan Checkpoint QR',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
                if (!_loading && activeCheckpoints.isEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'No active patrol checkpoints are configured. Contact your society administrator.',
                    style: TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent patrol scans',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.black,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh recent scans',
                onPressed: _loadingRecent ? null : _loadRecentScans,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Last 12 hours',
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ),
          if (_error != null)
            _PatrolMessageCard(
              message: _error!,
              actionLabel: 'Try again',
              onAction: _load,
              isError: true,
            )
          else if (_loading || _loadingRecent)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_recentError != null)
            _PatrolMessageCard(
              message: _recentError!,
              actionLabel: 'Retry',
              onAction: _loadRecentScans,
              isError: true,
            )
          else if (_recentScans.isEmpty)
            const _PatrolMessageCard(
              message: 'No checkpoint scans recorded in the last 12 hours.',
            )
          else
            ..._recentScans.map((scan) => _PatrolScanCard(scan: scan)),
        ],
      ),
    );
  }
}

class _PatrolScannerDialog extends StatefulWidget {
  const _PatrolScannerDialog();

  @override
  State<_PatrolScannerDialog> createState() => _PatrolScannerDialogState();
}

class _PatrolScannerDialogState extends State<_PatrolScannerDialog> {
  bool _handled = false;

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue?.trim();
      if (code == null || code.isEmpty) continue;
      _handled = true;
      Navigator.of(context).pop(code);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Scan Checkpoint QR'),
      content: SizedBox(
        width: 320,
        height: 360,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                onDetect: _onDetect,
                errorBuilder: (context, error) => ColoredBox(
                  color: Colors.black,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Camera unavailable: ${error.errorCode.message}\nCheck camera permission and try again.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 3),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _PatrolScanCard extends StatelessWidget {
  const _PatrolScanCard({required this.scan});

  final GuardPatrolScan scan;

  @override
  Widget build(BuildContext context) {
    return _PatrolCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  scan.checkpointName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (scan.locationMismatch)
                const Icon(
                  Icons.location_off_outlined,
                  color: AppColors.error,
                  size: 19,
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Guard: ${scan.guardName}',
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
          const SizedBox(height: 3),
          Text(
            _formatScanTime(scan.scannedAt),
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
          if (scan.locationMismatch) ...[
            const SizedBox(height: 6),
            const Text(
              'Location mismatch',
              style: TextStyle(
                color: AppColors.error,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PatrolMessageCard extends StatelessWidget {
  const _PatrolMessageCard({
    required this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return _PatrolCard(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.history_rounded,
            color: isError ? AppColors.error : AppColors.grey,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _PatrolCard extends StatelessWidget {
  const _PatrolCard({
    required this.child,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  final Widget child;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          children: [
            Padding(padding: const EdgeInsets.all(16), child: child),
            const Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _PatrolSectionHeading extends StatelessWidget {
  const _PatrolSectionHeading({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.grey, fontSize: 12),
        ),
      ],
    );
  }
}

String _formatScanTime(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return value;
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'AM' : 'PM';
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year} '
      '$hour:$minute $period';
}
