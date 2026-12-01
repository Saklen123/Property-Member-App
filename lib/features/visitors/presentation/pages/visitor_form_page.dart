import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/visitors_models.dart';
import '../../data/visitors_repository.dart';

const _visitorTypes = [
  'Guest',
  'Delivery',
  'Cab',
  'Home Service',
  'Food',
  'Food Delivery',
  'Parcel',
  'Service',
  'Other',
];

class VisitorFormPage extends StatefulWidget {
  const VisitorFormPage({
    required this.repository,
    this.visitor,
    super.key,
  });

  final VisitorsRepository repository;
  final ResidentExpectedVisitor? visitor;

  @override
  State<VisitorFormPage> createState() => _VisitorFormPageState();
}

class _VisitorFormPageState extends State<VisitorFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _guestCountController;
  late final TextEditingController _vehicleController;
  late final TextEditingController _idProofController;
  late final TextEditingController _notesController;
  late DateTime _expectedDate;
  late TimeOfDay? _expectedTime;
  late String _visitorType;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.visitor != null;

  @override
  void initState() {
    super.initState();
    final visitor = widget.visitor;
    _codeController = TextEditingController(text: visitor?.visitorCode ?? '');
    _nameController = TextEditingController(text: visitor?.expectedName ?? '');
    _phoneController = TextEditingController(text: visitor?.phone ?? '');
    _guestCountController = TextEditingController(
      text: visitor?.guestCount?.toString() ?? '1',
    );
    _vehicleController =
        TextEditingController(text: visitor?.vehicleNumber ?? '');
    _idProofController = TextEditingController(text: visitor?.idProof ?? '');
    _notesController = TextEditingController(text: visitor?.notes ?? '');
    _expectedDate = visitor?.expectedDate ?? DateTime.now();
    _expectedTime = _parseTime(visitor?.expectedTime);
    _visitorType = visitor?.visitorType ?? _visitorTypes.first;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _guestCountController.dispose();
    _vehicleController.dispose();
    _idProofController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final initialDate = _expectedDate;
    final firstDate = initialDate.isBefore(today)
        ? DateTime(initialDate.year, initialDate.month, initialDate.day)
        : DateTime(today.year, today.month, today.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _expectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _expectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() => _expectedTime = picked);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final guestCount = int.tryParse(_guestCountController.text.trim());
    if (guestCount == null || guestCount < 1) {
      setState(() => _error = 'Number of guests must be at least 1.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final expectedDate = '${_expectedDate.year.toString().padLeft(4, '0')}-'
        '${_expectedDate.month.toString().padLeft(2, '0')}-'
        '${_expectedDate.day.toString().padLeft(2, '0')}';
    final expectedTime = _expectedTime == null
        ? null
        : '${_expectedTime!.hour.toString().padLeft(2, '0')}:'
            '${_expectedTime!.minute.toString().padLeft(2, '0')}';
    final notes = _notesController.text.trim();
    final expectedName = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final vehicleNumber = _vehicleController.text.trim();
    final visitorCode = _codeController.text.trim();
    final idProof = _idProofController.text.trim();

    try {
      final visitor = widget.visitor;
      if (visitor == null) {
        await widget.repository.createPreVisitor(
          expectedName: expectedName,
          phone: phone,
          visitorType: _visitorType,
          expectedDate: expectedDate,
          expectedTime: expectedTime,
          vehicleNumber: vehicleNumber,
          notes: notes.isEmpty ? null : notes,
          visitorCode: visitorCode,
          guestCount: guestCount,
          idProof: idProof,
        );
      } else {
        await widget.repository.updatePreVisitor(
          id: visitor.id,
          expectedName: expectedName,
          phone: phone,
          visitorType: _visitorType,
          expectedDate: expectedDate,
          expectedTime: expectedTime,
          vehicleNumber: vehicleNumber,
          notes: notes.isEmpty ? null : notes,
          visitorCode: visitorCode,
          guestCount: guestCount,
          idProof: idProof,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on VisitorsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not save visitor: ${error.message}';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = '${_expectedDate.day.toString().padLeft(2, '0')}/'
        '${_expectedDate.month.toString().padLeft(2, '0')}/'
        '${_expectedDate.year}';
    final timeText =
        _expectedTime?.format(context) ?? 'Optional - select a time';
    final typeOptions = {
      ..._visitorTypes,
      if (!_visitorTypes.contains(_visitorType)) _visitorType,
    }.toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(_isEditing ? 'Edit Visitor' : 'Add Visitor'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          children: [
            Text(
              _isEditing ? 'Update visitor details' : 'Add a visitor',
              style: const TextStyle(
                color: AppColors.black,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _isEditing
                  ? 'Update the details for this expected visitor.'
                  : 'Enter details for the visitor expected at your unit.',
              style: const TextStyle(color: AppColors.grey, fontSize: 13),
            ),
            const SizedBox(height: 20),
            _VisitorFormCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _textField(
                    controller: _codeController,
                    label: 'Visitor Code',
                    hint: 'Enter visitor or gate pass code',
                    maxLength: 40,
                  ),
                  _textField(
                    controller: _nameController,
                    label: 'Visitor Name',
                    hint: 'Enter full name',
                    maxLength: 160,
                  ),
                  _textField(
                    controller: _phoneController,
                    label: 'Mobile Number',
                    hint: 'Include country code if needed',
                    keyboardType: TextInputType.phone,
                    maxLength: 32,
                    validator: _validatePhone,
                  ),
                  _textField(
                    controller: _guestCountController,
                    label: 'Number of Guests',
                    hint: '1',
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    validator: (value) {
                      final count = int.tryParse(value?.trim() ?? '');
                      return count == null || count < 1
                          ? 'Enter a whole number of at least 1.'
                          : null;
                    },
                  ),
                  _textField(
                    controller: _vehicleController,
                    label: 'Vehicle Number',
                    hint: 'e.g. MH 12 AB 1234',
                    maxLength: 32,
                  ),
                  const _VisitorFieldLabel('Purpose'),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    initialValue: _visitorType,
                    decoration: _inputDecoration('Select purpose'),
                    items: typeOptions
                        .map((type) =>
                            DropdownMenuItem(value: type, child: Text(type)))
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _visitorType = value);
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  _textField(
                    controller: _idProofController,
                    label: 'ID Proof',
                    hint: 'Type or number of ID proof',
                    maxLength: 60,
                  ),
                  _datePickerTile(
                    label: 'Expected Date',
                    value: dateText,
                    icon: Icons.calendar_today_outlined,
                    onTap: _saving ? null : _pickDate,
                  ),
                  _datePickerTile(
                    label: 'Expected Time',
                    value: timeText,
                    icon: Icons.access_time_rounded,
                    onTap: _saving ? null : _pickTime,
                    trailing: _expectedTime == null
                        ? null
                        : IconButton(
                            tooltip: 'Clear time',
                            onPressed: _saving
                                ? null
                                : () => setState(() => _expectedTime = null),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                  const _VisitorFieldLabel('Notes (Optional)'),
                  const SizedBox(height: 7),
                  TextFormField(
                    controller: _notesController,
                    enabled: !_saving,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: _inputDecoration(
                      'Instructions for the gatekeeper',
                    ).copyWith(counterText: ''),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(
                        _saving
                            ? 'Saving...'
                            : _isEditing
                                ? 'Save Changes'
                                : 'Add Visitor',
                      ),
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
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _VisitorFieldLabel(label),
          const SizedBox(height: 7),
          TextFormField(
            controller: controller,
            enabled: !_saving,
            keyboardType: keyboardType,
            maxLength: maxLength,
            validator: validator ??
                (value) => value == null || value.trim().isEmpty
                    ? '$label is required.'
                    : null,
            decoration: _inputDecoration(hint).copyWith(counterText: ''),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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

  Widget _datePickerTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _VisitorFieldLabel(label),
          const SizedBox(height: 7),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: _inputDecoration('').copyWith(
                prefixIcon: Icon(icon),
                suffixIcon:
                    trailing ?? const Icon(Icons.arrow_drop_down_rounded),
              ),
              child: Text(value),
            ),
          ),
        ],
      ),
    );
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Mobile number is required.';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) {
      return 'Enter a valid phone number.';
    }
    return null;
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }
}

class _VisitorFormCard extends StatelessWidget {
  const _VisitorFormCard({required this.child});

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

class _VisitorFieldLabel extends StatelessWidget {
  const _VisitorFieldLabel(this.text);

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
