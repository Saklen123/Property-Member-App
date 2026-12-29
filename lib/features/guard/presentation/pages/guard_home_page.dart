import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../features/auth/data/auth_models.dart';
import '../../../../features/auth/data/auth_session_store.dart';
import '../../../notifications/data/firebase_push_service.dart';
import '../../../notifications/presentation/guard_notification_navigation_request.dart';
import '../../../../routes/app_routes.dart';
import '../../data/guard_repository.dart';
import '../../../notifications/presentation/notification_inbox_page.dart';
import 'guard_move_in_out_page.dart';
import '../widgets/guard_patrol_tab.dart';
import '../widgets/guard_tabs.dart';

class GuardHomePage extends StatefulWidget {
  const GuardHomePage({super.key, this.repository});

  final GuardRepository? repository;

  @override
  State<GuardHomePage> createState() => _GuardHomePageState();
}

class _GuardHomePageState extends State<GuardHomePage> {
  late final GuardRepository _repository;
  final _authStore = SecureAuthSessionStore();
  int _tabIndex = 2;
  AuthProfile? _profile;
  String? _guardName;
  List<GuardGate> _gates = const [];
  String? _gateId;
  String? _startupError;
  bool _loading = true;
  bool _loadingGates = false;
  bool _gateRequestFailed = false;
  bool _signingOut = false;
  bool _gateConfirmed = false;
  bool _pendingVisitorNotification = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? GuardRepository();
    GuardNotificationNavigationRequest.visitorTabRequests
        .addListener(_openVisitorsFromNotification);
    _openVisitorsFromNotification();
    _restoreSession();
  }

  @override
  void dispose() {
    GuardNotificationNavigationRequest.visitorTabRequests
        .removeListener(_openVisitorsFromNotification);
    _repository.close();
    super.dispose();
  }

  void _openVisitorsFromNotification() {
    if (!mounted) return;
    if (GuardNotificationNavigationRequest.visitorTabRequests.value == 0) {
      return;
    }
    GuardNotificationNavigationRequest.acknowledgeVisitorTabRequest();
    final gateIsAvailable = _gates.any((gate) => gate.id == _gateId);
    setState(() {
      _tabIndex = 2;
      if (_gateConfirmed || gateIsAvailable) {
        _gateConfirmed = true;
        _pendingVisitorNotification = false;
      } else {
        _pendingVisitorNotification = true;
      }
    });
  }

  Future<void> _restoreSession() async {
    try {
      final session = await _authStore.read();
      if (session == null || session.profile.role != 'GUARD') {
        setState(() {
          _loading = false;
          _startupError = 'Sign in with a Security profile to continue.';
        });
        return;
      }
      _repository.setShiftRequired(false);
      if (!mounted) return;
      setState(() {
        _profile = session.profile;
        _gateId = session.profile.gateId;
        _loading = false;
      });
      unawaited(_loadGates());
      unawaited(_loadGuardName());
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _startupError = error.message;
      });
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _startupError = error.message;
      });
    }
  }

  Future<void> _loadGuardName() async {
    try {
      final name = await _repository.loadCurrentGuardName();
      if (!mounted) return;
      setState(() => _guardName = name);
    } on GuardException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    }
  }

  Future<void> _loadGates() async {
    setState(() {
      _loadingGates = true;
    });
    try {
      final gates = await _repository.loadGates(includeShift: false);
      if (!mounted) return;
      final profileGateId = _profile?.gateId;
      final selectedGateId = gates.any((gate) => gate.id == _gateId)
          ? _gateId
          : gates.any((gate) => gate.id == profileGateId)
              ? profileGateId
              : null;
      setState(() {
        _gates = gates;
        _gateId = selectedGateId;
        if (_pendingVisitorNotification && selectedGateId != null) {
          _gateConfirmed = true;
          _pendingVisitorNotification = false;
        }
        _startupError = null;
        _loadingGates = false;
        _gateRequestFailed = false;
      });
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() {
        _startupError = error.message;
        _loadingGates = false;
        _gateRequestFailed = true;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _startupError = 'Invalid gate list: ${error.message}';
        _loadingGates = false;
        _gateRequestFailed = true;
      });
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await _repository.endShift();
      await FirebasePushService.instance.onSessionEnded();
      await _authStore.clear();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );
    } on GuardException catch (error) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      _showMessage(error.message);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _continueWithGate() {
    final gateId = _gateId;
    if (gateId == null) return;
    setState(() {
      _gateConfirmed = true;
      _pendingVisitorNotification = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_startupError != null && _profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: _StartupError(
          message: _startupError!,
          onSignIn: () => Navigator.of(context).pushNamedAndRemoveUntil(
            AppRoutes.login,
            (route) => false,
          ),
        ),
      );
    }

    if (!_gateConfirmed) {
      return _GuardGateSelectionPage(
        societyName: _profile?.label ?? 'Your society',
        gates: _gates,
        selectedGateId: _gateId,
        loading: _loadingGates,
        requestFailed: _gateRequestFailed,
        error: _startupError,
        canContinue: _gateId != null && !_loadingGates && !_gateRequestFailed,
        onSelectGate: (gateId) => setState(() => _gateId = gateId),
        onContinue: _continueWithGate,
        onRetry: _loadGates,
        onSignOut: _signingOut ? null : _signOut,
      );
    }

    final selectedGates = _gates.where((gate) => gate.id == _gateId);
    final selectedGate = selectedGates.isEmpty ? null : selectedGates.first;
    final pages = <Widget>[
      GuardStaffTab(repository: _repository, gateId: _gateId),
      GuardVehiclesTab(repository: _repository),
      GuardVisitorTab(
        repository: _repository,
        gateId: _gateId,
        isActive: _tabIndex == 2,
      ),
      GuardPatrolTab(repository: _repository),
      GuardProfileTab(
        shift: null,
        profile: _profile!,
        guardName: _guardName,
        onOpenDirectory: _openDirectory,
        onOpenMoveInOut: _openMoveInOut,
        gateName: selectedGate?.name,
        onLockShift: null,
        onSignOut: _signOut,
        signingOut: _signingOut,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleSpacing: 18,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gatekeeper',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            Text(
              _profile?.label ?? 'Security access',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          const NotificationBellButton(),
          if (_loadingGates)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else if (_gates.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Select gate',
              onSelected: (gateId) => setState(() => _gateId = gateId),
              itemBuilder: (context) => _gates
                  .map(
                    (gate) => PopupMenuItem<String>(
                      value: gate.id,
                      child: Row(
                        children: [
                          Icon(
                            gate.id == _gateId
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Text(gate.name),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 18),
                    const SizedBox(width: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 95),
                      child: Text(
                        selectedGate?.name ?? 'Select gate',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            )
          else
            IconButton(
              onPressed: _loadingGates ? null : _loadGates,
              tooltip: 'Reload gates',
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_startupError != null)
            MaterialBanner(
              content: Text(_startupError!),
              leading: const Icon(Icons.warning_amber_rounded),
              backgroundColor: AppColors.amberTint,
              actions: [
                TextButton(
                  onPressed: () => setState(() => _startupError = null),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          if (!_loadingGates && !_gateRequestFailed && _gates.isEmpty)
            Container(
              width: double.infinity,
              color: AppColors.amberTint,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: const Text(
                'No gates are configured for this society. Contact your society administrator.',
                style: TextStyle(fontSize: 12, color: AppColors.black),
              ),
            )
          else if (_gateId == null && _gates.length > 1)
            Container(
              width: double.infinity,
              color: AppColors.amberTint,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: const Text(
                'Select your assigned gate before checking staff or visitors in.',
                style: TextStyle(fontSize: 12, color: AppColors.black),
              ),
            ),
          Expanded(
            child: IndexedStack(index: _tabIndex, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _tabIndex,
            onTap: (index) => setState(() => _tabIndex = index),
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppColors.white,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.grey,
            selectedLabelStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 11),
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.badge_outlined),
                activeIcon: Icon(Icons.badge_rounded),
                label: 'Staff',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.directions_car_outlined),
                activeIcon: Icon(Icons.directions_car_rounded),
                label: 'Vehicles',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.people_outline),
                activeIcon: Icon(Icons.people_rounded),
                label: 'Visitor',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.qr_code_scanner_outlined),
                activeIcon: Icon(Icons.qr_code_scanner_rounded),
                label: 'Patrol',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDirectory() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Directory'),
          ),
          body: GuardDirectoryTab(repository: _repository),
        ),
      ),
    );
  }

  void _openMoveInOut() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => GuardMoveInOutPage(repository: _repository),
      ),
    );
  }
}

class _GuardGateSelectionPage extends StatelessWidget {
  const _GuardGateSelectionPage({
    required this.societyName,
    required this.gates,
    required this.selectedGateId,
    required this.loading,
    required this.requestFailed,
    required this.error,
    required this.canContinue,
    required this.onSelectGate,
    required this.onContinue,
    required this.onRetry,
    required this.onSignOut,
  });

  final String societyName;
  final List<GuardGate> gates;
  final String? selectedGateId;
  final bool loading;
  final bool requestFailed;
  final String? error;
  final bool canContinue;
  final ValueChanged<String> onSelectGate;
  final VoidCallback onContinue;
  final VoidCallback onRetry;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Gatekeeper'),
        actions: [
          TextButton(
            onPressed: onSignOut,
            child: const Text(
              'Sign out',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    societyName,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select your gate',
                    style: TextStyle(
                      color: AppColors.black,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Choose the gate you are currently working at to continue.',
                    style: TextStyle(color: AppColors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  if (loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (requestFailed)
                    _GateSelectionMessage(
                      icon: Icons.wifi_off_rounded,
                      message: error ?? 'Could not load the gates.',
                      action: TextButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    )
                  else if (gates.isEmpty)
                    const _GateSelectionMessage(
                      icon: Icons.location_off_outlined,
                      message:
                          'No gates are configured for this society. Contact your society administrator.',
                    )
                  else ...[
                    ...gates.map((gate) {
                      final selected = gate.id == selectedGateId;
                      final access = [
                        if (gate.forEntry) 'Entry',
                        if (gate.forExit) 'Exit',
                      ].join(' and ');
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: selected
                              ? AppColors.primaryTint
                              : AppColors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.lightGrey,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => onSelectGate(gate.id),
                            child: ListTile(
                              leading: Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.grey,
                              ),
                              title: Text(
                                gate.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.black,
                                ),
                              ),
                              subtitle: Text(
                                access.isEmpty
                                    ? 'No access configured'
                                    : access,
                                style: const TextStyle(
                                  color: AppColors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    if (error != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        error!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: canContinue ? onContinue : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Continue'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GateSelectionMessage extends StatelessWidget {
  const _GateSelectionMessage({
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.grey, size: 28),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.grey, fontSize: 13),
          ),
          if (action != null) ...[
            const SizedBox(height: 6),
            action!,
          ],
        ],
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message, required this.onSignIn});

  final String message;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 52,
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onSignIn,
                child: const Text('Return to sign in'),
              ),
            ],
          ),
        ),
      );
}
