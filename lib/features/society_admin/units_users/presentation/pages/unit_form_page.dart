import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/units_users_models.dart';
import '../../data/units_users_repository.dart';

class UnitFormPage extends StatefulWidget {
  const UnitFormPage({
    super.key,
    required this.repository,
    required this.blocks,
    this.unit,
  });

  final SocietyAdminUnitsUsersRepository repository;
  final List<SocietyAdminBlock> blocks;
  final SocietyAdminUnit? unit;

  @override
  State<UnitFormPage> createState() => _UnitFormPageState();
}

class _UnitFormPageState extends State<UnitFormPage> {
  static const _categories = ['FLAT', 'SHOP', 'OFFICE'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _numberController;
  late final TextEditingController _floorController;
  late final TextEditingController _areaController;
  late final TextEditingController _typeController;
  late List<SocietyAdminBlock> _blocks;
  String? _blockId;
  late String _category;
  bool _saving = false;

  bool get _isEditing => widget.unit != null;

  @override
  void initState() {
    super.initState();
    final unit = widget.unit;
    _blocks = widget.blocks;
    _blockId = unit?.blockId ?? (_blocks.isEmpty ? null : _blocks.first.id);
    _category = unit?.unitCategory ?? 'FLAT';
    _numberController = TextEditingController(text: unit?.number ?? '');
    _floorController = TextEditingController(
      text: unit?.floor?.toString() ?? '',
    );
    _areaController = TextEditingController(
      text: unit?.areaSqft?.toString() ?? '',
    );
    _typeController = TextEditingController(text: unit?.unitType ?? '');
  }

  @override
  void dispose() {
    _numberController.dispose();
    _floorController.dispose();
    _areaController.dispose();
    _typeController.dispose();
    super.dispose();
  }

  Future<void> _createBlock() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddBlockDialog(),
    );
    if (name == null || name.isEmpty) return;

    try {
      await widget.repository.createBlock(name);
      final refreshedBlocks = await widget.repository.loadBlocks();
      if (!mounted) return;
      final createdBlocks =
          refreshedBlocks.where((block) => block.name == name);
      setState(() {
        _blocks = refreshedBlocks;
        if (createdBlocks.isNotEmpty) {
          _blockId = createdBlocks.last.id;
        }
      });
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final floor = _parseOptionalInt(_floorController.text);
    final area = _parseOptionalInt(_areaController.text);
    final unitType = _typeController.text.trim();

    setState(() => _saving = true);
    try {
      final unit = widget.unit;
      if (unit == null) {
        final blockId = _blockId;
        if (blockId == null) return;
        await widget.repository.createUnit(
          blockId: blockId,
          number: _numberController.text.trim(),
          unitCategory: _category,
          floor: floor,
          areaSqft: area,
          unitType: unitType,
        );
      } else {
        await widget.repository.updateUnit(
          id: unit.id,
          number: _numberController.text.trim(),
          unitCategory: _category == unit.unitCategory ? null : _category,
          floor: floor,
          areaSqft: area,
          unitType: unitType,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on SocietyAdminApiException catch (error) {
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
    final categoryOptions = [..._categories];
    if (!categoryOptions.contains(_category)) categoryOptions.add(_category);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          _isEditing ? 'Edit unit' : 'Add unit',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (_isEditing)
              _ReadOnlyField(label: 'Block', value: widget.unit!.blockName)
            else ...[
              DropdownButtonFormField<String>(
                key: ValueKey(_blockId),
                initialValue: _blockId,
                decoration: const InputDecoration(labelText: 'Block'),
                items: _blocks
                    .map(
                      (block) => DropdownMenuItem(
                        value: block.id,
                        child: Text(block.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _blockId = value),
                validator: (value) => value == null ? 'Select a block.' : null,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _createBlock,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create a block'),
                ),
              ),
            ],
            TextFormField(
              controller: _numberController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Unit number'),
              validator: (value) {
                final number = value?.trim() ?? '';
                if (number.isEmpty) return 'Enter a unit number.';
                if (number.length > 50) return 'Use 50 characters or fewer.';
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue:
                  categoryOptions.contains(_category) ? _category : null,
              decoration: const InputDecoration(labelText: 'Unit category'),
              items: categoryOptions
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(_categoryLabel(category)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _floorController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Floor',
                hintText: 'Optional',
              ),
              validator: (value) => _validateOptionalInt(value, 'Floor'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _areaController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Area (sq ft)',
                hintText: 'Optional',
              ),
              validator: (value) => _validateOptionalInt(value, 'Area'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _typeController,
              decoration: const InputDecoration(
                labelText: 'Unit type',
                hintText: 'Optional, e.g. 2 BHK',
              ),
              maxLength: 50,
            ),
            const SizedBox(height: 22),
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
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isEditing ? 'Save changes' : 'Add unit'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddBlockDialog extends StatefulWidget {
  const _AddBlockDialog();

  @override
  State<_AddBlockDialog> createState() => _AddBlockDialogState();
}

class _AddBlockDialogState extends State<_AddBlockDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add block'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Block name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Add block'),
        ),
      ],
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: Text(value, style: const TextStyle(color: AppColors.grey)),
    );
  }
}

String? _validateOptionalInt(String? value, String label) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final number = int.tryParse(text);
  if (number == null || number < 0) {
    return '$label must be a whole number greater than or equal to zero.';
  }
  return null;
}

int? _parseOptionalInt(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : int.parse(trimmed);
}

String _categoryLabel(String category) => switch (category) {
      'FLAT' => 'Flat',
      'SHOP' => 'Shop',
      'OFFICE' => 'Office',
      _ => category.replaceAll('_', ' ').toLowerCase(),
    };
