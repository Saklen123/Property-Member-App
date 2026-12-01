import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/announcement_repository.dart';
import '../widgets/announcement_widgets.dart';

class ResidentAnnouncementDetailPage extends StatefulWidget {
  const ResidentAnnouncementDetailPage({super.key, required this.id});

  final String id;

  @override
  State<ResidentAnnouncementDetailPage> createState() =>
      _ResidentAnnouncementDetailPageState();
}

class _ResidentAnnouncementDetailPageState
    extends State<ResidentAnnouncementDetailPage> {
  final _repository = AnnouncementRepository();
  late Future<ResidentAnnouncement> _announcementFuture;
  int? _loadingAttachmentIndex;

  @override
  void initState() {
    super.initState();
    _announcementFuture = _repository.loadResidentAnnouncement(widget.id);
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  void _reload() {
    setState(
      () =>
          _announcementFuture = _repository.loadResidentAnnouncement(widget.id),
    );
  }

  Future<void> _openAttachment(
    ResidentAnnouncement announcement,
    AnnouncementAttachment attachment,
    int index,
  ) async {
    setState(() => _loadingAttachmentIndex = index);
    try {
      final file = await _repository.downloadAttachment(
        announcementId: announcement.id,
        index: index,
        fallbackFileName: attachment.originalName,
      );
      if (!mounted) return;
      if (file.contentType.toLowerCase().startsWith('image/')) {
        await _showImagePreview(file);
      } else {
        await _saveFile(file);
      }
    } on AnnouncementException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _loadingAttachmentIndex = null);
    }
  }

  Future<void> _showImagePreview(AnnouncementFile file) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      file.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(
                    file.bytes,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('This image could not be displayed.'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await _saveFile(file);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  },
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Save image'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveFile(AnnouncementFile file) async {
    try {
      final savedUri = await FilePicker.saveFile(
        fileName: _safeFileName(file.fileName),
        bytes: file.bytes,
        mimeType: file.contentType,
      );
      if (!mounted || savedUri == null) return;
      _showMessage('Attachment saved.');
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not save attachment: ${error.message}');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
        title: const Text('Announcement'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<ResidentAnnouncement>(
        future: _announcementFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _DetailError(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final announcement = snapshot.data;
          if (announcement == null) {
            return _DetailError(
              message: 'This announcement could not be found.',
              onRetry: _reload,
            );
          }
          return _buildDetails(announcement);
        },
      ),
    );
  }

  Widget _buildDetails(ResidentAnnouncement announcement) {
    final attachments = announcement.allAttachments;
    final description = announcementDetailText(announcement.detail ?? '');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      announcement.brief,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _AnnouncementStatusBadge(status: announcement.status),
                ],
              ),
              const SizedBox(height: 13),
              _DetailMetadata(
                icon: Icons.business_outlined,
                label:
                    'Published by ${normalizeAnnouncementCreator(announcement.createdByName)}',
              ),
              const SizedBox(height: 7),
              _DetailMetadata(
                icon: Icons.schedule_rounded,
                label:
                    'Posted ${formatAnnouncementDate(announcement.displayDate)}',
              ),
              if (announcement.expiresAt != null) ...[
                const SizedBox(height: 7),
                _DetailMetadata(
                  icon: Icons.event_outlined,
                  label:
                      'Expires ${formatAnnouncementDate(announcement.expiresAt!)}',
                ),
              ],
              const Divider(height: 25),
              Text(
                description.isEmpty ? 'No description provided.' : description,
                style: TextStyle(
                  color: description.isEmpty ? AppColors.grey : AppColors.black,
                  fontSize: 14,
                  height: 1.6,
                  fontStyle:
                      description.isEmpty ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ],
          ),
        ),
        if (attachments.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: AppColors.lightGrey),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Attachments (${attachments.length})',
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                for (var index = 0; index < attachments.length; index++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      _attachmentIcon(attachments[index]),
                      color: AppColors.primary,
                    ),
                    title: Text(
                      attachments[index].originalName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      attachments[index].fileSize > 0
                          ? _formatFileSize(attachments[index].fileSize)
                          : 'Tap to view or save',
                    ),
                    trailing: _loadingAttachmentIndex == index
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined),
                    onTap: _loadingAttachmentIndex == null
                        ? () => _openAttachment(
                              announcement,
                              attachments[index],
                              index,
                            )
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DetailMetadata extends StatelessWidget {
  const _DetailMetadata({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.grey),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _AnnouncementStatusBadge extends StatelessWidget {
  const _AnnouncementStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isActive = status == 'ACTIVE';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isActive ? AppColors.greenTint : AppColors.slateTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          color: isActive ? AppColors.success : AppColors.grey,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});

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
              style: const TextStyle(color: AppColors.grey, height: 1.4),
            ),
            const SizedBox(height: 14),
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

IconData _attachmentIcon(AnnouncementAttachment attachment) {
  if (attachment.mimeType == 'application/pdf' ||
      attachment.fileName.toLowerCase().endsWith('.pdf')) {
    return Icons.picture_as_pdf_outlined;
  }
  if (attachment.mimeType.startsWith('image/')) {
    return Icons.image_outlined;
  }
  return Icons.insert_drive_file_outlined;
}

String _safeFileName(String fileName) {
  final basename = fileName.split(RegExp(r'[/\\]')).last.trim();
  return basename.isEmpty ? 'announcement-attachment' : basename;
}

String _formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
