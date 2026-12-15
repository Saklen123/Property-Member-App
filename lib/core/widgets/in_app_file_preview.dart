import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_colors.dart';

class InAppFilePreviewData {
  const InAppFilePreviewData({
    required this.bytes,
    required this.fileName,
    this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String? contentType;
}

Future<void> showInAppFilePreview(
  BuildContext context,
  String fileUrl, {
  String? title,
  String? fileName,
  Future<InAppFilePreviewData> Function()? loadFile,
  http.Client? client,
  bool fullScreen = false,
}) async {
  final uri = Uri.tryParse(fileUrl);
  if (loadFile == null &&
      (uri == null || uri.scheme != 'https' || uri.host.isEmpty)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This file link is invalid.')),
    );
    return;
  }

  await showDialog<void>(
    context: context,
    builder: (_) => _InAppFilePreviewDialog(
      uri: uri,
      title: title,
      fileName: fileName,
      loadFile: loadFile,
      client: client,
      fullScreen: fullScreen,
    ),
  );
}

class _InAppFilePreviewDialog extends StatefulWidget {
  const _InAppFilePreviewDialog({
    required this.uri,
    this.title,
    this.fileName,
    this.loadFile,
    this.client,
    this.fullScreen = false,
  });

  final Uri? uri;
  final String? title;
  final String? fileName;
  final Future<InAppFilePreviewData> Function()? loadFile;
  final http.Client? client;
  final bool fullScreen;

  @override
  State<_InAppFilePreviewDialog> createState() =>
      _InAppFilePreviewDialogState();
}

class _InAppFilePreviewDialogState extends State<_InAppFilePreviewDialog> {
  late final http.Client _client;
  late final bool _ownsClient;
  late Future<_PreviewFile> _file;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client = widget.client ?? http.Client();
    _file = _loadFile();
  }

  @override
  void dispose() {
    if (_ownsClient) _client.close();
    super.dispose();
  }

  Future<_PreviewFile> _loadFile() async {
    final loadFile = widget.loadFile;
    if (loadFile != null) {
      final data = await loadFile();
      if (data.bytes.isEmpty) {
        throw const _FilePreviewException('This file is empty.');
      }
      return _PreviewFile(
        bytes: data.bytes,
        contentType: data.contentType?.toLowerCase() ?? '',
        fileName: data.fileName,
      );
    }

    final uri = widget.uri;
    if (uri == null) {
      throw const _FilePreviewException('This file link is invalid.');
    }

    try {
      final response = await _client.get(
        uri,
        headers: const {
          'Accept': 'application/pdf, image/*, text/plain, text/*',
        },
      ).timeout(const Duration(seconds: 45));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _FilePreviewException(
          'Could not load this file (${response.statusCode}).',
        );
      }
      if (response.bodyBytes.isEmpty) {
        throw const _FilePreviewException('This file is empty.');
      }

      final contentType =
          response.headers['content-type']?.split(';').first.trim() ?? '';
      final pathFileName = uri.pathSegments.isEmpty
          ? 'Attachment'
          : Uri.decodeComponent(uri.pathSegments.last);
      final fileName = widget.fileName ?? pathFileName;
      return _PreviewFile(
        bytes: response.bodyBytes,
        contentType: contentType.toLowerCase(),
        fileName: fileName.isEmpty ? 'Attachment' : fileName,
      );
    } on TimeoutException {
      throw const _FilePreviewException(
        'Loading this file timed out. Check your connection and try again.',
      );
    } on SocketException {
      throw const _FilePreviewException(
        'Could not connect to the file service.',
      );
    } on http.ClientException {
      throw const _FilePreviewException(
        'Could not connect to the file service.',
      );
    } on FormatException {
      throw const _FilePreviewException('This file link is invalid.');
    }
  }

  void _retry() {
    final request = _loadFile();
    setState(() {
      _file = request;
    });
  }

  Future<void> _saveFile(_PreviewFile file) async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      final saved = await FilePicker.saveFile(
        fileName: file.downloadFileName,
        bytes: file.bytes,
        mimeType: file.downloadContentType,
      );
      if (saved != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${file.downloadFileName} saved.')),
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message ?? 'Could not save this file.'),
          ),
        );
      }
    } on FileSystemException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save this file: ${error.message}')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      width: widget.fullScreen ? double.infinity : 900,
      height: widget.fullScreen
          ? double.infinity
          : MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8, right: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title?.trim().isNotEmpty == true
                        ? widget.title!.trim()
                        : 'File preview',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                FutureBuilder<_PreviewFile>(
                  future: _file,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox.shrink();
                    return TextButton.icon(
                      onPressed:
                          _downloading ? null : () => _saveFile(snapshot.data!),
                      icon: _downloading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.download_rounded),
                      label: const Text('Download'),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Close preview',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<_PreviewFile>(
              future: _file,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _PreviewError(
                    error: snapshot.error,
                    onRetry: _retry,
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  );
                }

                final file = snapshot.data!;
                if (file.isPdf) {
                  return PdfPreview(
                    build: (_) async => file.bytes,
                    canChangeOrientation: false,
                    canChangePageFormat: false,
                    pdfFileName: file.downloadFileName,
                  );
                }
                if (file.isImage) {
                  return InteractiveViewer(
                    child: Center(
                      child: Image.memory(
                        file.bytes,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('This image could not be displayed.'),
                        ),
                      ),
                    ),
                  );
                }
                if (file.isText) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(
                      file.textContent,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  );
                }
                return _UnsupportedPreview(
                  uri: widget.uri,
                  fileName: file.fileName,
                  canOpenExternally: widget.loadFile == null,
                );
              },
            ),
          ),
        ],
      ),
    );
    if (widget.fullScreen) return Dialog.fullscreen(child: content);
    return Dialog(insetPadding: const EdgeInsets.all(16), child: content);
  }
}

class _PreviewFile {
  const _PreviewFile({
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String contentType;
  final String fileName;

  bool get hasPdfSignature =>
      bytes.length >= 5 &&
      bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46 &&
      bytes[4] == 0x2d;

  bool get isPdf =>
      hasPdfSignature ||
      contentType.contains('pdf') ||
      fileName.toLowerCase().endsWith('.pdf');

  bool get isText =>
      contentType.startsWith('text/') ||
      const ['.txt', '.csv', '.log', '.md']
          .any(fileName.toLowerCase().endsWith);

  String get textContent => utf8.decode(bytes, allowMalformed: true);

  String get downloadFileName {
    if (hasPdfSignature && !fileName.toLowerCase().endsWith('.pdf')) {
      final dotIndex = fileName.lastIndexOf('.');
      final stem = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
      return '$stem.pdf';
    }
    return fileName.isEmpty ? 'Attachment' : fileName;
  }

  String get downloadContentType {
    if (hasPdfSignature) return 'application/pdf';
    return contentType.isEmpty ? 'application/octet-stream' : contentType;
  }

  bool get isImage {
    if (contentType == 'image/svg+xml') return false;
    if (contentType.startsWith('image/')) return true;
    final name = fileName.toLowerCase();
    return const ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.heic', '.heif']
        .any(name.endsWith);
  }
}

class _PreviewError extends StatelessWidget {
  const _PreviewError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insert_drive_file_outlined,
                color: AppColors.grey,
                size: 36,
              ),
              const SizedBox(height: 12),
              Text(
                error is _FilePreviewException
                    ? (error as _FilePreviewException).message
                    : error?.toString() ?? 'Could not preview this file.',
                textAlign: TextAlign.center,
              ),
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

class _UnsupportedPreview extends StatelessWidget {
  const _UnsupportedPreview({
    required this.uri,
    required this.fileName,
    required this.canOpenExternally,
  });

  final Uri? uri;
  final String fileName;
  final bool canOpenExternally;

  Future<void> _openExternally(BuildContext context) async {
    final target = uri;
    if (target != null &&
        !await launchUrl(target, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this file externally.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insert_drive_file_outlined,
                color: AppColors.grey,
                size: 36,
              ),
              const SizedBox(height: 12),
              Text(
                'In-app preview supports PDF and image files. '
                '$fileName is not supported.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              if (canOpenExternally)
                OutlinedButton.icon(
                  onPressed: () => _openExternally(context),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Open externally'),
                ),
            ],
          ),
        ),
      );
}

class _FilePreviewException implements Exception {
  const _FilePreviewException(this.message);

  final String message;
}
