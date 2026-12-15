import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/widgets/in_app_file_preview.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_community_rules_models.dart';
import '../../data/society_admin_community_rules_repository.dart';

class SocietyAdminCommunityRulesPage extends StatefulWidget {
  const SocietyAdminCommunityRulesPage({
    super.key,
    this.repository,
  });

  final SocietyAdminCommunityRulesRepository? repository;

  @override
  State<SocietyAdminCommunityRulesPage> createState() =>
      _SocietyAdminCommunityRulesPageState();
}

class _SocietyAdminCommunityRulesPageState
    extends State<SocietyAdminCommunityRulesPage> {
  late final SocietyAdminCommunityRulesRepository _repository;
  late Future<SocietyAdminCommunityRulesData> _data;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminCommunityRulesRepository();
    _data = _repository.loadData();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadData();
    setState(() => _data = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Rules & Violations'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.accentLight,
              tabs: [
                Tab(text: 'Rules'),
                Tab(text: 'Violations'),
              ],
            ),
          ),
          body: FutureBuilder<SocietyAdminCommunityRulesData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _RulesError(
                  message: snapshot.error is SocietyAdminApiException
                      ? (snapshot.error! as SocietyAdminApiException).message
                      : 'Could not load rules and violations.',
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
                  _RulesList(
                    rules: data.rules,
                    onRefresh: _reload,
                    repository: _repository,
                  ),
                  _ViolationsList(
                    violations: data.violations,
                    onRefresh: _reload,
                  ),
                ],
              );
            },
          ),
        ),
      );
}

class _RulesList extends StatelessWidget {
  const _RulesList({
    required this.rules,
    required this.onRefresh,
    required this.repository,
  });

  final List<SocietyAdminCommunityRule> rules;
  final Future<void> Function() onRefresh;
  final SocietyAdminCommunityRulesRepository repository;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Community rules',
              count: rules.length,
              icon: Icons.rule_folder_outlined,
            ),
            const SizedBox(height: 12),
            if (rules.isEmpty)
              const _EmptyCard(message: 'No community rules are available.')
            else
              for (final rule in rules)
                _RuleCard(rule: rule, repository: repository),
          ],
        ),
      );
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule, required this.repository});

  final SocietyAdminCommunityRule rule;
  final SocietyAdminCommunityRulesRepository repository;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _RuleDetailsPage(
                rule: rule,
                repository: repository,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        rule.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      rule.status,
                      style: TextStyle(
                        color: rule.status == 'ACTIVE'
                            ? AppColors.success
                            : AppColors.grey,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (rule.description?.isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(
                    rule.description!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.grey, fontSize: 13),
                  ),
                ],
                if (rule.fineAmount != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Standard fine: ₹${(rule.fineAmount! / 100).toStringAsFixed(2)}',
                    style: const TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ],
                if (rule.documentUrl?.isNotEmpty == true)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          _openRuleAttachment(context, rule, repository),
                      icon: const Icon(Icons.description_outlined),
                      label: const Text('View attachment'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _ViolationsList extends StatelessWidget {
  const _ViolationsList({
    required this.violations,
    required this.onRefresh,
  });

  final List<SocietyAdminViolation> violations;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Recorded violations',
              count: violations.length,
              icon: Icons.gavel_outlined,
            ),
            const SizedBox(height: 12),
            if (violations.isEmpty)
              const _EmptyCard(message: 'No violations have been recorded.')
            else
              for (final violation in violations)
                Card(
                  color: AppColors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _ViolationDetailsPage(
                          violation: violation,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  violation.ruleTitle,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                violation.status,
                                style: TextStyle(
                                  color: violation.status == 'CLOSED'
                                      ? AppColors.grey
                                      : AppColors.error,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${violation.unitLabel} · ${violation.memberName}',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            violation.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tagged ${_date(violation.createdAt)}'
                            '${violation.fineAmount == null ? '' : ' · Fine ₹${(violation.fineAmount! / 100).toStringAsFixed(2)}'}',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ),
      );
}

class _RuleDetailsPage extends StatelessWidget {
  const _RuleDetailsPage({
    required this.rule,
    required this.repository,
  });

  final SocietyAdminCommunityRule rule;
  final SocietyAdminCommunityRulesRepository repository;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Rule details'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              rule.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            _DetailSection(
              title: 'Status',
              child: Text(rule.status),
            ),
            if (rule.description?.isNotEmpty == true)
              _DetailSection(
                title: 'Description',
                child: SelectableText(rule.description!),
              ),
            if (rule.fineAmount != null)
              _DetailSection(
                title: 'Standard fine',
                child: Text(
                  '₹${(rule.fineAmount! / 100).toStringAsFixed(2)}',
                ),
              ),
            if (rule.documentUrl?.isNotEmpty == true)
              Card(
                color: AppColors.white,
                elevation: 0,
                child: ListTile(
                  leading: const Icon(
                    Icons.attach_file_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Attachment'),
                  subtitle: const Text('Open full-screen'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openRuleAttachment(
                    context,
                    rule,
                    repository,
                  ),
                ),
              ),
          ],
        ),
      );
}

class _ViolationDetailsPage extends StatelessWidget {
  const _ViolationDetailsPage({required this.violation});

  final SocietyAdminViolation violation;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Violation details'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              violation.ruleTitle,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            _DetailSection(
              title: 'Status',
              child: Text(violation.status),
            ),
            _DetailSection(
              title: 'Resident and unit',
              child: Text('${violation.memberName} · ${violation.unitLabel}'),
            ),
            _DetailSection(
              title: 'Description',
              child: SelectableText(violation.description),
            ),
            _DetailSection(
              title: 'Recorded',
              child: Text(_date(violation.createdAt)),
            ),
            if (violation.fineAmount != null)
              _DetailSection(
                title: 'Fine',
                child: Text(
                  '₹${(violation.fineAmount! / 100).toStringAsFixed(2)}',
                ),
              ),
          ],
        ),
      );
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        margin: const EdgeInsets.only(top: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.count,
    required this.icon,
  });

  final String title;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: ListTile(
          leading: Icon(icon, color: AppColors.primary),
          title: Text(title),
          subtitle: const Text('Society-wide,  '),
          trailing: Text(
            '$count',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
}

class _RulesError extends StatelessWidget {
  const _RulesError({required this.message, required this.onRetry});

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

Future<void> _openDocument(
  BuildContext context,
  String url, {
  required Future<InAppFilePreviewData> Function() loadFile,
  String? title,
  bool fullScreen = false,
}) =>
    showInAppFilePreview(
      context,
      url,
      title: title,
      loadFile: loadFile,
      fullScreen: fullScreen,
    );

Future<void> _openRuleAttachment(
  BuildContext context,
  SocietyAdminCommunityRule rule,
  SocietyAdminCommunityRulesRepository repository,
) async {
  final url = rule.documentUrl;
  if (url == null || url.isEmpty) return;
  await _openDocument(
    context,
    url,
    loadFile: () async {
      final document = await repository.downloadRuleDocument(
        ruleId: rule.id,
        documentUrl: url,
      );
      return InAppFilePreviewData(
        bytes: document.bytes,
        fileName: document.fileName,
        contentType: document.contentType,
      );
    },
    title: 'Attachment',
    fullScreen: true,
  );
}

String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/${value.year}';
