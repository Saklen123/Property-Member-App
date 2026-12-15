import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../data/community_rules_models.dart';
import '../../data/community_rules_repository.dart';

class ResidentCommunityRulesPage extends StatefulWidget {
  const ResidentCommunityRulesPage({
    super.key,
    this.isLoginGate = false,
    this.repository,
  });

  final bool isLoginGate;
  final CommunityRulesRepository? repository;

  @override
  State<ResidentCommunityRulesPage> createState() =>
      _ResidentCommunityRulesPageState();
}

class _ResidentCommunityRulesPageState
    extends State<ResidentCommunityRulesPage> {
  late final CommunityRulesRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  bool _loading = true;
  bool _acknowledged = false;
  bool _acknowledging = false;
  bool _violationsLoading = false;
  bool _showRules = false;
  int _currentRuleIndex = 0;
  String? _error;
  String? _violationsError;
  List<CommunityRule> _rules = const [];
  List<CommunityViolation> _violations = const [];
  final Set<String> _acceptedRuleIds = {};
  final Set<String> _downloadingRules = {};

  CommunityRule? get _currentRule =>
      _rules.isEmpty ? null : _rules[_currentRuleIndex];

  bool get _currentRuleAccepted =>
      _currentRule != null && _acceptedRuleIds.contains(_currentRule!.id);

  bool get _isLastRule =>
      _currentRule != null && _currentRuleIndex == _rules.length - 1;

  List<CommunityRule> get _filteredRules {
    final search = _searchController.text.trim().toLowerCase();
    if (search.isEmpty) return _rules;
    return _rules.where((rule) {
      return rule.title.toLowerCase().contains(search) ||
          (rule.description ?? '').toLowerCase().contains(search);
    }).toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? CommunityRulesRepository();
    _load();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait<Object>([
        _repository.loadAcknowledgment(),
        _repository.loadActiveRules(),
      ]);
      final acknowledgment = values[0] as CommunityRulesAcknowledgment;
      final rules = values[1] as List<CommunityRule>;
      final acknowledgmentAt = acknowledgment.acknowledgedAt;
      final policyChanged = widget.isLoginGate &&
          acknowledgmentAt != null &&
          rules.any((rule) {
            return rule.createdAt?.isAfter(acknowledgmentAt) ?? false;
          });
      final hasCurrentAcknowledgment =
          acknowledgment.isAcknowledged && !policyChanged;
      if (widget.isLoginGate && hasCurrentAcknowledgment) {
        _goToResidentHome();
        return;
      }
      if (_currentRuleIndex >= rules.length) {
        _currentRuleIndex = 0;
      }
      List<CommunityViolation> violations = const [];
      if (hasCurrentAcknowledgment && !widget.isLoginGate) {
        violations = await _repository.loadMyViolations();
      }
      if (!mounted) return;
      setState(() {
        _acknowledged = hasCurrentAcknowledgment;
        _rules = rules;
        _violations = violations;
        _violationsError = null;
        _loading = false;
      });
    } on CommunityRulesException catch (error) {
      if (await _redirectIfUnauthorized(error)) return;
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _acknowledgeRules() async {
    if (!_currentRuleAccepted || !_isLastRule || _acknowledging) return;
    setState(() {
      _acknowledging = true;
      _error = null;
    });
    try {
      if (!_acknowledged) {
        await _repository.acknowledgeRules();
      }
      if (!mounted) return;
      if (widget.isLoginGate) {
        _goToResidentHome();
        return;
      }
      setState(() {
        _acknowledged = true;
        _acknowledging = false;
      });
      await _loadViolations();
    } on CommunityRulesException catch (error) {
      if (await _redirectIfUnauthorized(error)) return;
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _acknowledging = false;
      });
    }
  }

  void _advanceRule() {
    if (!_currentRuleAccepted || _acknowledging) return;
    if (_isLastRule) {
      _acknowledgeRules();
      return;
    }
    setState(() => _currentRuleIndex++);
  }

  void _previousRule() {
    if (_currentRuleIndex == 0 || _acknowledging) return;
    setState(() => _currentRuleIndex--);
  }

  void _goToResidentHome() {
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.residentHome,
      (_) => false,
    );
  }

  Future<bool> _redirectIfUnauthorized(CommunityRulesException error) async {
    if (error.statusCode != 401) return false;

    CommunityRulesException? clearError;
    try {
      await _repository.clearSession();
    } on CommunityRulesException catch (error) {
      clearError = error;
    }
    if (!mounted) return true;

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (_) => false,
    );
    if (clearError != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Your session expired, but sign-in data could not be cleared: '
            '${clearError.message}',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return true;
  }

  Future<void> _loadViolations() async {
    setState(() {
      _violationsLoading = true;
      _violationsError = null;
    });
    try {
      final violations = await _repository.loadMyViolations();
      if (!mounted) return;
      setState(() {
        _violations = violations;
        _violationsLoading = false;
      });
    } on CommunityRulesException catch (error) {
      if (await _redirectIfUnauthorized(error)) return;
      if (!mounted) return;
      setState(() {
        _violationsError = error.message;
        _violationsLoading = false;
      });
    }
  }

  Future<void> _downloadRule(CommunityRule rule) async {
    if (!_downloadingRules.add(rule.id)) return;
    setState(() {});
    try {
      final document = await _repository.downloadRuleDocument(
        ruleId: rule.id,
        documentUrl: rule.documentUrl!,
      );
      if (!mounted) return;
      final savedUri = await FilePicker.saveFile(
        fileName: document.fileName,
        bytes: document.bytes,
        mimeType: document.contentType,
      );
      if (mounted && savedUri != null) {
        _showMessage('${document.fileName} saved.');
      }
    } on CommunityRulesException catch (error) {
      if (await _redirectIfUnauthorized(error)) return;
      if (mounted) _showMessage(error.message, isError: true);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not save rule document: ${error.message}',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _downloadingRules.remove(rule.id));
    }
  }

  Future<void> _openEvidence(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      _showMessage('This evidence link is invalid.', isError: true);
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        _showMessage('Could not open evidence.', isError: true);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not open evidence: ${error.message}',
            isError: true);
      }
    }
  }

  Future<void> _objectToViolation(CommunityViolation violation) async {
    final submission = await showModalBottomSheet<_ObjectionSubmission>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ObjectionSheet(
        repository: _repository,
        violation: violation,
        onUnauthorized: (error) async {
          await _redirectIfUnauthorized(error);
        },
      ),
    );
    if (!mounted || submission == null) return;
    try {
      await _repository.submitObjection(
        violationId: violation.id,
        text: submission.text,
        evidenceUrls: submission.evidenceUrls,
      );
      if (!mounted) return;
      _showMessage('Your objection has been submitted.');
      await _loadViolations();
    } on CommunityRulesException catch (error) {
      if (await _redirectIfUnauthorized(error)) return;
      if (mounted) _showMessage(error.message, isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.primary,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Rules & Violations'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && !_acknowledged
              ? _PageError(message: _error!, onRetry: _load)
              : widget.isLoginGate || !_acknowledged
                  ? _buildAcknowledgmentGate()
                  : _error != null
                      ? _PageError(message: _error!, onRetry: _load)
                      : _buildResidentContent(),
    );
  }

  Widget _buildAcknowledgmentGate() {
    final rule = _currentRule;
    final isLastRule = _isLastRule;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const _IntroCard(
          title: 'Community Rules & Regulations',
          message: 'Please review your society’s rules before continuing.',
          icon: Icons.rule_folder_outlined,
        ),
        const SizedBox(height: 14),
        if (_rules.isEmpty)
          const _EmptyCard(
            message: 'No rules have been published yet.',
            icon: Icons.info_outline,
          )
        else ...[
          LinearProgressIndicator(
            value: (_currentRuleIndex + 1) / _rules.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            color: AppColors.primary,
            backgroundColor: AppColors.primaryTint,
          ),
          const SizedBox(height: 10),
          Text(
            'Rule ${_currentRuleIndex + 1} of ${_rules.length}',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RuleCard(
              rule: rule!,
              acceptedAt: null,
              downloading: _downloadingRules.contains(rule.id),
              onDownload:
                  rule.documentUrl == null ? null : () => _downloadRule(rule),
              showAgreementCheckbox: true,
              agreed: _acceptedRuleIds.contains(rule.id),
              onAgreementChanged: _acknowledging
                  ? null
                  : (value) {
                      setState(() {
                        if (value == true) {
                          _acceptedRuleIds.add(rule.id);
                        } else {
                          _acceptedRuleIds.remove(rule.id);
                        }
                      });
                    },
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.error),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _currentRuleIndex == 0 || _acknowledging
                    ? null
                    : _previousRule,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Previous'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _currentRuleAccepted && !_acknowledging
                    ? _advanceRule
                    : null,
                icon: Icon(
                  isLastRule
                      ? Icons.check_rounded
                      : Icons.arrow_forward_rounded,
                ),
                label: Text(
                  _acknowledging
                      ? 'Saving…'
                      : isLastRule
                          ? 'Agree and continue'
                          : 'Next rule',
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildResidentContent() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          const _IntroCard(
            title: 'Society rules and your unit’s record',
            message:
                'Review active rules and any violations tagged to your unit.',
            icon: Icons.rule_folder_outlined,
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search rules by title or description',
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
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.lightGrey),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.lightGrey),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() => _showRules = !_showRules),
            icon: Icon(
              _showRules ? Icons.visibility_off_outlined : Icons.visibility,
            ),
            label: Text(
              '${_showRules ? 'Hide' : 'Show'} Rules (${_filteredRules.length})',
            ),
            style: OutlinedButton.styleFrom(
              alignment: Alignment.centerLeft,
              foregroundColor: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          _SectionHeading(
            title: 'Tagged Violations',
            count: _violations.length,
            icon: Icons.report_gmailerrorred_outlined,
          ),
          const SizedBox(height: 10),
          if (_violationsLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_violationsError != null)
            _InlineError(
              message: _violationsError!,
              onRetry: _loadViolations,
            )
          else if (_violations.isEmpty)
            const _EmptyCard(
              message: 'No violations on record.',
              icon: Icons.verified_outlined,
            )
          else
            ..._violations.map(
              (violation) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ViolationCard(
                  violation: violation,
                  onObject: () => _objectToViolation(violation),
                  onOpenEvidence: _openEvidence,
                ),
              ),
            ),
          if (_showRules) ...[
            const SizedBox(height: 18),
            _SectionHeading(
              title: 'Rules',
              count: _filteredRules.length,
              icon: Icons.menu_book_outlined,
            ),
            const SizedBox(height: 10),
            if (_filteredRules.isEmpty)
              const _EmptyCard(
                message: 'No rules match your search.',
                icon: Icons.search_off_rounded,
              )
            else
              ..._filteredRules.map(
                (rule) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RuleCard(
                    rule: rule,
                    acceptedAt: rule.acceptedAt,
                    downloading: _downloadingRules.contains(rule.id),
                    onDownload: rule.documentUrl == null
                        ? null
                        : () => _downloadRule(rule),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ObjectionSubmission {
  const _ObjectionSubmission({
    required this.text,
    required this.evidenceUrls,
  });

  final String text;
  final List<String> evidenceUrls;
}

class _UploadedEvidence {
  const _UploadedEvidence({required this.name, required this.url});

  final String name;
  final String url;
}

class _ObjectionSheet extends StatefulWidget {
  const _ObjectionSheet({
    required this.repository,
    required this.violation,
    required this.onUnauthorized,
  });

  final CommunityRulesRepository repository;
  final CommunityViolation violation;
  final Future<void> Function(CommunityRulesException error) onUnauthorized;

  @override
  State<_ObjectionSheet> createState() => _ObjectionSheetState();
}

class _ObjectionSheetState extends State<_ObjectionSheet> {
  final TextEditingController _textController = TextEditingController();
  final List<_UploadedEvidence> _evidence = [];
  bool _uploading = false;
  String? _error;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickEvidence() async {
    setState(() => _error = null);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const [
          'jpg',
          'jpeg',
          'png',
          'gif',
          'webp',
          'heic',
          'heif',
          'pdf',
        ],
      );
      if (files.isEmpty || !mounted) return;
      setState(() => _uploading = true);
      final file = files.single;
      final url = await widget.repository.uploadObjectionEvidence(
        CommunityEvidenceFile.fromPlatformFile(file),
      );
      if (!mounted) return;
      setState(() {
        _evidence.add(_UploadedEvidence(name: file.name, url: url));
        _uploading = false;
      });
    } on CommunityRulesException catch (error) {
      if (error.statusCode == 401) {
        await widget.onUnauthorized(error);
        return;
      }
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _uploading = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not select the evidence file: ${error.message}';
        _uploading = false;
      });
    }
  }

  void _submit() {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(
          () => _error = 'Please explain why you object to this violation.');
      return;
    }
    Navigator.pop(
      context,
      _ObjectionSubmission(
        text: text,
        evidenceUrls: _evidence.map((item) => item.url).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: FractionallySizedBox(
        heightFactor: 0.88,
        child: Material(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Object — ${widget.violation.ruleTitle}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed:
                          _uploading ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.violation.description,
                        style: const TextStyle(
                          color: AppColors.grey,
                          height: 1.4,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Why are you objecting? *',
                      style: TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _textController,
                      minLines: 4,
                      maxLines: 7,
                      maxLength: 3000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Explain your side…',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Evidence (optional)',
                            style: TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _uploading ? null : _pickEvidence,
                          icon: _uploading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.attach_file_rounded, size: 18),
                          label: Text(_uploading ? 'Uploading…' : 'Add file'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ..._evidence.asMap().entries.map(
                          (entry) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.attachment_rounded,
                              color: AppColors.primary,
                            ),
                            title: Text(
                              entry.value.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              tooltip: 'Remove evidence',
                              onPressed: _uploading
                                  ? null
                                  : () => setState(
                                        () => _evidence.removeAt(entry.key),
                                      ),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ),
                        ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              _uploading ? null : () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _uploading ? null : _submit,
                          child: const Text('Submit objection'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 30, color: AppColors.accentLight),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white70,
                    height: 1.35,
                    fontSize: 12,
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

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.rule,
    required this.acceptedAt,
    required this.downloading,
    required this.onDownload,
    this.showAgreementCheckbox = false,
    this.agreed = false,
    this.onAgreementChanged,
  });

  final CommunityRule rule;
  final DateTime? acceptedAt;
  final bool downloading;
  final VoidCallback? onDownload;
  final bool showAgreementCheckbox;
  final bool agreed;
  final ValueChanged<bool?>? onAgreementChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    rule.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (rule.fineAmount != null) ...[
                  const SizedBox(width: 8),
                  _Tag(
                    label: 'Standard fine: ${_money(rule.fineAmount!)}',
                    color: AppColors.iconAmber,
                    background: AppColors.amberTint,
                  ),
                ],
              ],
            ),
            if (rule.description?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(
                rule.description!,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
            if (rule.documentUrl != null || acceptedAt != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (rule.documentUrl != null)
                    OutlinedButton.icon(
                      onPressed: downloading ? null : onDownload,
                      icon: downloading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_outlined, size: 17),
                      label: Text(downloading ? 'Saving…' : 'Save document'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  if (acceptedAt != null) ...[
                    const Spacer(),
                    Flexible(
                      child: Text(
                        'Accepted ${_dateTime(acceptedAt!)}',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (showAgreementCheckbox) ...[
              const SizedBox(height: 8),
              const Divider(height: 1),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: agreed,
                onChanged: onAgreementChanged,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'I have read and agree to "${rule.title}"',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ViolationCard extends StatelessWidget {
  const _ViolationCard({
    required this.violation,
    required this.onObject,
    required this.onOpenEvidence,
  });

  final CommunityViolation violation;
  final VoidCallback onObject;
  final ValueChanged<String> onOpenEvidence;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (violation.status) {
      'OPEN' => AppColors.iconAmber,
      'DISPUTED' => AppColors.error,
      'CLOSED' => AppColors.success,
      _ => AppColors.grey,
    };
    final statusBackground = switch (violation.status) {
      'OPEN' => AppColors.amberTint,
      'DISPUTED' => AppColors.redTint,
      'CLOSED' => AppColors.greenTint,
      _ => AppColors.slateTint,
    };
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 7,
              runSpacing: 7,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  violation.ruleTitle,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                _Tag(
                  label: _statusLabel(violation.status),
                  color: statusColor,
                  background: statusBackground,
                ),
                if (violation.outcome != null)
                  _Tag(
                    label: violation.outcome!,
                    color: violation.outcome == 'UPHELD'
                        ? AppColors.error
                        : AppColors.success,
                    background: violation.outcome == 'UPHELD'
                        ? AppColors.redTint
                        : AppColors.greenTint,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              violation.description,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                _MetaText(
                  label:
                      'Fine: ${violation.fineAmount == null ? '—' : _money(violation.fineAmount!)}',
                ),
                _MetaText(label: 'Created ${_dateTime(violation.createdAt)}'),
              ],
            ),
            if (violation.dueDate != null && violation.status == 'OPEN') ...[
              const SizedBox(height: 5),
              _MetaText(label: 'Object by ${_date(violation.dueDate!)}'),
            ],
            if (violation.objection case final objection?) ...[
              const SizedBox(height: 11),
              _NoteBox(
                title: 'Your objection',
                text: objection.text,
                color: AppColors.iconAmber,
                background: AppColors.amberTint,
              ),
              if (objection.evidenceUrls.isNotEmpty)
                _EvidenceList(
                  urls: objection.evidenceUrls,
                  onOpen: onOpenEvidence,
                ),
            ],
            if (violation.resolutionNote?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              _NoteBox(
                title: 'Resolution',
                text: violation.resolutionNote!,
                color: AppColors.grey,
                background: AppColors.slateTint,
              ),
            ],
            if (violation.evidenceUrls.isNotEmpty) ...[
              const SizedBox(height: 11),
              _EvidenceList(
                urls: violation.evidenceUrls,
                onOpen: onOpenEvidence,
              ),
            ],
            if (violation.status == 'OPEN' && violation.objection == null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: onObject,
                  icon: const Icon(Icons.gavel_outlined, size: 17),
                  label: const Text('Object'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EvidenceList extends StatelessWidget {
  const _EvidenceList({required this.urls, required this.onOpen});

  final List<String> urls;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 9),
        const Text(
          'Evidence',
          style: TextStyle(
            color: AppColors.grey,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        ...urls.map((url) {
          final segments = Uri.tryParse(url)?.pathSegments;
          final name = segments != null && segments.isNotEmpty
              ? segments.last
              : 'Evidence';
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.attach_file_rounded,
              size: 18,
              color: AppColors.iconBlue,
            ),
            title: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            trailing: IconButton(
              tooltip: 'Open evidence',
              onPressed: () => onOpen(url),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
            ),
          );
        }),
      ],
    );
  }
}

class _NoteBox extends StatelessWidget {
  const _NoteBox({
    required this.title,
    required this.text,
    required this.color,
    required this.background,
  });

  final String title;
  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(text, style: TextStyle(color: color, fontSize: 12, height: 1.4)),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.count,
    required this.icon,
  });

  final String title;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        _Tag(
          label: '$count',
          color: AppColors.primary,
          background: AppColors.primaryTint,
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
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

class _MetaText extends StatelessWidget {
  const _MetaText({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(color: AppColors.grey, fontSize: 11),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(icon, color: AppColors.grey, size: 32),
            const SizedBox(height: 9),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.redTint,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: const TextStyle(color: AppColors.error)),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _PageError extends StatelessWidget {
  const _PageError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined,
                color: AppColors.error, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

String _money(int minorUnits) => '₹${(minorUnits / 100).toStringAsFixed(0)}';

String _date(DateTime date) {
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')} '
      '${_monthNames[local.month - 1]} ${local.year}';
}

String _dateTime(DateTime date) {
  final local = date.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour < 12 ? 'AM' : 'PM';
  return '${_date(local)} $hour:$minute $period';
}

String _statusLabel(String status) => switch (status) {
      'OPEN' => 'Open',
      'DISPUTED' => 'Disputed',
      'CLOSED' => 'Closed',
      _ => status,
    };

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
