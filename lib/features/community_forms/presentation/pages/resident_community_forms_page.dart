import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/community_forms_models.dart';
import '../../data/community_forms_repository.dart';

class ResidentCommunityFormsPage extends StatefulWidget {
  const ResidentCommunityFormsPage({super.key});

  @override
  State<ResidentCommunityFormsPage> createState() =>
      _ResidentCommunityFormsPageState();
}

class _ResidentCommunityFormsPageState
    extends State<ResidentCommunityFormsPage> {
  final CommunityFormsRepository _repository = CommunityFormsRepository();
  bool _loading = true;
  String? _error;
  ResidentCommunityFormsResult? _forms;

  @override
  void initState() {
    super.initState();
    _loadForms();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _loadForms() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final forms = await _repository.loadMyForms();
      if (!mounted) return;
      setState(() {
        _forms = forms;
        _loading = false;
      });
    } on CommunityFormsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _openForm(ResidentCommunityFormWithQuestions form) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FillCommunityFormSheet(
        repository: _repository,
        form: form,
      ),
    );
    if (!mounted || submitted != true) return;
    _showMessage('Form submitted successfully.');
    await _loadForms();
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
    final forms = _forms;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Community Forms'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadForms,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _FormsError(message: _error!, onRetry: _loadForms)
              : forms == null
                  ? _FormsError(
                      message: 'No forms data was returned.',
                      onRetry: _loadForms,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadForms,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                        children: [
                          const _FormsIntroCard(),
                          const SizedBox(height: 22),
                          _SectionTitle(
                            title: 'To Fill',
                            count: forms.toFill.length,
                            icon: Icons.edit_document,
                          ),
                          const SizedBox(height: 10),
                          if (forms.toFill.isEmpty)
                            const _FormsEmptyState(
                              text: 'Nothing to fill out right now.',
                              icon: Icons.task_alt_rounded,
                            )
                          else
                            ...forms.toFill.map(
                              (form) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _ToFillCard(
                                  form: form.form,
                                  onFill: () => _openForm(form),
                                ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          _SectionTitle(
                            title: 'Submitted',
                            count: forms.submitted.length,
                            icon: Icons.check_circle_outline_rounded,
                          ),
                          const SizedBox(height: 10),
                          if (forms.submitted.isEmpty)
                            const _FormsEmptyState(
                              text: 'No forms submitted yet.',
                              icon: Icons.inbox_outlined,
                            )
                          else
                            ...forms.submitted.map(
                              (submission) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _SubmittedCard(submission: submission),
                              ),
                            ),
                        ],
                      ),
                    ),
    );
  }
}

class _FillCommunityFormSheet extends StatefulWidget {
  const _FillCommunityFormSheet({
    required this.repository,
    required this.form,
  });

  final CommunityFormsRepository repository;
  final ResidentCommunityFormWithQuestions form;

  @override
  State<_FillCommunityFormSheet> createState() =>
      _FillCommunityFormSheetState();
}

class _FillCommunityFormSheetState extends State<_FillCommunityFormSheet> {
  final Map<String, Object> _answers = {};
  final Map<String, TextEditingController> _textControllers = {};
  String? _uploadingQuestionId;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(ResidentCommunityFormQuestion question) {
    return _textControllers.putIfAbsent(
      question.id,
      () => TextEditingController(),
    );
  }

  void _setTextAnswer(ResidentCommunityFormQuestion question, String value) {
    if (value.isEmpty) {
      _answers.remove(question.id);
    } else {
      _answers[question.id] = value;
    }
  }

  void _toggleOption(ResidentCommunityFormQuestion question, String option) {
    final current = List<String>.from(
      _answers[question.id] is List ? _answers[question.id]! as List : const [],
    );
    if (current.contains(option)) {
      current.remove(option);
    } else {
      current.add(option);
    }
    if (current.isEmpty) {
      _answers.remove(question.id);
    } else {
      _answers[question.id] = current;
    }
    setState(() {});
  }

  Future<void> _uploadAnswerFile(
    ResidentCommunityFormQuestion question,
  ) async {
    setState(() => _error = null);
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty || !mounted) return;
      final file = files.single;
      setState(() => _uploadingQuestionId = question.id);
      final url = await widget.repository.uploadAnswerFile(
        CommunityFormUploadFile.fromPlatformFile(file),
      );
      if (!mounted) return;
      setState(() {
        _answers[question.id] = url;
        _uploadingQuestionId = null;
      });
    } on CommunityFormsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _uploadingQuestionId = null;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not select or upload the file: ${error.message}';
        _uploadingQuestionId = null;
      });
    }
  }

  void _submit() {
    for (final question in widget.form.questions) {
      if (!question.required) continue;
      final answer = _answers[question.id];
      final isEmpty =
          answer == null || answer == '' || (answer is List && answer.isEmpty);
      if (isEmpty) {
        setState(() => _error = '"${question.label}" is required.');
        return;
      }
    }
    _sendAnswers();
  }

  Future<void> _sendAnswers() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final answers = widget.form.questions
        .where((question) => _answers.containsKey(question.id))
        .map(
          (question) => <String, Object>{
            'questionId': question.id,
            'value': _answers[question.id]!,
          },
        )
        .toList(growable: false);
    try {
      await widget.repository.submitForm(
        formId: widget.form.form.id,
        answers: answers,
      );
      if (mounted) Navigator.pop(context, true);
    } on CommunityFormsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message.toLowerCase().contains('already')
            ? 'You have already submitted this form.'
            : error.message;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: FractionallySizedBox(
        heightFactor: 0.9,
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
                        form.form.title,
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
                          _busy ? null : () => Navigator.pop(context, false),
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
                    if (form.form.description?.isNotEmpty == true) ...[
                      Text(
                        form.form.description!,
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    ...form.questions.map(_buildQuestion),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.redTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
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
                          onPressed: _busy
                              ? null
                              : () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: Text(
                            _submitting ? 'Submitting…' : 'Submit',
                          ),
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

  bool get _busy => _submitting || _uploadingQuestionId != null;

  Widget _buildQuestion(ResidentCommunityFormQuestion question) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              children: [
                TextSpan(text: question.label),
                if (question.required)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: AppColors.error),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          switch (question.type) {
            'SHORT_TEXT' => TextField(
                controller: _controllerFor(question),
                onChanged: (value) => _setTextAnswer(question, value),
                textCapitalization: TextCapitalization.sentences,
                decoration: _answerDecoration('Your answer'),
              ),
            'PARAGRAPH' => TextField(
                controller: _controllerFor(question),
                onChanged: (value) => _setTextAnswer(question, value),
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 5,
                decoration: _answerDecoration('Your answer'),
              ),
            'SINGLE_CHOICE' => _buildSingleChoice(question),
            'MULTI_CHOICE' => _buildMultiChoice(question),
            'DROPDOWN' => _buildDropdown(question),
            'FILE_UPLOAD' => _buildFileUpload(question),
            _ => const SizedBox.shrink(),
          },
        ],
      ),
    );
  }

  Widget _buildSingleChoice(ResidentCommunityFormQuestion question) {
    final selected = _answers[question.id] as String?;
    if (question.options.isEmpty) {
      return const Text(
        'No options are available for this question.',
        style: TextStyle(color: AppColors.grey, fontSize: 12),
      );
    }
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: (value) {
        if (value != null) {
          setState(() => _answers[question.id] = value);
        }
      },
      child: Column(
        children: question.options.map((option) {
          return RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            title: Text(option, style: const TextStyle(fontSize: 13)),
            value: option,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMultiChoice(ResidentCommunityFormQuestion question) {
    final selected = _answers[question.id] is List
        ? _answers[question.id]! as List<String>
        : const <String>[];
    if (question.options.isEmpty) {
      return const Text(
        'No options are available for this question.',
        style: TextStyle(color: AppColors.grey, fontSize: 12),
      );
    }
    return Column(
      children: question.options.map((option) {
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          title: Text(option, style: const TextStyle(fontSize: 13)),
          value: selected.contains(option),
          onChanged: (_) => _toggleOption(question, option),
          controlAffinity: ListTileControlAffinity.leading,
        );
      }).toList(),
    );
  }

  Widget _buildDropdown(ResidentCommunityFormQuestion question) {
    if (question.options.isEmpty) {
      return const Text(
        'No options are available for this question.',
        style: TextStyle(color: AppColors.grey, fontSize: 12),
      );
    }
    final value = _answers[question.id] as String?;
    return DropdownButtonFormField<String>(
      initialValue: question.options.contains(value) ? value : null,
      decoration: _answerDecoration('Select an option'),
      items: question.options
          .map(
            (option) => DropdownMenuItem(
              value: option,
              child: Text(option, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (value) {
        setState(() {
          if (value == null) {
            _answers.remove(question.id);
          } else {
            _answers[question.id] = value;
          }
        });
      },
    );
  }

  Widget _buildFileUpload(ResidentCommunityFormQuestion question) {
    final answerUrl = _answers[question.id] as String?;
    final uploading = _uploadingQuestionId == question.id;
    final fileName =
        answerUrl == null ? null : Uri.tryParse(answerUrl)?.pathSegments.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _uploadAnswerFile(question),
          icon: uploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload_file_outlined),
          label: Text(uploading ? 'Uploading…' : 'Choose file'),
        ),
        if (fileName?.isNotEmpty == true) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 15,
                color: AppColors.success,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  fileName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.success,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Remove file',
                visualDensity: VisualDensity.compact,
                onPressed: _busy
                    ? null
                    : () => setState(() => _answers.remove(question.id)),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
        ],
      ],
    );
  }

  InputDecoration _answerDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.lightGrey),
        ),
      );
}

class _FormsIntroCard extends StatelessWidget {
  const _FormsIntroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.description_outlined,
              color: AppColors.accentLight, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Forms for your unit',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Complete published society forms and review your submissions.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.35,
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

class _ToFillCard extends StatelessWidget {
  const _ToFillCard({required this.form, required this.onFill});

  final ResidentCommunityForm form;
  final VoidCallback onFill;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              form.title,
              style: const TextStyle(
                color: AppColors.black,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            if (form.description?.isNotEmpty == true) ...[
              const SizedBox(height: 5),
              Text(
                form.description!,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
            if (form.expiresAt != null) ...[
              const SizedBox(height: 7),
              Text(
                'Closes ${_dateTime(form.expiresAt!)}',
                style: const TextStyle(color: AppColors.grey, fontSize: 11),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: onFill,
                icon: const Icon(Icons.edit_document, size: 17),
                label: const Text('Fill out'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmittedCard extends StatelessWidget {
  const _SubmittedCard({required this.submission});

  final ResidentSubmittedCommunityForm submission;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.greenTint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    submission.form.title,
                    style: const TextStyle(
                      color: AppColors.black,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Submitted ${_dateTime(submission.submittedAt)}',
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            const _StatusTag(),
          ],
        ),
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.greenTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Submitted',
        style: TextStyle(
          color: AppColors.success,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class _FormsEmptyState extends StatelessWidget {
  const _FormsEmptyState({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppColors.grey),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormsError extends StatelessWidget {
  const _FormsError({required this.message, required this.onRetry});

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

String _dateTime(DateTime date) {
  final local = date.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour < 12 ? 'AM' : 'PM';
  return '${_date(local)} $hour:$minute $period';
}

String _date(DateTime date) {
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')} '
      '${_monthNames[local.month - 1]} ${local.year}';
}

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
