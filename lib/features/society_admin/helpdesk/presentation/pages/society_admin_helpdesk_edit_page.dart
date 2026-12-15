import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../helpdesk/data/helpdesk_repository.dart';

class SocietyAdminHelpdeskEditPage extends StatefulWidget {
  const SocietyAdminHelpdeskEditPage({
    super.key,
    required this.repository,
    required this.ticket,
    required this.categories,
  });

  final HelpdeskRepository repository;
  final HelpdeskTicket ticket;
  final List<HelpdeskCategory> categories;

  @override
  State<SocietyAdminHelpdeskEditPage> createState() =>
      _SocietyAdminHelpdeskEditPageState();
}

class _SocietyAdminHelpdeskEditPageState
    extends State<SocietyAdminHelpdeskEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descriptionController;
  late final TextEditingController _subCategoryController;
  late String _categoryId;
  late bool _isUrgent;
  DateTime? _preferredServiceDate;
  TimeOfDay? _serviceTime;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ticket = widget.ticket;
    _categoryId = ticket.categoryId;
    _descriptionController = TextEditingController(text: ticket.description);
    _subCategoryController =
        TextEditingController(text: ticket.subCategory ?? '');
    _isUrgent = ticket.isUrgent;
    final dateText = ticket.preferredServiceDate;
    _preferredServiceDate =
        dateText == null ? null : DateTime.tryParse(dateText);
    _serviceTime = _parseTime(ticket.serviceTime);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _subCategoryController.dispose();
    super.dispose();
  }

  Future<void> _chooseServiceDate() async {
    final today = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _preferredServiceDate ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 5),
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.repository.updateAdminTicketFields(
        id: widget.ticket.id,
        categoryId: _categoryId,
        description: _descriptionController.text.trim(),
        isUrgent: _isUrgent,
        subCategory: _subCategoryController.text.trim().isEmpty
            ? null
            : _subCategoryController.text.trim(),
        preferredServiceDate: _preferredServiceDate == null
            ? null
            : _formatDate(_preferredServiceDate!),
        serviceTime: _serviceTime == null ? null : _formatTime(_serviceTime!),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on HelpdeskException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.categories.any(
      (category) => category.id == _categoryId,
    )
        ? widget.categories
        : [
            HelpdeskCategory(
              id: _categoryId,
              name: widget.ticket.categoryName,
              subCategories: const [],
            ),
            ...widget.categories,
          ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text(
          'Edit Helpdesk Request',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              widget.ticket.ticketNumber,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _categoryId = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _subCategoryController,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Subcategory',
                hintText: 'Optional',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              maxLines: 5,
              maxLength: 3000,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Description cannot be empty.';
                }
                return null;
              },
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
            CheckboxListTile(
              value: _isUrgent,
              onChanged: (value) => setState(() => _isUrgent = value ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'Urgent request',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}

TimeOfDay? _parseTime(String? value) {
  if (value == null) return null;
  final parts = value.split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null || hour > 23 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

String _formatDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _formatTime(TimeOfDay value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
