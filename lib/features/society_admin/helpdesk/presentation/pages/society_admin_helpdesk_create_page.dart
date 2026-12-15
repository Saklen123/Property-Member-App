import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../features/helpdesk/data/helpdesk_repository.dart';
import '../../../../../features/society_admin/units_users/data/units_users_models.dart';

class SocietyAdminHelpdeskCreatePage extends StatefulWidget {
  const SocietyAdminHelpdeskCreatePage({
    super.key,
    required this.categories,
    required this.units,
  });

  final List<HelpdeskCategory> categories;
  final List<SocietyAdminUnit> units;

  @override
  State<SocietyAdminHelpdeskCreatePage> createState() =>
      _SocietyAdminHelpdeskCreatePageState();
}

class _SocietyAdminHelpdeskCreatePageState
    extends State<SocietyAdminHelpdeskCreatePage> {
  static const _maxAttachments = 5;

  final _repository = HelpdeskRepository();
  final _descriptionController = TextEditingController();
  String _requestType = 'PERSONAL';
  String? _categoryId;
  String? _unitId;
  String? _subCategory;
  DateTime? _preferredServiceDate;
  TimeOfDay? _serviceTime;
  bool _isUrgent = false;
  bool _uploading = false;
  bool _saving = false;
  String? _errorMessage;
  final List<HelpdeskAttachment> _attachments = [];

  @override
  void initState() {
    super.initState();
    if (widget.units.isNotEmpty) {
      _unitId = widget.units.first.id;
    } else {
      _requestType = 'COMMUNITY';
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _repository.close();
    super.dispose();
  }

  HelpdeskCategory? get _selectedCategory {
    for (final category in widget.categories) {
      if (category.id == _categoryId) return category;
    }
    return null;
  }

  void _changeRequestType(String value) {
    setState(() {
      _requestType = value;
      if (value == 'COMMUNITY') {
        _unitId = null;
      } else if (_unitId == null && widget.units.isNotEmpty) {
        _unitId = widget.units.first.id;
      }
      _errorMessage = null;
    });
  }

  Future<void> _chooseServiceDate() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _preferredServiceDate ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 5),
      helpText: 'Choose preferred service date',
    );
    if (selected != null) {
      setState(() => _preferredServiceDate = selected);
    }
  }

  Future<void> _chooseServiceTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _serviceTime ?? TimeOfDay.now(),
    );
    if (selected != null) setState(() => _serviceTime = selected);
  }

  Future<void> _addAttachments() async {
    late final List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(type: FileType.any);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
            () => _errorMessage = 'Could not choose files: ${error.message}');
      }
      return;
    }
    if (files.isEmpty || !mounted) return;
    if (_attachments.length + files.length > _maxAttachments) {
      setState(() {
        _errorMessage = 'You can attach up to $_maxAttachments files.';
      });
      return;
    }

    setState(() {
      _uploading = true;
      _errorMessage = null;
    });
    try {
      for (final file in files) {
        final attachment = await _repository.uploadAdminAttachment(file);
        if (!mounted) return;
        setState(() => _attachments.add(attachment));
      }
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _submit() async {
    final description = _descriptionController.text.trim();
    if (_categoryId == null) {
      setState(() => _errorMessage = 'Select a request category.');
      return;
    }
    if (_requestType == 'PERSONAL' && _unitId == null) {
      setState(
          () => _errorMessage = 'Select a unit for this personal request.');
      return;
    }
    if (description.isEmpty) {
      setState(() => _errorMessage = 'Enter a description for the request.');
      return;
    }
    if (_uploading) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      await _repository.createAdminTicket(
        requestType: _requestType,
        categoryId: _categoryId!,
        description: description,
        isUrgent: _isUrgent,
        unitId: _unitId,
        subCategory: _subCategory,
        preferredServiceDate: _preferredServiceDate == null
            ? null
            : _formatDate(_preferredServiceDate!),
        serviceTime: _serviceTime == null ? null : _formatTime(_serviceTime!),
        attachmentUrls: _attachments.map((item) => item.url).toList(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = _selectedCategory;
    final subCategories = category?.subCategories ?? const <String>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Create Helpdesk Request',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Request details',
            style: TextStyle(
              color: AppColors.black,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'PERSONAL',
                label: Text('Personal'),
                icon: Icon(Icons.home_outlined),
              ),
              ButtonSegment(
                value: 'COMMUNITY',
                label: Text('Community'),
                icon: Icon(Icons.groups_outlined),
              ),
            ],
            selected: {_requestType},
            onSelectionChanged: (selection) =>
                _changeRequestType(selection.first),
          ),
          if (_requestType == 'PERSONAL') ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _unitId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Unit'),
              items: widget.units
                  .map(
                    (unit) => DropdownMenuItem(
                      value: unit.id,
                      child: Text(unit.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _unitId = value),
            ),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _categoryId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Category'),
            items: widget.categories
                .map(
                  (category) => DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() {
                _categoryId = value;
                _subCategory = null;
              });
            },
          ),
          const SizedBox(height: 14),
          if (subCategories.isEmpty)
            TextFormField(
              initialValue: _subCategory,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Subcategory',
                hintText: 'Optional',
              ),
              onChanged: (value) =>
                  _subCategory = value.trim().isEmpty ? null : value.trim(),
            )
          else
            DropdownButtonFormField<String?>(
              initialValue: _subCategory,
              decoration: const InputDecoration(labelText: 'Subcategory'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('No subcategory'),
                ),
                for (final subCategory in subCategories)
                  DropdownMenuItem<String?>(
                    value: subCategory,
                    child: Text(subCategory),
                  ),
              ],
              onChanged: (value) => setState(() => _subCategory = value),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _descriptionController,
            maxLines: 5,
            maxLength: 3000,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'Describe the request or issue',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _chooseServiceDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _preferredServiceDate == null
                        ? 'Service date'
                        : _formatDate(_preferredServiceDate!),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _chooseServiceTime,
                  icon: const Icon(Icons.schedule_rounded),
                  label: Text(
                    _serviceTime == null
                        ? 'Service time'
                        : _serviceTime!.format(context),
                  ),
                ),
              ),
            ],
          ),
          if (_preferredServiceDate != null || _serviceTime != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() {
                  _preferredServiceDate = null;
                  _serviceTime = null;
                }),
                child: const Text('Clear service schedule'),
              ),
            ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _isUrgent,
            onChanged: (value) => setState(() => _isUrgent = value ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'Mark as urgent',
              style: TextStyle(
                color: AppColors.error,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _uploading || _attachments.length >= _maxAttachments
                ? null
                : _addAttachments,
            icon: _uploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.attach_file_rounded),
            label: Text(
              _uploading
                  ? 'Uploading…'
                  : 'Add attachments (${_attachments.length}/$_maxAttachments)',
            ),
          ),
          for (var index = 0; index < _attachments.length; index++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.insert_drive_file_outlined,
                color: AppColors.primary,
              ),
              title: Text(
                _attachments[index].fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(_formatFileSize(_attachments[index].fileSize)),
              trailing: IconButton(
                tooltip: 'Remove attachment',
                onPressed: _saving
                    ? null
                    : () => setState(() => _attachments.removeAt(index)),
                icon: const Icon(Icons.close_rounded, color: AppColors.error),
              ),
            ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving || _uploading ? null : _submit,
            icon: _saving
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.send_rounded, size: 18),
            label: Text(_saving ? 'Creating request…' : 'Create request'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _formatTime(TimeOfDay value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

String _formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
