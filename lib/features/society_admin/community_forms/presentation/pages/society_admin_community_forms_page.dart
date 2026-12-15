import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/widgets/in_app_file_preview.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_community_forms_models.dart';
import '../../data/society_admin_community_forms_repository.dart';

class SocietyAdminCommunityFormsPage extends StatefulWidget {
  const SocietyAdminCommunityFormsPage({
    super.key,
    this.repository,
  });

  final SocietyAdminCommunityFormsRepository? repository;

  @override
  State<SocietyAdminCommunityFormsPage> createState() =>
      _SocietyAdminCommunityFormsPageState();
}

class _SocietyAdminCommunityFormsPageState
    extends State<SocietyAdminCommunityFormsPage> {
  late final SocietyAdminCommunityFormsRepository _repository;
  late Future<SocietyAdminCommunityFormsData> _data;
  String? _selectedFormId;
  Future<List<SocietyAdminCommunityFormResponse>>? _responses;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminCommunityFormsRepository();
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

  void _selectForm(String? formId) {
    setState(() {
      _selectedFormId = formId;
      _responses = formId == null ? null : _repository.loadResponses(formId);
    });
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Community Forms'),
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
                Tab(text: 'Forms'),
                Tab(text: 'Responses'),
                Tab(text: 'Documents'),
              ],
            ),
          ),
          body: FutureBuilder<SocietyAdminCommunityFormsData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _FormsError(
                  message: snapshot.error is SocietyAdminApiException
                      ? (snapshot.error! as SocietyAdminApiException).message
                      : 'Could not load community forms.',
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
                  _FormsList(
                    forms: data.forms,
                    onRefresh: _reload,
                    onView: _showFormDetails,
                  ),
                  _ResponsesList(
                    forms: data.forms,
                    selectedFormId: _selectedFormId,
                    responses: _responses,
                    onSelectForm: _selectForm,
                    onRefresh: _reload,
                  ),
                  _DocumentsList(
                    documents: data.documents,
                    onRefresh: _reload,
                  ),
                ],
              );
            },
          ),
        ),
      );

  Future<void> _showFormDetails(SocietyAdminCommunityForm form) async {
    final details = _repository.loadFormDetails(form.id);
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: FutureBuilder<SocietyAdminCommunityFormDetails>(
          future: details,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _FormDetailsDialog(
                title: form.title,
                error: snapshot.error is SocietyAdminApiException
                    ? (snapshot.error! as SocietyAdminApiException).message
                    : 'Could not load form details.',
              );
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }
            return _FormDetailsDialog(
              title: form.title,
              questions: snapshot.data!.questions,
            );
          },
        ),
      ),
    );
  }
}

class _FormsList extends StatelessWidget {
  const _FormsList({
    required this.forms,
    required this.onRefresh,
    required this.onView,
  });

  final List<SocietyAdminCommunityForm> forms;
  final Future<void> Function() onRefresh;
  final ValueChanged<SocietyAdminCommunityForm> onView;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Community forms',
              count: forms.length,
              icon: Icons.assignment_outlined,
            ),
            const SizedBox(height: 12),
            if (forms.isEmpty)
              const _EmptyCard(message: 'No community forms are available.')
            else
              for (final form in forms)
                Card(
                  color: AppColors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      form.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${form.status} · ${_audience(form.audience)}'
                      '${form.expiresAt == null ? '' : ' · Expires ${_date(form.expiresAt!)}'}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => onView(form),
                  ),
                ),
          ],
        ),
      );
}

class _ResponsesList extends StatelessWidget {
  const _ResponsesList({
    required this.forms,
    required this.selectedFormId,
    required this.responses,
    required this.onSelectForm,
    required this.onRefresh,
  });

  final List<SocietyAdminCommunityForm> forms;
  final String? selectedFormId;
  final Future<List<SocietyAdminCommunityFormResponse>>? responses;
  final ValueChanged<String?> onSelectForm;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedFormId,
              decoration: const InputDecoration(
                labelText: 'Select a form',
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(),
              ),
              items: [
                for (final form in forms)
                  DropdownMenuItem(
                    value: form.id,
                    child: Text(form.title, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: onSelectForm,
            ),
            const SizedBox(height: 12),
            if (responses == null)
              const _EmptyCard(
                message: 'Select a form to view its submitted responses.',
              )
            else
              FutureBuilder<List<SocietyAdminCommunityFormResponse>>(
                future: responses,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _EmptyCard(
                      message: snapshot.error is SocietyAdminApiException
                          ? (snapshot.error! as SocietyAdminApiException)
                              .message
                          : 'Could not load responses.',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  }
                  if (snapshot.data!.isEmpty) {
                    return const _EmptyCard(
                      message: 'No responses have been submitted.',
                    );
                  }
                  return Column(
                    children: [
                      for (final response in snapshot.data!)
                        _ResponseCard(response: response),
                    ],
                  );
                },
              ),
          ],
        ),
      );
}

class _ResponseCard extends StatelessWidget {
  const _ResponseCard({required this.response});

  final SocietyAdminCommunityFormResponse response;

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
              Text(
                '${response.unitLabel} · ${response.submittedByName}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Submitted ${_date(response.submittedAt)}',
                style: const TextStyle(color: AppColors.grey, fontSize: 12),
              ),
              for (final answer in response.answers) ...[
                const Divider(height: 20),
                Text(
                  answer.label,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(_answerText(answer.value)),
              ],
            ],
          ),
        ),
      );
}

class _DocumentsList extends StatelessWidget {
  const _DocumentsList({
    required this.documents,
    required this.onRefresh,
  });

  final List<SocietyAdminCommunityFormDocument> documents;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'Reference documents',
              count: documents.length,
              icon: Icons.folder_open_outlined,
            ),
            const SizedBox(height: 12),
            if (documents.isEmpty)
              const _EmptyCard(message: 'No reference documents are available.')
            else
              for (final document in documents)
                Card(
                  color: AppColors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(document.label),
                    subtitle: Text(
                      [
                        if (document.uploadedByName?.isNotEmpty == true)
                          'Uploaded by ${document.uploadedByName}',
                        _date(document.createdAt),
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.visibility_outlined),
                    onTap: () => _openDocument(
                      context,
                      document.fileUrl,
                      title: document.label,
                    ),
                  ),
                ),
          ],
        ),
      );
}

class _FormDetailsDialog extends StatelessWidget {
  const _FormDetailsDialog({
    required this.title,
    this.questions = const [],
    this.error,
  });

  final String title;
  final List<SocietyAdminCommunityFormQuestion> questions;
  final String? error;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: error != null
              ? Text(error!)
              : questions.isEmpty
                  ? const Text('This form has no questions.')
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        for (var index = 0; index < questions.length; index++)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title:
                                Text('${index + 1}. ${questions[index].label}'),
                            subtitle: Text(
                              '${questions[index].type}'
                              '${questions[index].required ? ' · Required' : ''}'
                              '${questions[index].options.isEmpty ? '' : '\n${questions[index].options.join(', ')}'}',
                            ),
                          ),
                      ],
                    ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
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

class _FormsError extends StatelessWidget {
  const _FormsError({required this.message, required this.onRetry});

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
  String? title,
}) =>
    showInAppFilePreview(context, url, title: title);

String _answerText(Object value) =>
    value is List<String> ? value.join(', ') : value as String;

String _audience(String audience) => switch (audience) {
      'EVERYONE' => 'Everyone',
      'OWNERS_AND_TENANTS' => 'Owners and Tenants',
      'OWNERS_ONLY' => 'Owners Only',
      'TENANTS_ONLY' => 'Tenants Only',
      'ALL_MEMBERS' => 'All Members',
      _ => audience,
    };

String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/${value.year}';
