import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/file_manager_models.dart';
import '../../data/file_manager_repository.dart';

enum _FileTab { myUnit, society }

class ResidentFileManagerPage extends StatefulWidget {
  const ResidentFileManagerPage({super.key});

  @override
  State<ResidentFileManagerPage> createState() =>
      _ResidentFileManagerPageState();
}

class _ResidentFileManagerPageState extends State<ResidentFileManagerPage> {
  final FileManagerRepository _repository = FileManagerRepository();
  final TextEditingController _searchController = TextEditingController();
  _FileTab _tab = _FileTab.myUnit;
  List<ResidentManagedFile> _myUnitFiles = const [];
  List<ResidentManagedFile> _societyFiles = const [];
  bool _myUnitLoaded = false;
  bool _societyLoaded = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  DateTime? _dateFrom;
  DateTime? _dateTo;
  final Set<String> _downloading = {};
  final Set<String> _viewing = {};

  List<ResidentManagedFile> get _currentFiles =>
      _tab == _FileTab.myUnit ? _myUnitFiles : _societyFiles;

  List<ResidentManagedFile> get _filteredFiles {
    final query = _searchController.text.trim().toLowerCase();
    return _currentFiles.where((file) {
      if (query.isNotEmpty &&
          !file.fileName.toLowerCase().contains(query) &&
          !(file.description ?? '').toLowerCase().contains(query) &&
          !file.uploadedByName.toLowerCase().contains(query) &&
          !(file.folderName ?? '').toLowerCase().contains(query)) {
        return false;
      }
      if (_dateFrom != null &&
          file.createdAt.isBefore(
            DateTime(_dateFrom!.year, _dateFrom!.month, _dateFrom!.day),
          )) {
        return false;
      }
      if (_dateTo != null &&
          file.createdAt.isAfter(
            DateTime(
              _dateTo!.year,
              _dateTo!.month,
              _dateTo!.day,
              23,
              59,
              59,
              999,
            ),
          )) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  void initState() {
    super.initState();
    _loadCurrentFiles();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentFiles({bool force = false}) async {
    if (!force &&
        ((_tab == _FileTab.myUnit && _myUnitLoaded) ||
            (_tab == _FileTab.society && _societyLoaded))) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_tab == _FileTab.myUnit) {
        final files = await _repository.loadMyUnitFiles();
        if (!mounted) return;
        setState(() {
          _myUnitFiles = files;
          _myUnitLoaded = true;
          _loading = false;
        });
      } else {
        final files = await _repository.loadSocietyFiles();
        if (!mounted) return;
        setState(() {
          _societyFiles = files;
          _societyLoaded = true;
          _loading = false;
        });
      }
    } on FileManagerException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  void _selectTab(_FileTab tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _error = null;
      _searchController.clear();
      _dateFrom = null;
      _dateTo = null;
    });
    _loadCurrentFiles();
  }

  Future<void> _chooseDate({required bool from}) async {
    final initial = from ? _dateFrom : _dateTo;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (from) {
        _dateFrom = selected;
      } else {
        _dateTo = selected;
      }
    });
  }

  Future<void> _openUpload() async {
    final result = await showDialog<_FileEditorResult>(
      context: context,
      builder: (context) => const _FileEditorDialog(),
    );
    if (result == null || !mounted) return;
    await _saveFile(result);
  }

  Future<void> _openEdit(ResidentManagedFile file) async {
    final result = await showDialog<_FileEditorResult>(
      context: context,
      builder: (context) => _FileEditorDialog(file: file),
    );
    if (result == null || !mounted) return;
    await _saveFile(result, file: file);
  }

  Future<void> _saveFile(
    _FileEditorResult result, {
    ResidentManagedFile? file,
  }) async {
    setState(() {
      _saving = true;
    });
    try {
      String? fileUrl;
      String? filePublicId;
      if (result.file != null) {
        final uploaded = await _repository.uploadFile(
          ResidentFileUpload.fromPlatformFile(result.file!),
        );
        fileUrl = uploaded.$1;
        filePublicId = uploaded.$2;
      }
      if (file == null) {
        if (fileUrl == null || filePublicId == null) {
          throw const FileManagerException('Choose a file to upload.');
        }
        await _repository.uploadUnitFile(
          fileName: result.fileName.trim(),
          fileUrl: fileUrl,
          filePublicId: filePublicId,
          description: result.description.trim().isEmpty
              ? null
              : result.description.trim(),
        );
      } else {
        await _repository.updateUnitFile(
          id: file.id,
          fileName: result.fileName.trim(),
          description: result.description.trim().isEmpty
              ? null
              : result.description.trim(),
          fileUrl: fileUrl,
          filePublicId: filePublicId,
        );
      }
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(file == null ? 'File uploaded.' : 'File updated.');
      await _loadCurrentFiles(force: true);
    } on FileManagerException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(error.message, isError: true);
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Could not upload the selected file: ${error.message}',
          isError: true);
    }
  }

  Future<void> _downloadFile(ResidentManagedFile file) async {
    if (!_downloading.add(file.id)) return;
    setState(() {});
    try {
      final download = await _repository.downloadFile(file: file);
      if (!mounted) return;
      final saved = await FilePicker.saveFile(
        fileName: download.fileName,
        bytes: download.bytes,
        mimeType: download.contentType,
      );
      if (mounted && saved != null) {
        _showMessage('${download.fileName} saved.');
      }
    } on FileManagerException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not save file: ${error.message}', isError: true);
      }
    } finally {
      if (mounted) setState(() => _downloading.remove(file.id));
    }
  }

  Future<void> _viewFile(ResidentManagedFile file) async {
    if (!_viewing.add(file.id)) return;
    setState(() {});
    try {
      final download = await _repository.downloadFile(file: file, inline: true);
      if (!mounted) return;
      if (file.isPdf || download.contentType.toLowerCase().contains('pdf')) {
        await showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            insetPadding: const EdgeInsets.all(16),
            child: SizedBox(
              width: 900,
              height: MediaQuery.sizeOf(context).height * 0.85,
              child: PdfPreview(
                build: (_) async => download.bytes,
                canChangeOrientation: false,
                canChangePageFormat: false,
                pdfFileName: download.fileName,
              ),
            ),
          ),
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            insetPadding: const EdgeInsets.all(18),
            child: InteractiveViewer(
              child: Image.memory(
                download.bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('This image could not be displayed.'),
                ),
              ),
            ),
          ),
        );
      }
    } on FileManagerException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _viewing.remove(file.id));
    }
  }

  Future<void> _showActivityLogs() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _ActivityLogsDialog(),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final files = _filteredFiles;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('File Manager'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : () => _loadCurrentFiles(force: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadCurrentFiles(force: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Text(
              _tab == _FileTab.myUnit
                  ? 'Documents for your unit and files you uploaded.'
                  : 'Society documents shared by your admin.',
              style: const TextStyle(color: AppColors.grey),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _TabButton(
                    label: 'My Unit',
                    selected: _tab == _FileTab.myUnit,
                    onTap: () => _selectTab(_FileTab.myUnit),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TabButton(
                    label: 'Society Documents',
                    selected: _tab == _FileTab.society,
                    onTap: () => _selectTab(_FileTab.society),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_tab == _FileTab.myUnit)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _loading || _saving ? null : _openUpload,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: Text(_saving ? 'Saving...' : 'Upload'),
                ),
              ),
            const SizedBox(height: 12),
            if (_saving) const LinearProgressIndicator(),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search files...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _chooseDate(from: true),
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(_dateLabel('From', _dateFrom)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _chooseDate(from: false),
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(_dateLabel('To', _dateTo)),
                  ),
                ),
                IconButton(
                  tooltip: 'Clear filters',
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _dateFrom = null;
                      _dateTo = null;
                    });
                  },
                  icon: const Icon(Icons.filter_alt_off_outlined),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _ErrorPanel(message: _error!, onRetry: _loadCurrentFiles)
            else if (files.isEmpty)
              _EmptyPanel(
                message: _searchController.text.isNotEmpty ||
                        _dateFrom != null ||
                        _dateTo != null
                    ? 'No files match your search.'
                    : _tab == _FileTab.myUnit
                        ? 'No documents for your unit yet. Use Upload to add one.'
                        : 'No society documents shared yet.',
              )
            else ...[
              for (final file in files)
                _FileCard(
                  file: file,
                  showFolder: _tab == _FileTab.society,
                  editable: _tab == _FileTab.myUnit,
                  downloading: _downloading.contains(file.id),
                  viewing: _viewing.contains(file.id),
                  onDownload: () => _downloadFile(file),
                  onView: () => _viewFile(file),
                  onEdit: () => _openEdit(file),
                ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _showActivityLogs,
                  icon: const Icon(Icons.history_rounded),
                  label: const Text('Show Logs'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _dateLabel(String label, DateTime? value) {
    if (value == null) return label;
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? AppColors.primaryTint : Colors.white,
        foregroundColor: selected ? AppColors.primary : AppColors.grey,
        side: BorderSide(
          color: selected ? AppColors.primary : Colors.black12,
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: selected ? FontWeight.w700 : null),
      ),
    );
  }
}

class _FileCard extends StatelessWidget {
  const _FileCard({
    required this.file,
    required this.showFolder,
    required this.editable,
    required this.downloading,
    required this.viewing,
    required this.onDownload,
    required this.onView,
    required this.onEdit,
  });

  final ResidentManagedFile file;
  final bool showFolder;
  final bool editable;
  final bool downloading;
  final bool viewing;
  final VoidCallback onDownload;
  final VoidCallback onView;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final canView = file.isImage || file.isPdf;
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE6E9ED)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  file.isImage
                      ? Icons.image_outlined
                      : Icons.description_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    file.fileName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                ),
                if (canView)
                  IconButton(
                    tooltip: 'View',
                    onPressed: viewing ? null : onView,
                    icon: viewing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.visibility_outlined),
                  ),
                IconButton(
                  tooltip: 'Download',
                  onPressed: downloading ? null : onDownload,
                  icon: downloading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined),
                ),
                if (editable)
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
            ),
            if (file.description?.isNotEmpty == true) ...[
              const SizedBox(height: 5),
              Text(file.description!,
                  style: const TextStyle(color: AppColors.grey)),
            ],
            if (showFolder && file.folderName != null) ...[
              const SizedBox(height: 5),
              _Metadata(label: 'Folder', value: file.folderName!),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                _Metadata(
                    label: 'Uploaded', value: _formatDate(file.createdAt)),
                _Metadata(label: 'By', value: file.uploadedByName),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label: $value',
      style: const TextStyle(fontSize: 12, color: AppColors.grey),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.folder_open_outlined,
                  size: 42, color: AppColors.grey),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.grey)),
            ],
          ),
        ),
      );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
        child: Column(
          children: [
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red.shade700)),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
}

class _FileEditorResult {
  const _FileEditorResult({
    required this.file,
    required this.fileName,
    required this.description,
  });

  final PlatformFile? file;
  final String fileName;
  final String description;
}

class _FileEditorDialog extends StatefulWidget {
  const _FileEditorDialog({this.file});

  final ResidentManagedFile? file;

  @override
  State<_FileEditorDialog> createState() => _FileEditorDialogState();
}

class _FileEditorDialogState extends State<_FileEditorDialog> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.file?.fileName ?? '');
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.file?.description ?? '');
  PlatformFile? _selectedFile;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty || !mounted) return;
      setState(() {
        _selectedFile = files.single;
        if (widget.file == null) _nameController.text = files.single.name;
        _error = null;
      });
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not select file: ${error.message}');
      }
    }
  }

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Enter a file name.');
      return;
    }
    if (widget.file == null && _selectedFile == null) {
      setState(() => _error = 'Choose a file to upload.');
      return;
    }
    Navigator.of(context).pop(
      _FileEditorResult(
        file: _selectedFile,
        fileName: _nameController.text,
        description: _descriptionController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.file != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit File' : 'Upload File'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isEditing || _selectedFile != null)
              OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(
                  _selectedFile?.name ??
                      (isEditing ? 'Replace File' : 'Choose File'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Replace File'),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'File Name *'),
              textCapitalization: TextCapitalization.sentences,
            ),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              textCapitalization: TextCapitalization.sentences,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child:
                    Text(_error!, style: TextStyle(color: Colors.red.shade700)),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(isEditing ? 'Save' : 'Upload'),
        ),
      ],
    );
  }
}

class _ActivityLogsDialog extends StatefulWidget {
  const _ActivityLogsDialog();

  @override
  State<_ActivityLogsDialog> createState() => _ActivityLogsDialogState();
}

class _ActivityLogsDialogState extends State<_ActivityLogsDialog> {
  final FileManagerRepository _repository = FileManagerRepository();
  bool _loading = true;
  String? _error;
  List<ResidentFileActivityLog> _logs = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final result = await _repository.loadActivityLogs();
      if (!mounted) return;
      setState(() {
        _logs = result.logs;
        _loading = false;
      });
    } on FileManagerException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('File Activity Logs'),
      content: SizedBox(
        width: 520,
        child: _loading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            : _error != null
                ? Text(_error!)
                : _logs.isEmpty
                    ? const Text('No activity logs found.')
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _logs.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final log = _logs[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(log.fileName ?? '—'),
                            subtitle: Text(
                              '${log.action} · ${log.actorName ?? '—'}\n'
                              '${_FileCard._formatDate(log.createdAt)}',
                            ),
                            isThreeLine: true,
                          );
                        },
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
}
