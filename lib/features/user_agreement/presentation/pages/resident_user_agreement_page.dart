import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../data/user_agreement_repository.dart';

class ResidentUserAgreementPage extends StatefulWidget {
  const ResidentUserAgreementPage({
    super.key,
    this.isLoginGate = false,
    this.repository,
  });

  final bool isLoginGate;
  final ResidentUserAgreementRepository? repository;

  @override
  State<ResidentUserAgreementPage> createState() =>
      _ResidentUserAgreementPageState();
}

class _ResidentUserAgreementPageState extends State<ResidentUserAgreementPage> {
  late final ResidentUserAgreementRepository _repository;
  late Future<ResidentUserAgreementStatus> _status;
  bool _accepted = false;
  bool _saving = false;
  bool _continueScheduled = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ResidentUserAgreementRepository();
    _status = _repository.loadStatus();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadStatus();
    setState(() => _status = future);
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
      await _repository.accept(agreement.id);
      if (!mounted) return;
      setState(() {
        _accepted = true;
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
      return _AcceptedAgreementView(
        agreement: status.agreement!,
        onClose: () => Navigator.pop(context),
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
                        Text(
                          agreement.content,
                          style: const TextStyle(
                            height: 1.55,
                            color: AppColors.black,
                          ),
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
    this.onClose,
  });

  final ResidentUserAgreement agreement;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          color: AppColors.white,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Agreement accepted',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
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
                  style: const TextStyle(color: AppColors.grey),
                ),
                const Divider(height: 28),
                Text(
                  agreement.content,
                  style: const TextStyle(height: 1.55),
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
