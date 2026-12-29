import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/utils/html_to_plain_text.dart';
import '../../../data/society_admin_api.dart';
import '../../data/pet_agreement_models.dart';
import '../../data/pet_agreement_repository.dart';

class SocietyAdminPetAgreementPage extends StatefulWidget {
  const SocietyAdminPetAgreementPage({super.key});

  @override
  State<SocietyAdminPetAgreementPage> createState() =>
      _SocietyAdminPetAgreementPageState();
}

class _SocietyAdminPetAgreementPageState
    extends State<SocietyAdminPetAgreementPage> {
  final PetAgreementRepository _repository = PetAgreementRepository();
  late Future<List<PetAgreementVersion>> _versions;
  final Map<String, Future<List<PetAgreementAcceptanceRow>>> _reports = {};

  @override
  void initState() {
    super.initState();
    _versions = _repository.loadVersions();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    final future = _repository.loadVersions();
    setState(() {
      _reports.clear();
      _versions = future;
    });
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _editDraft({PetAgreementVersion? draft}) async {
    final input = await showDialog<_DraftInput>(
      context: context,
      builder: (_) => _DraftDialog(draft: draft),
    );
    if (input == null) return;
    try {
      if (draft == null) {
        await _repository.createDraft(
          version: input.version,
          title: input.title,
          agreementText: input.agreementText,
        );
      } else {
        await _repository.updateDraft(
          version: input.version,
          title: input.title,
          agreementText: input.agreementText,
        );
      }
      if (mounted) await _refresh();
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _publishDraft() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish pet agreement?'),
        content: const Text(
          'Residents will be asked to review and accept this version. '
          'The currently published version will become inactive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.publishDraft();
      if (mounted) await _refresh();
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _deleteVersion(PetAgreementVersion version) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete agreement version?'),
        content: Text('Version ${version.version} will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteVersion(version.id);
      if (mounted) await _refresh();
    } on SocietyAdminApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  void _loadReport(String versionId) {
    setState(() {
      _reports[versionId] = _repository.loadAcceptanceReport(versionId);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: const Text('Pet Agreement'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: FutureBuilder<List<PetAgreementVersion>>(
          future: _versions,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _ErrorState(
                message: snapshot.error.toString(),
                onRetry: _refresh,
              );
            }
            final versions = snapshot.data!;
            final draft =
                versions.where((version) => version.isDraft).firstOrNull;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: AppColors.white,
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(
                        Icons.description_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        draft == null
                            ? 'Create a draft agreement'
                            : 'Version ${draft.version} is a draft',
                      ),
                      subtitle: const Text(
                        'Draft changes are not visible to residents until published.',
                      ),
                      trailing: FilledButton(
                        onPressed: () => _editDraft(draft: draft),
                        child: Text(draft == null ? 'New draft' : 'Edit'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (versions.isEmpty)
                    const Card(
                      color: AppColors.white,
                      elevation: 0,
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('No pet agreement versions yet.'),
                      ),
                    )
                  else
                    for (final version in versions)
                      _VersionCard(
                        version: version,
                        report: _reports[version.id],
                        onExpand: () => _loadReport(version.id),
                        onEdit: version.isDraft
                            ? () => _editDraft(draft: version)
                            : null,
                        onPublish: version.isDraft ? _publishDraft : null,
                        onDelete: version.isActive
                            ? null
                            : () => _deleteVersion(version),
                      ),
                ],
              ),
            );
          },
        ),
      );
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({
    required this.version,
    required this.report,
    required this.onExpand,
    required this.onEdit,
    required this.onPublish,
    required this.onDelete,
  });

  final PetAgreementVersion version;
  final Future<List<PetAgreementAcceptanceRow>>? report;
  final VoidCallback onExpand;
  final VoidCallback? onEdit;
  final VoidCallback? onPublish;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final color = version.isActive
        ? AppColors.success
        : version.isDraft
            ? AppColors.primary
            : AppColors.grey;
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        onExpansionChanged: (expanded) {
          if (expanded && report == null) onExpand();
        },
        title: Text(
          version.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Version ${version.version} · ${version.status} · '
          '${version.acceptanceCount} acceptances',
          style: TextStyle(color: color, fontSize: 12),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        children: [
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text('${version.title} · ${version.version}'),
                    content: SizedBox(
                      width: 520,
                      height: MediaQuery.sizeOf(context).height * 0.6,
                      child: SingleChildScrollView(
                        child: SelectableText(
                          htmlToPlainText(version.agreementText),
                          style: const TextStyle(height: 1.45),
                        ),
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('View agreement'),
              ),
              if (onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
              if (onPublish != null)
                TextButton.icon(
                  onPressed: onPublish,
                  icon: const Icon(Icons.publish_outlined, size: 16),
                  label: const Text('Publish'),
                ),
              if (onDelete != null)
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Delete'),
                ),
            ],
          ),
          const Divider(height: 1),
          const SizedBox(height: 8),
          FutureBuilder<List<PetAgreementAcceptanceRow>>(
            future: report,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Row(
                  children: [
                    Expanded(child: Text(snapshot.error.toString())),
                    TextButton(onPressed: onExpand, child: const Text('Retry')),
                  ],
                );
              }
              final rows = snapshot.data ?? const [];
              if (rows.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('No residents found in the acceptance report.'),
                );
              }
              return Column(
                children: [
                  for (final row in rows)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        row.memberName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        [
                          if (row.blockName?.isNotEmpty == true) row.blockName!,
                          row.unitLabel,
                          row.memberType.replaceAll('_', ' '),
                        ].join(' · '),
                      ),
                      trailing: Text(
                        row.status,
                        style: TextStyle(
                          color: row.status == 'Accepted'
                              ? AppColors.success
                              : AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DraftInput {
  const _DraftInput({
    required this.version,
    required this.title,
    required this.agreementText,
  });

  final String version;
  final String title;
  final String agreementText;
}

class _DraftDialog extends StatefulWidget {
  const _DraftDialog({this.draft});

  final PetAgreementVersion? draft;

  @override
  State<_DraftDialog> createState() => _DraftDialogState();
}

class _DraftDialogState extends State<_DraftDialog> {
  late final TextEditingController _version;
  late final TextEditingController _title;
  late final TextEditingController _text;
  String? _error;

  @override
  void initState() {
    super.initState();
    _version = TextEditingController(text: widget.draft?.version ?? '');
    _title = TextEditingController(text: widget.draft?.title ?? '');
    _text = TextEditingController(text: widget.draft?.agreementText ?? '');
  }

  @override
  void dispose() {
    _version.dispose();
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final version = _version.text.trim();
    final title = _title.text.trim();
    final text = _text.text.trim();
    if (version.isEmpty || title.isEmpty || text.isEmpty) {
      setState(() => _error = 'Enter a version, title, and agreement text.');
      return;
    }
    Navigator.pop(
      context,
      _DraftInput(version: version, title: title, agreementText: text),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.draft == null ? 'New draft' : 'Edit draft'),
        content: SizedBox(
          width: 560,
          height: MediaQuery.sizeOf(context).height * 0.6,
          child: Column(
            children: [
              TextField(
                controller: _version,
                onChanged: (_) => setState(() => _error = null),
                decoration: const InputDecoration(labelText: 'Version'),
              ),
              TextField(
                controller: _title,
                onChanged: (_) => setState(() => _error = null),
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: TextField(
                  controller: _text,
                  onChanged: (_) => setState(() => _error = null),
                  expands: true,
                  minLines: null,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    labelText: 'Agreement text',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(onPressed: _submit, child: const Text('Save')),
        ],
      );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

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
