import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/widgets/in_app_file_preview.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_admin_files_repository.dart';

class SocietyAdminAdminFilesPage extends StatefulWidget {
  const SocietyAdminAdminFilesPage({
    super.key,
    this.repository,
  });

  final SocietyAdminAdminFilesRepository? repository;

  @override
  State<SocietyAdminAdminFilesPage> createState() =>
      _SocietyAdminAdminFilesPageState();
}

class _SocietyAdminAdminFilesPageState
    extends State<SocietyAdminAdminFilesPage> {
  late final SocietyAdminAdminFilesRepository _repository;
  late Future<_AdminFilesOverview> _overview;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminAdminFilesRepository();
    _overview = _loadOverview();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<_AdminFilesOverview> _loadOverview() async {
    late final List<SocietyAdminFileFolder> adminFolders;
    late final List<SocietyAdminFileFolder> residentFolders;
    late final List<SocietyAdminFileUnit> units;
    late final List<SocietyAdminFileFolder> projectFolders;

    await Future.wait<void>([
      _repository
          .loadFolders('ADMIN')
          .then<void>((value) => adminFolders = value),
      _repository
          .loadFolders('RESIDENT')
          .then<void>((value) => residentFolders = value),
      _repository.loadUnits().then<void>((value) => units = value),
      _repository
          .loadProjectFolders()
          .then<void>((value) => projectFolders = value),
    ]);

    return _AdminFilesOverview(
      adminFolders: adminFolders,
      residentFolders: residentFolders,
      units: units,
      projectFolders: projectFolders,
    );
  }

  Future<void> _refresh() async {
    final future = _loadOverview();
    setState(() => _overview = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _openFileList(
    String title,
    Future<List<SocietyAdminFileRecord>> Function() loadFiles, {
    bool projectFile = false,
  }) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _SocietyAdminFileListPage(
            title: title,
            loadFiles: loadFiles,
            repository: _repository,
            projectFile: projectFile,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Admin Files'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.accentLight,
              tabs: [
                Tab(text: 'Common Files'),
                Tab(text: 'Unit Specific Files'),
                Tab(text: 'Project Files'),
              ],
            ),
          ),
          body: FutureBuilder<_AdminFilesOverview>(
            future: _overview,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _AdminFilesError(
                  message: snapshot.error is SocietyAdminApiException
                      ? (snapshot.error! as SocietyAdminApiException).message
                      : 'Could not load admin files.',
                  onRetry: _refresh,
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }

              final overview = snapshot.data!;
              return TabBarView(
                children: [
                  _CommonFilesTab(
                    adminFolders: overview.adminFolders,
                    residentFolders: overview.residentFolders,
                    onRefresh: _refresh,
                    onOpenFolder: (folder) => _openFileList(
                      folder.name,
                      () => _repository.loadFolderFiles(folder.id),
                    ),
                  ),
                  _UnitFilesTab(
                    units: overview.units,
                    onRefresh: _refresh,
                    onOpenUnit: (unit) => _openFileList(
                      '${unit.blockName} · ${unit.number}',
                      () => _repository.loadUnitFiles(unit.id),
                    ),
                  ),
                  _ProjectFilesTab(
                    folders: overview.projectFolders,
                    onRefresh: _refresh,
                    onOpenFolder: (folder) => _openFileList(
                      folder.name,
                      () => _repository.loadProjectFolderFiles(folder.id),
                      projectFile: true,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
}

class _AdminFilesOverview {
  const _AdminFilesOverview({
    required this.adminFolders,
    required this.residentFolders,
    required this.units,
    required this.projectFolders,
  });

  final List<SocietyAdminFileFolder> adminFolders;
  final List<SocietyAdminFileFolder> residentFolders;
  final List<SocietyAdminFileUnit> units;
  final List<SocietyAdminFileFolder> projectFolders;
}

class _CommonFilesTab extends StatelessWidget {
  const _CommonFilesTab({
    required this.adminFolders,
    required this.residentFolders,
    required this.onRefresh,
    required this.onOpenFolder,
  });

  final List<SocietyAdminFileFolder> adminFolders;
  final List<SocietyAdminFileFolder> residentFolders;
  final Future<void> Function() onRefresh;
  final ValueChanged<SocietyAdminFileFolder> onOpenFolder;

  @override
  Widget build(BuildContext context) => _FilesList(
        onRefresh: onRefresh,
        children: [
          _FilesSection(
            title: 'Admin Documents',
            folders: adminFolders,
            onOpenFolder: onOpenFolder,
          ),
          const SizedBox(height: 16),
          _FilesSection(
            title: 'Resident Documents',
            folders: residentFolders,
            onOpenFolder: onOpenFolder,
          ),
        ],
      );
}

class _ProjectFilesTab extends StatelessWidget {
  const _ProjectFilesTab({
    required this.folders,
    required this.onRefresh,
    required this.onOpenFolder,
  });

  final List<SocietyAdminFileFolder> folders;
  final Future<void> Function() onRefresh;
  final ValueChanged<SocietyAdminFileFolder> onOpenFolder;

  @override
  Widget build(BuildContext context) => _FilesList(
        onRefresh: onRefresh,
        children: [
          _FilesSection(
            title: 'Project Files',
            folders: folders,
            onOpenFolder: onOpenFolder,
          ),
        ],
      );
}

class _FilesSection extends StatelessWidget {
  const _FilesSection({
    required this.title,
    required this.folders,
    required this.onOpenFolder,
  });

  final String title;
  final List<SocietyAdminFileFolder> folders;
  final ValueChanged<SocietyAdminFileFolder> onOpenFolder;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          if (folders.isEmpty)
            const _FilesEmpty(message: 'No folders are available.')
          else
            for (final folder in folders)
              Card(
                color: AppColors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.folder_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(folder.name),
                  subtitle: Text('${folder.fileCount} files'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => onOpenFolder(folder),
                ),
              ),
        ],
      );
}

class _UnitFilesTab extends StatelessWidget {
  const _UnitFilesTab({
    required this.units,
    required this.onRefresh,
    required this.onOpenUnit,
  });

  final List<SocietyAdminFileUnit> units;
  final Future<void> Function() onRefresh;
  final ValueChanged<SocietyAdminFileUnit> onOpenUnit;

  @override
  Widget build(BuildContext context) => _FilesList(
        onRefresh: onRefresh,
        children: [
          if (units.isEmpty)
            const _FilesEmpty(message: 'No units are available.')
          else
            for (final unit in units)
              Card(
                color: AppColors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.apartment_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text('${unit.blockName} · ${unit.number}'),
                  subtitle: Text(
                    'Owner: ${unit.ownerName} · ${unit.fileCount} files',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => onOpenUnit(unit),
                ),
              ),
        ],
      );
}

class _FilesList extends StatelessWidget {
  const _FilesList({
    required this.children,
    required this.onRefresh,
  });

  final List<Widget> children;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: children,
        ),
      );
}

class _SocietyAdminFileListPage extends StatefulWidget {
  const _SocietyAdminFileListPage({
    required this.title,
    required this.loadFiles,
    required this.repository,
    required this.projectFile,
  });

  final String title;
  final Future<List<SocietyAdminFileRecord>> Function() loadFiles;
  final SocietyAdminAdminFilesRepository repository;
  final bool projectFile;

  @override
  State<_SocietyAdminFileListPage> createState() =>
      _SocietyAdminFileListPageState();
}

class _SocietyAdminFileListPageState extends State<_SocietyAdminFileListPage> {
  late Future<List<SocietyAdminFileRecord>> _files;

  @override
  void initState() {
    super.initState();
    _files = widget.loadFiles();
  }

  Future<void> _refresh() async {
    final future = widget.loadFiles();
    setState(() => _files = future);
    await future;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: Text(widget.title),
        ),
        body: FutureBuilder<List<SocietyAdminFileRecord>>(
          future: _files,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _AdminFilesError(
                message: snapshot.error is SocietyAdminApiException
                    ? (snapshot.error! as SocietyAdminApiException).message
                    : 'Could not load files.',
                onRetry: _refresh,
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            final files = snapshot.data!;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (files.isEmpty)
                    const _FilesEmpty(message: 'No files are available.')
                  else
                    for (final file in files)
                      Card(
                        color: AppColors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(
                            Icons.insert_drive_file_outlined,
                            color: AppColors.primary,
                          ),
                          title: Text(file.fileName),
                          subtitle: Text(
                            [
                              if (file.description?.isNotEmpty == true)
                                file.description!,
                              if (file.uploadedByName.isNotEmpty)
                                'Uploaded by ${file.uploadedByName}',
                              _formatDate(file.createdAt),
                            ].join(' · '),
                          ),
                          trailing: const Icon(Icons.visibility_outlined),
                          onTap: () => _openFile(
                            context,
                            file,
                            widget.repository,
                            projectFile: widget.projectFile,
                          ),
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      );
}

class _FilesEmpty extends StatelessWidget {
  const _FilesEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
}

class _AdminFilesError extends StatelessWidget {
  const _AdminFilesError({required this.message, required this.onRetry});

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

Future<void> _openFile(
  BuildContext context,
  SocietyAdminFileRecord file,
  SocietyAdminAdminFilesRepository repository, {
  required bool projectFile,
}) =>
    showInAppFilePreview(
      context,
      file.fileUrl,
      title: file.fileName,
      fileName: file.fileName,
      loadFile: () async {
        final download = await repository.downloadFile(
          file.id,
          projectFile: projectFile,
        );
        return InAppFilePreviewData(
          bytes: download.bytes,
          fileName: file.fileName,
          contentType: download.contentType,
        );
      },
    );

String _formatDate(DateTime value) => '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/${value.year}';
