import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../../core/constants/app_colors.dart';
import '../../data/construction_repository.dart';

class ConstructionUpdatesPage extends StatefulWidget {
  const ConstructionUpdatesPage({
    super.key,
    this.societyAdminMode = false,
  });

  final bool societyAdminMode;

  @override
  State<ConstructionUpdatesPage> createState() =>
      _ConstructionUpdatesPageState();
}

class _ConstructionUpdatesPageState extends State<ConstructionUpdatesPage> {
  static const _filters = [
    'All',
    'Completed',
    'Under construction',
    'Pending',
    'Refuge',
  ];

  final _repository = ConstructionRepository();
  final _searchController = TextEditingController();
  late Future<ConstructionOverview> _overviewFuture;
  late Future<List<ConstructionDocument>> _documentsFuture;
  final Set<String> _downloadingDocuments = {};
  final Set<String> _downloadingUpdateDocuments = {};
  final Set<String> _viewingDocuments = {};
  final Set<String> _downloadingZipArchives = {};
  String? _selectedBlockId;
  String _selectedFilter = 'All';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _overviewFuture = _loadOverview();
    _documentsFuture = _loadDocuments();
  }

  @override
  void dispose() {
    _repository.close();
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _overviewFuture = _loadOverview();
      _documentsFuture = _loadDocuments();
    });
  }

  Future<ConstructionOverview> _loadOverview() => widget.societyAdminMode
      ? _repository.loadForSocietyAdmin()
      : _repository.load();

  Future<List<ConstructionDocument>> _loadDocuments() =>
      _repository.loadDocuments(societyAdmin: widget.societyAdminMode);

  Future<void> _downloadDocument(ConstructionDocument document) async {
    if (!_downloadingDocuments.add(document.id)) return;
    setState(() {});
    try {
      final download = await _repository.downloadDocument(
        document: document,
        societyAdmin: widget.societyAdminMode,
      );
      if (!mounted) return;
      final saved = await FilePicker.saveFile(
        fileName: download.fileName,
        bytes: download.bytes,
        mimeType: download.contentType,
      );
      if (mounted && saved != null) {
        _showMessage('${download.fileName} saved.');
      }
    } on ConstructionException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not save document: ${error.message}',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _downloadingDocuments.remove(document.id));
    }
  }

  Future<void> _viewDocument(ConstructionDocument document) async {
    if (!_viewingDocuments.add(document.id)) return;
    setState(() {});
    try {
      final download = await _repository.downloadDocument(
        document: document,
        societyAdmin: widget.societyAdminMode,
        inline: true,
      );
      if (!mounted) return;
      final contentType = download.contentType.toLowerCase();
      final fileName = download.fileName.toLowerCase();
      if (contentType.contains('pdf') || fileName.endsWith('.pdf')) {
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
      } else if (contentType.startsWith('image/') &&
          !contentType.contains('svg')) {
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
      } else {
        _showMessage(
          'Preview is available for PDF and image files. Download this document to open it.',
        );
      }
    } on ConstructionException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _viewingDocuments.remove(document.id));
    }
  }

  Future<void> _viewDocuments(ConstructionLog log) async {
    final documents = log.documents;
    if (documents.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog.fullscreen(
        child: _ConstructionAttachmentsViewer(
          documents: documents,
          loadDocument: (document) => _repository.downloadUpdateDocument(
            updateId: log.id,
            document: document,
            societyAdmin: widget.societyAdminMode,
            inline: true,
          ),
          onDownloadZip: () => _downloadUpdateZip(log),
        ),
      ),
    );
  }

  Future<void> _downloadUpdateZip(ConstructionLog log) async {
    final key = log.id;
    if (!_downloadingZipArchives.add(key)) return;
    setState(() {});
    try {
      final download = await _repository.downloadUpdateDocumentsZip(
        updateId: log.id,
        societyAdmin: widget.societyAdminMode,
      );
      if (!mounted) return;
      final saved = await FilePicker.saveFile(
        fileName: download.fileName,
        bytes: download.bytes,
        mimeType: download.contentType,
      );
      if (mounted && saved != null) {
        _showMessage('${download.fileName} saved.');
      }
    } on ConstructionException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not save ZIP file: ${error.message}',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _downloadingZipArchives.remove(key));
    }
  }

  Future<void> _downloadUpdateDocument(
    ConstructionLog log,
    ConstructionDocument document,
  ) async {
    final key = '${log.id}:${document.id}';
    if (!_downloadingUpdateDocuments.add(key)) return;
    setState(() {});
    try {
      final download = await _repository.downloadUpdateDocument(
        updateId: log.id,
        document: document,
        societyAdmin: widget.societyAdminMode,
      );
      if (!mounted) return;
      final saved = await FilePicker.saveFile(
        fileName: download.fileName,
        bytes: download.bytes,
        mimeType: download.contentType,
      );
      if (mounted && saved != null) {
        _showMessage('${download.fileName} saved.');
      }
    } on ConstructionException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not save document: ${error.message}',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _downloadingUpdateDocuments.remove(key));
    }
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        title: const Text(
          'Construction Updates',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh updates',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<ConstructionOverview>(
        future: _overviewFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _LoadError(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final overview = snapshot.data;
          if (overview == null) {
            return _LoadError(
              message: 'No construction data was returned.',
              onRetry: _reload,
            );
          }
          return _buildContent(overview);
        },
      ),
    );
  }

  Widget _buildContent(ConstructionOverview overview) {
    final myUnit = _myUnit(overview);
    final activeBlockId = _selectedBlockId ?? myUnit?.blockId;
    final visibleLogs = _visibleLogs(overview, myUnit, activeBlockId);
    final completionFloors = _completionFloors(overview, myUnit);
    final completionPercentage =
        _completionPercentage(overview, myUnit, completionFloors);
    final completionCountLabel = _completionCountLabel(overview, myUnit);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _ConstructionCompletionCard(
          percentage: completionPercentage,
          scopeLabel: _completionScopeLabel(overview, myUnit),
          countLabel: completionCountLabel,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WingSelector(
                blocks: overview.blocks,
                selectedBlockId: _selectedBlockId,
                defaultLabel: widget.societyAdminMode ? 'All wings' : 'My flat',
                onSelected: (blockId) {
                  setState(() => _selectedBlockId = blockId);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _FilterButton(
                    value: _selectedFilter,
                    onSelected: (value) {
                      setState(() => _selectedFilter = value);
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value.trim()),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search construction info',
                        hintStyle: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.primaryLight,
                        ),
                        suffixIcon: _searchQuery.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 13),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: AppColors.primaryTintStrong,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                _selectedBlockId == null
                    ? widget.societyAdminMode
                        ? 'All construction updates'
                        : 'My flat updates'
                    : '${_selectedBlockName(overview)} updates',
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _TimelineCard(
                logs: visibleLogs,
                downloadingZipArchives: _downloadingZipArchives,
                downloadingDocuments: _downloadingUpdateDocuments,
                onViewDocuments: _viewDocuments,
                onDownloadZip: _downloadUpdateZip,
                onDownloadDocument: _downloadUpdateDocument,
                emptyMessage: !widget.societyAdminMode &&
                        _selectedBlockId == null &&
                        myUnit == null
                    ? 'No flat is linked to this profile yet.'
                    : 'No construction updates match this selection.',
              ),
              const SizedBox(height: 24),
              _ConstructionDocumentsSection(
                future: _documentsFuture,
                downloading: _downloadingDocuments,
                viewing: _viewingDocuments,
                onRetry: () {
                  setState(() => _documentsFuture = _loadDocuments());
                },
                onView: _viewDocument,
                onDownload: _downloadDocument,
              ),
            ],
          ),
        ),
      ],
    );
  }

  ConstructionUnit? _myUnit(ConstructionOverview overview) {
    final unitId = overview.myUnitId;
    if (unitId == null) return null;
    for (final unit in overview.units) {
      if (unit.id == unitId && !unit.isDeleted) return unit;
    }
    return null;
  }

  List<ConstructionFloor> _completionFloors(
    ConstructionOverview overview,
    ConstructionUnit? myUnit,
  ) {
    if (!widget.societyAdminMode &&
        _selectedBlockId == null &&
        myUnit == null) {
      return const [];
    }

    final blockId = _selectedBlockId ?? myUnit?.blockId;
    return overview.floors
        .where((floor) => blockId == null || floor.blockId == blockId)
        .toList(growable: false);
  }

  double? _completionPercentage(
    ConstructionOverview overview,
    ConstructionUnit? myUnit,
    List<ConstructionFloor> floors,
  ) {
    final blockId = _selectedBlockId ?? myUnit?.blockId;
    if (widget.societyAdminMode) {
      if (blockId == null && overview.completionPercentage != null) {
        return overview.completionPercentage!.clamp(0, 100).toDouble();
      }
      if (blockId != null) {
        for (final block in overview.blocks) {
          if (block.id == blockId && block.completionPercentage != null) {
            return block.completionPercentage!.clamp(0, 100).toDouble();
          }
        }
      }
    } else {
      final progress = _residentProgress(overview);
      if (_selectedBlockId == null && myUnit != null) {
        final flatProgress = progress?.myFlat;
        if (flatProgress?.unitId == myUnit.id &&
            flatProgress?.completionPercentage != null) {
          return flatProgress!.completionPercentage!.clamp(0, 100).toDouble();
        }
      } else if (blockId != null) {
        for (final wing
            in progress?.wings ?? const <ConstructionProgressWing>[]) {
          if (wing.blockId == blockId) {
            return wing.completionPercentage.clamp(0, 100).toDouble();
          }
        }
      }
    }

    if (floors.isEmpty) return null;

    final totalUnits =
        floors.fold<int>(0, (total, floor) => total + floor.unitCount);
    if (totalUnits > 0) {
      final completedUnits = floors.fold<int>(
        0,
        (total, floor) => total + floor.percentage * floor.unitCount,
      );
      return (completedUnits / totalUnits).clamp(0, 100).toDouble();
    }

    final totalPercentage =
        floors.fold<int>(0, (total, floor) => total + floor.percentage);
    return (totalPercentage / floors.length).clamp(0, 100).toDouble();
  }

  ConstructionProgress? _residentProgress(ConstructionOverview overview) {
    for (final progress in overview.progress) {
      if (overview.societyId != null &&
          progress.societyId == overview.societyId) {
        return progress;
      }
      if (overview.myUnitId != null &&
          progress.myFlat?.unitId == overview.myUnitId) {
        return progress;
      }
    }
    return overview.progress.isEmpty ? null : overview.progress.first;
  }

  String? _completionCountLabel(
    ConstructionOverview overview,
    ConstructionUnit? myUnit,
  ) {
    if (!widget.societyAdminMode && _selectedBlockId == null) return null;
    final blockId = _selectedBlockId ?? myUnit?.blockId;
    if (blockId == null) return null;

    if (widget.societyAdminMode) {
      for (final block in overview.blocks) {
        if (block.id == blockId &&
            block.completedCount != null &&
            block.totalCount != null) {
          return '${block.completedCount} of ${block.totalCount} units completed';
        }
      }
      return null;
    }

    for (final wing in _residentProgress(overview)?.wings ??
        const <ConstructionProgressWing>[]) {
      if (wing.blockId == blockId) {
        return '${wing.completedCount} of ${wing.totalCount} units completed';
      }
    }
    return null;
  }

  String _completionScopeLabel(
    ConstructionOverview overview,
    ConstructionUnit? myUnit,
  ) {
    if (!widget.societyAdminMode && _selectedBlockId == null) {
      return 'My flat';
    }
    final blockId = _selectedBlockId ?? myUnit?.blockId;
    if (blockId == null) {
      return widget.societyAdminMode ? 'All wings' : 'My flat';
    }
    for (final block in overview.blocks) {
      if (block.id == blockId) return block.displayName;
    }
    return 'Selected wing';
  }

  String _selectedBlockName(ConstructionOverview overview) {
    for (final block in overview.blocks) {
      if (block.id == _selectedBlockId) return block.displayName;
    }
    return 'Wing';
  }

  List<ConstructionLog> _visibleLogs(
    ConstructionOverview overview,
    ConstructionUnit? myUnit,
    String? blockId,
  ) {
    final unitIds = <String>{};
    final floorIds = <String>{};
    final showAllSocietyUpdates =
        widget.societyAdminMode && _selectedBlockId == null;

    if (_selectedBlockId == null) {
      if (!widget.societyAdminMode && myUnit != null) {
        unitIds.add(myUnit.id);
        if (myUnit.floorId != null) floorIds.add(myUnit.floorId!);
      }
    } else {
      unitIds.addAll(
        overview.units
            .where((unit) => unit.blockId == blockId && !unit.isDeleted)
            .map((unit) => unit.id),
      );
      floorIds.addAll(
        overview.floors
            .where((floor) => floor.blockId == blockId)
            .map((floor) => floor.id),
      );
    }

    return overview.logs.where((log) {
      if (showAllSocietyUpdates) {
        return _matchesFilter(log) && _matchesSearch(log);
      }
      final matchesSelection = switch (log.entityType) {
        'BLOCK' => blockId != null && log.entityId == blockId,
        'UNIT' => unitIds.contains(log.entityId),
        'FLOOR' => floorIds.contains(log.entityId),
        _ => false,
      };
      return matchesSelection && _matchesFilter(log) && _matchesSearch(log);
    }).toList(growable: false);
  }

  bool _matchesFilter(ConstructionLog log) {
    if (_selectedFilter == 'All') return true;
    return _logStatus(log) == _selectedFilter;
  }

  bool _matchesSearch(ConstructionLog log) {
    if (_searchQuery.isEmpty) return true;
    final query = _searchQuery.toLowerCase();
    return [
      log.title,
      log.details,
      log.field,
      log.before ?? '',
      log.after ?? '',
      log.actor ?? '',
    ].any((value) => value.toLowerCase().contains(query));
  }

  String _logStatus(ConstructionLog log) {
    if ('${log.field} ${log.note}'.toLowerCase().contains('refuge')) {
      return 'Refuge';
    }
    final value = log.after;
    if (value == null) return 'Update';
    try {
      return ConstructionStatus.parse(value).label;
    } on FormatException {
      return 'Update';
    }
  }
}

class _ConstructionCompletionCard extends StatelessWidget {
  const _ConstructionCompletionCard({
    required this.percentage,
    required this.scopeLabel,
    required this.countLabel,
  });

  final double? percentage;
  final String scopeLabel;
  final String? countLabel;

  @override
  Widget build(BuildContext context) {
    final progress = percentage;
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryTintStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Construction completion',
                      style: TextStyle(
                        color: AppColors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Live progress · $scopeLabel',
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                progress == null ? '0%' : '${progress.round()}%',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (progress != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (progress / 100).clamp(0.0, 1.0),
                minHeight: 9,
                backgroundColor: AppColors.primaryTintStrong,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          else
            const Text(
              'Completion percentage is not available yet.',
              style: TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          if (countLabel != null) ...[
            const SizedBox(height: 10),
            Text(
              countLabel!,
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.grey,
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, height: 1.4),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WingSelector extends StatelessWidget {
  const _WingSelector({
    required this.blocks,
    required this.selectedBlockId,
    required this.defaultLabel,
    required this.onSelected,
  });

  final List<ConstructionBlock> blocks;
  final String? selectedBlockId;
  final String defaultLabel;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: const Color(0xFFD5D5D5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _WingChip(
              label: defaultLabel,
              selected: selectedBlockId == null,
              onTap: () => onSelected(null),
            ),
            for (final block in blocks)
              _WingChip(
                label: block.displayName,
                selected: selectedBlockId == block.id,
                onTap: () => onSelected(block.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _WingChip extends StatelessWidget {
  const _WingChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.primaryLight,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.value, required this.onSelected});

  final String value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (context) => _ConstructionUpdatesPageState._filters
          .map(
            (filter) => PopupMenuItem(
              value: filter,
              child: Text(filter),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.primaryTintStrong),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value == 'All' ? 'Filters' : value,
              style: const TextStyle(
                color: AppColors.primaryLight,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 5),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.primaryLight,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.logs,
    required this.downloadingZipArchives,
    required this.downloadingDocuments,
    required this.onViewDocuments,
    required this.onDownloadZip,
    required this.onDownloadDocument,
    required this.emptyMessage,
  });

  final List<ConstructionLog> logs;
  final Set<String> downloadingZipArchives;
  final Set<String> downloadingDocuments;
  final ValueChanged<ConstructionLog> onViewDocuments;
  final ValueChanged<ConstructionLog> onDownloadZip;
  final void Function(ConstructionLog, ConstructionDocument) onDownloadDocument;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD2D2D2)),
      ),
      child: logs.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            )
          : Column(
              children: [
                for (var index = 0; index < logs.length; index++) ...[
                  _TimelineRow(
                    log: logs[index],
                    documents: logs[index].documents,
                    downloadingZip:
                        downloadingZipArchives.contains(logs[index].id),
                    downloadingDocuments: downloadingDocuments,
                    onViewDocuments: onViewDocuments,
                    onDownloadZip: onDownloadZip,
                    onDownloadDocument: onDownloadDocument,
                  ),
                  if (index < logs.length - 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Divider(height: 1, color: Color(0xFFD8D8D8)),
                    ),
                ],
              ],
            ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.log,
    required this.documents,
    required this.downloadingZip,
    required this.downloadingDocuments,
    required this.onViewDocuments,
    required this.onDownloadZip,
    required this.onDownloadDocument,
  });

  final ConstructionLog log;
  final List<ConstructionDocument> documents;
  final bool downloadingZip;
  final Set<String> downloadingDocuments;
  final ValueChanged<ConstructionLog> onViewDocuments;
  final ValueChanged<ConstructionLog> onDownloadZip;
  final void Function(ConstructionLog, ConstructionDocument) onDownloadDocument;

  @override
  Widget build(BuildContext context) {
    final status = _statusFor(log);
    final color = _statusColor(status);
    final actor = log.actor;
    final details = [
      log.details,
      if (actor != null && actor.isNotEmpty) 'By $actor',
    ].where((value) => value.isNotEmpty).join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(
              _formatDateTime(log.createdAt),
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
          Container(
            width: 1,
            height: 65,
            margin: const EdgeInsets.only(right: 12),
            color: const Color(0xFFD8D8D8),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  details,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color.withValues(alpha: 0.82),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                if (documents.isNotEmpty)
                  Wrap(
                    spacing: 2,
                    children: [
                      if (documents.length == 1) ...[
                        TextButton.icon(
                          onPressed: () => onViewDocuments(log),
                          icon: const Icon(Icons.visibility_outlined, size: 15),
                          label: const Text('View'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.primary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: downloadingDocuments
                                  .contains('${log.id}:${documents.single.id}')
                              ? null
                              : () => onDownloadDocument(
                                    log,
                                    documents.single,
                                  ),
                          icon: downloadingDocuments
                                  .contains('${log.id}:${documents.single.id}')
                              ? const SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.download_outlined, size: 15),
                          label: const Text('Download'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.primary,
                          ),
                        ),
                      ] else ...[
                        TextButton.icon(
                          onPressed: () => onViewDocuments(log),
                          icon: const Icon(Icons.visibility_outlined, size: 15),
                          label: Text('View files (${documents.length})'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.primary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed:
                              downloadingZip ? null : () => onDownloadZip(log),
                          icon: downloadingZip
                              ? const SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.folder_zip_outlined, size: 15),
                          label: const Text('Download ZIP'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDateTime(DateTime value) {
    const months = [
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
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final meridiem = local.hour < 12 ? 'AM' : 'PM';
    return '${local.day.toString().padLeft(2, '0')}-${months[local.month - 1]}-${local.year},\n$hour:$minute $meridiem';
  }

  static String _statusFor(ConstructionLog log) {
    if ('${log.field} ${log.note}'.toLowerCase().contains('refuge')) {
      return 'Refuge';
    }
    try {
      return ConstructionStatus.parse(log.after ?? '').label;
    } on FormatException {
      return 'Under construction';
    }
  }

  static Color _statusColor(String status) => switch (status) {
        'Completed' => const Color(0xFF159447),
        'Pending' => const Color(0xFFE50046),
        'Refuge' => const Color(0xFF929292),
        _ => const Color(0xFFEF7900),
      };
}

class _ConstructionDocumentsSection extends StatelessWidget {
  const _ConstructionDocumentsSection({
    required this.future,
    required this.downloading,
    required this.viewing,
    required this.onRetry,
    required this.onView,
    required this.onDownload,
  });

  final Future<List<ConstructionDocument>> future;
  final Set<String> downloading;
  final Set<String> viewing;
  final VoidCallback onRetry;
  final ValueChanged<ConstructionDocument> onView;
  final ValueChanged<ConstructionDocument> onDownload;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ConstructionDocument>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Documents',
                style: TextStyle(
                  color: AppColors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                snapshot.error.toString(),
                style: const TextStyle(color: AppColors.grey, fontSize: 13),
              ),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          );
        }

        final documents = snapshot.data ?? const <ConstructionDocument>[];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primaryTintStrong),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Documents',
                style: TextStyle(
                  color: AppColors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Construction paperwork uploaded by your society admins.',
                style: TextStyle(color: AppColors.grey, fontSize: 12),
              ),
              const SizedBox(height: 12),
              if (documents.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      'No construction documents uploaded yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.grey, fontSize: 13),
                    ),
                  ),
                )
              else
                for (var index = 0; index < documents.length; index++) ...[
                  _ConstructionDocumentRow(
                    document: documents[index],
                    downloading: downloading.contains(documents[index].id),
                    viewing: viewing.contains(documents[index].id),
                    onView: () => onView(documents[index]),
                    onDownload: () => onDownload(documents[index]),
                  ),
                  if (index < documents.length - 1)
                    const Divider(height: 16, color: Color(0xFFD8D8D8)),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _ConstructionDocumentRow extends StatelessWidget {
  const _ConstructionDocumentRow({
    required this.document,
    required this.downloading,
    required this.viewing,
    required this.onView,
    required this.onDownload,
  });

  final ConstructionDocument document;
  final bool downloading;
  final bool viewing;
  final VoidCallback onView;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final uploadedBy = document.uploadedByName;
    final localDate = document.createdAt.toLocal();
    final date = MaterialLocalizations.of(context).formatMediumDate(localDate);
    final time = TimeOfDay.fromDateTime(localDate).format(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.insert_drive_file_outlined,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                document.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${uploadedBy?.isNotEmpty == true ? uploadedBy : '—'} · $date, $time',
                style: const TextStyle(color: AppColors.grey, fontSize: 11),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: viewing ? null : onView,
                    icon: viewing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.visibility_outlined, size: 16),
                    label: const Text('View'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: downloading ? null : onDownload,
                    icon: downloading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined, size: 16),
                    label: const Text('Download'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConstructionAttachmentsViewer extends StatefulWidget {
  const _ConstructionAttachmentsViewer({
    required this.documents,
    required this.loadDocument,
    required this.onDownloadZip,
  });

  final List<ConstructionDocument> documents;
  final Future<ConstructionDocumentDownload> Function(
    ConstructionDocument document,
  ) loadDocument;
  final Future<void> Function() onDownloadZip;

  @override
  State<_ConstructionAttachmentsViewer> createState() =>
      _ConstructionAttachmentsViewerState();
}

class _ConstructionAttachmentsViewerState
    extends State<_ConstructionAttachmentsViewer> {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _downloadingZip = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _downloadZip() async {
    if (_downloadingZip) return;
    setState(() => _downloadingZip = true);
    try {
      await widget.onDownloadZip();
    } finally {
      if (mounted) setState(() => _downloadingZip = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.documents[_currentIndex];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          '${_currentIndex + 1} of ${widget.documents.length} attachments',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          if (widget.documents.length > 1)
            TextButton.icon(
              onPressed: _downloadingZip ? null : _downloadZip,
              icon: _downloadingZip
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.folder_zip_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
              label: const Text(
                'ZIP',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              document.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.documents.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) => _ConstructionAttachmentPreview(
                document: widget.documents[index],
                loadDocument: () =>
                    widget.loadDocument(widget.documents[index]),
              ),
            ),
          ),
          if (widget.documents.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _currentIndex == 0
                        ? null
                        : () => _pageController.previousPage(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                            ),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Previous'),
                  ),
                  Text(
                    '${_currentIndex + 1} / ${widget.documents.length}',
                    style: const TextStyle(color: AppColors.grey),
                  ),
                  TextButton.icon(
                    onPressed: _currentIndex == widget.documents.length - 1
                        ? null
                        : () => _pageController.nextPage(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                            ),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Next'),
                    iconAlignment: IconAlignment.end,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ConstructionAttachmentPreview extends StatefulWidget {
  const _ConstructionAttachmentPreview({
    required this.document,
    required this.loadDocument,
  });

  final ConstructionDocument document;
  final Future<ConstructionDocumentDownload> Function() loadDocument;

  @override
  State<_ConstructionAttachmentPreview> createState() =>
      _ConstructionAttachmentPreviewState();
}

class _ConstructionAttachmentPreviewState
    extends State<_ConstructionAttachmentPreview> {
  late Future<ConstructionDocumentDownload> _download;

  @override
  void initState() {
    super.initState();
    _download = widget.loadDocument();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ConstructionDocumentDownload>(
      future: _download,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                snapshot.error is ConstructionException
                    ? (snapshot.error! as ConstructionException).message
                    : 'Could not load ${widget.document.label}.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final download = snapshot.data!;
        final contentType = download.contentType.toLowerCase();
        final fileName = download.fileName.toLowerCase();
        if (contentType.contains('pdf') || fileName.endsWith('.pdf')) {
          return PdfPreview(
            build: (_) async => download.bytes,
            canChangeOrientation: false,
            canChangePageFormat: false,
            pdfFileName: download.fileName,
          );
        }
        if (contentType.startsWith('image/') && !contentType.contains('svg')) {
          return InteractiveViewer(
            child: Center(
              child: Image.memory(
                download.bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Text(
                  'This image could not be displayed.',
                ),
              ),
            ),
          );
        }
        if (contentType.startsWith('text/') ||
            const ['.txt', '.csv', '.md', '.log'].any(fileName.endsWith)) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              utf8.decode(download.bytes, allowMalformed: true),
            ),
          );
        }
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'In-app preview is not available for ${download.fileName}. '
              'Use Download to save this file.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }
}
