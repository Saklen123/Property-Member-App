import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/helpdesk_repository.dart';

class NewHelpdeskRequestPage extends StatefulWidget {
  const NewHelpdeskRequestPage({super.key});

  @override
  State<NewHelpdeskRequestPage> createState() => _NewHelpdeskRequestPageState();
}

class _NewHelpdeskRequestPageState extends State<NewHelpdeskRequestPage> {
  static const _maxAttachments = 5;

  final _repository = HelpdeskRepository();
  final _descriptionController = TextEditingController();
  late Future<List<HelpdeskCategory>> _categoriesFuture;
  String _requestType = 'PERSONAL';
  String? _categoryId;
  String? _subCategory;
  final List<HelpdeskAttachment> _attachments = [];
  bool _isUrgent = false;
  bool _isUploading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = _repository.loadCategories();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _repository.close();
    super.dispose();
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
      _isUploading = true;
      _errorMessage = null;
    });
    try {
      for (final file in files) {
        final attachment = await _repository.uploadAttachment(file);
        if (!mounted) return;
        setState(() => _attachments.add(attachment));
      }
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _submit() async {
    final description = _descriptionController.text.trim();
    if (_categoryId == null) {
      setState(() => _errorMessage = 'Please select a category.');
      return;
    }
    if (description.isEmpty) {
      setState(() => _errorMessage = 'Please describe your request.');
      return;
    }
    if (_isUploading) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await _repository.createTicket(
        requestType: _requestType,
        categoryId: _categoryId!,
        description: description,
        isUrgent: _isUrgent,
        subCategory: _subCategory,
        attachmentUrls: _attachments.map((item) => item.url).toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on HelpdeskException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('New Request'),
      ),
      body: FutureBuilder<List<HelpdeskCategory>>(
        future: _categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _LoadCategoriesError(
              message: snapshot.error.toString(),
              onRetry: () {
                setState(
                  () => _categoriesFuture = _repository.loadCategories(),
                );
              },
            );
          }
          return _buildForm(snapshot.data ?? const []);
        },
      ),
    );
  }

  Widget _buildForm(List<HelpdeskCategory> categories) {
    final selectedCategory =
        categories.where((category) => category.id == _categoryId).firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
      children: [
        const Text(
          'Raise a HelpDesk request',
          style: TextStyle(
            color: AppColors.black,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Share the details and our team will get back to you.',
          style: TextStyle(color: AppColors.grey, fontSize: 13),
        ),
        const SizedBox(height: 20),
        _FormCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('Request type'),
              const SizedBox(height: 8),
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
                onSelectionChanged: (selection) {
                  setState(() => _requestType = selection.first);
                },
              ),
              if (_requestType == 'PERSONAL') ...[
                const SizedBox(height: 8),
                const Text(
                  'This request will be linked to your resident flat.',
                  style: TextStyle(color: AppColors.grey, fontSize: 11),
                ),
              ],
              const SizedBox(height: 18),
              const _FieldLabel('Category *'),
              const SizedBox(height: 7),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                isExpanded: true,
                decoration: _inputDecoration('Select category'),
                items: [
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _categoryId = value;
                    _subCategory = null;
                    _errorMessage = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Subcategory'),
              const SizedBox(height: 7),
              if (_categoryId == null)
                const _DisabledField(
                  text: 'Select a category first',
                )
              else if (selectedCategory == null ||
                  selectedCategory.subCategories.isEmpty)
                const _DisabledField(text: 'No subcategories defined')
              else
                DropdownButtonFormField<String>(
                  initialValue: _subCategory,
                  isExpanded: true,
                  decoration: _inputDecoration('Select subcategory'),
                  items: [
                    for (final subCategory in selectedCategory.subCategories)
                      DropdownMenuItem(
                        value: subCategory,
                        child: Text(subCategory),
                      ),
                  ],
                  onChanged: (value) => setState(() => _subCategory = value),
                ),
              const SizedBox(height: 16),
              const _FieldLabel('Write your request *'),
              const SizedBox(height: 7),
              TextField(
                controller: _descriptionController,
                maxLines: 5,
                maxLength: 3000,
                decoration: _inputDecoration(
                  'Describe the issue so we can assist you.',
                ),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
              ),
              const SizedBox(height: 12),
              const _FieldLabel('Attachments'),
              const SizedBox(height: 4),
              const Text(
                'Up to $_maxAttachments files',
                style: TextStyle(color: AppColors.grey, fontSize: 11),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed:
                    _isUploading || _attachments.length >= _maxAttachments
                        ? null
                        : _addAttachments,
                icon: _isUploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.attach_file_rounded),
                label: Text(
                  _isUploading
                      ? 'Uploading…'
                      : _attachments.length >= _maxAttachments
                          ? 'Maximum files reached'
                          : 'Choose files',
                ),
              ),
              if (_attachments.isNotEmpty) ...[
                const SizedBox(height: 5),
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
                    subtitle:
                        Text(_formatFileSize(_attachments[index].fileSize)),
                    trailing: IconButton(
                      tooltip: 'Remove attachment',
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() => _attachments.removeAt(index)),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.error,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 4),
              CheckboxListTile(
                value: _isUrgent,
                onChanged: (value) =>
                    setState(() => _isUrgent = value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'This is urgent',
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSubmitting || _isUploading ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(_isSubmitting ? 'Submitting…' : 'Submit Request'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lightGrey),
      ),
      child: child,
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.black,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _DisabledField extends StatelessWidget {
  const _DisabledField({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.slateTint,
        border: Border.all(color: AppColors.lightGrey),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.grey, fontSize: 13),
      ),
    );
  }
}

class _LoadCategoriesError extends StatelessWidget {
  const _LoadCategoriesError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.lightGrey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
    );

String _formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
