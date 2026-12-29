import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../data/opinion_poll_models.dart';

class SocietyAdminOpinionPollFormDialog extends StatefulWidget {
  const SocietyAdminOpinionPollFormDialog({super.key, this.poll});

  final SocietyOpinionPoll? poll;

  @override
  State<SocietyAdminOpinionPollFormDialog> createState() =>
      _SocietyAdminOpinionPollFormDialogState();
}

class _SocietyAdminOpinionPollFormDialogState
    extends State<SocietyAdminOpinionPollFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final List<TextEditingController> _optionControllers;
  late String _audience;
  late bool _allowMultiple;
  DateTime? _publishAt;
  late DateTime _expiresAt;
  String? _formError;

  @override
  void initState() {
    super.initState();
    final poll = widget.poll;
    _titleController = TextEditingController(text: poll?.title ?? '');
    _descriptionController =
        TextEditingController(text: poll?.description ?? '');
    _optionControllers = poll == null || poll.options.isEmpty
        ? [TextEditingController(), TextEditingController()]
        : poll.options
            .map((option) => TextEditingController(text: option.label))
            .toList();
    _audience = poll?.audience ?? 'ALL_OWNERS';
    _allowMultiple = poll?.allowMultiple ?? false;
    _publishAt = poll?.publishAt == null
        ? null
        : DateTime.tryParse(poll!.publishAt!)?.toLocal();
    _expiresAt = DateTime.tryParse(poll?.expiresAt ?? '')?.toLocal() ??
        DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDateTime({required bool publishDate}) async {
    final current = publishDate ? _publishAt : _expiresAt;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current ?? now),
    );
    if (time == null || !mounted) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (publishDate) {
        _publishAt = value;
      } else {
        _expiresAt = value;
      }
      _formError = null;
    });
  }

  void _addOption() {
    if (_optionControllers.length >= 12) return;
    setState(() => _optionControllers.add(TextEditingController()));
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) return;
    setState(() {
      _optionControllers.removeAt(index).dispose();
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final labels = _optionControllers
        .map((controller) => controller.text.trim())
        .toList(growable: false);
    if (labels.toSet().length != labels.length) {
      setState(() => _formError = 'Each option must have a different label.');
      return;
    }
    final now = DateTime.now();
    final originalExpiry =
        DateTime.tryParse(widget.poll?.expiresAt ?? '')?.toLocal();
    final expiryUnchanged = originalExpiry != null &&
        originalExpiry.isAtSameMomentAs(_expiresAt);
    if (!_expiresAt.isAfter(now) && !expiryUnchanged) {
      setState(() => _formError = 'Choose an expiry time in the future.');
      return;
    }
    if (_publishAt != null && !_expiresAt.isAfter(_publishAt!)) {
      setState(() => _formError = 'Expiry must be after the publish time.');
      return;
    }
    final draft = <String, Object?>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'audience': _audience,
      'allowMultiple': _allowMultiple,
      'publishAt': _publishAt?.toUtc().toIso8601String(),
      'options': [
        for (var index = 0; index < labels.length; index++)
          {'label': labels[index], 'sortOrder': index},
      ],
    };
    if (widget.poll == null || !expiryUnchanged) {
      draft['expiresAt'] = _expiresAt.toUtc().toIso8601String();
    }
    Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.poll == null ? 'Create poll' : 'Edit poll'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Question'),
                  maxLength: 180,
                  validator: (value) => value?.trim().isEmpty == true
                      ? 'Enter a poll question.'
                      : null,
                ),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  minLines: 2,
                  maxLines: 4,
                  validator: (value) => value?.trim().isEmpty == true
                      ? 'Enter a description.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _audience,
                  decoration: const InputDecoration(labelText: 'Audience'),
                  items: const [
                    DropdownMenuItem(
                        value: 'ALL_OWNERS', child: Text('All owners')),
                    DropdownMenuItem(
                        value: 'ALL_TENANTS', child: Text('All tenants')),
                    DropdownMenuItem(
                      value: 'ALL_OWNERS_AND_TENANTS',
                      child: Text('Owners and tenants'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _audience = value);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow multiple selections'),
                  value: _allowMultiple,
                  onChanged: (value) =>
                      setState(() => _allowMultiple = value),
                ),
                _dateField(
                  label: 'Publish later (optional)',
                  value: _publishAt,
                  onTap: () => _pickDateTime(publishDate: true),
                  onClear: () => setState(() => _publishAt = null),
                ),
                _dateField(
                  label: 'Expires',
                  value: _expiresAt,
                  onTap: () => _pickDateTime(publishDate: false),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Options',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text('${_optionControllers.length}/12',
                        style: const TextStyle(color: AppColors.grey)),
                    IconButton(
                      tooltip: 'Add option',
                      onPressed:
                          _optionControllers.length < 12 ? _addOption : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
                for (var index = 0;
                    index < _optionControllers.length;
                    index++)
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _optionControllers[index],
                          decoration:
                              InputDecoration(labelText: 'Option ${index + 1}'),
                          validator: (value) => value?.trim().isEmpty == true
                              ? 'Enter an option.'
                              : null,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove option',
                        onPressed: _optionControllers.length > 2
                            ? () => _removeOption(index)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                      ),
                    ],
                  ),
                if (_formError != null) ...[
                  const SizedBox(height: 10),
                  Text(_formError!,
                      style: const TextStyle(color: AppColors.error)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          child: Text(widget.poll == null ? 'Create poll' : 'Save changes'),
        ),
      ],
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(value == null ? 'Publish immediately' : _dateTime(value)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onClear != null && value != null)
            IconButton(
              tooltip: 'Clear publish time',
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded),
            ),
          IconButton(
            tooltip: 'Choose date and time',
            onPressed: onTap,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      onTap: onTap,
    );
  }

  String _dateTime(DateTime value) {
    final local = value.toLocal();
    final date = MaterialLocalizations.of(context).formatMediumDate(local);
    return '$date - ${TimeOfDay.fromDateTime(local).format(context)}';
  }
}
