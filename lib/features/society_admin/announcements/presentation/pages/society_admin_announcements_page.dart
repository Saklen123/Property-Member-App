import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_announcement_models.dart';
import '../../data/society_admin_announcement_repository.dart';

class SocietyAdminAnnouncementsPage extends StatefulWidget {
  const SocietyAdminAnnouncementsPage({
    super.key,
    this.repository,
  });

  final SocietyAdminAnnouncementRepository? repository;

  @override
  State<SocietyAdminAnnouncementsPage> createState() =>
      _SocietyAdminAnnouncementsPageState();
}

class _SocietyAdminAnnouncementsPageState
    extends State<SocietyAdminAnnouncementsPage> {
  late final SocietyAdminAnnouncementRepository _repository;
  late Future<SocietyAdminAnnouncementsData> _data;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminAnnouncementRepository();
    _data = _repository.loadAnnouncements();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadAnnouncements();
    setState(() => _data = future);
    try {
      await future;
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _createAnnouncement() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _AnnouncementEditorDialog(
        repository: _repository,
      ),
    );
    if (saved == true && mounted) await _reload();
  }

  Future<void> _viewAnnouncement(
    SocietyAdminAnnouncement announcement,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => _AnnouncementDetailsDialog(
        announcement: announcement,
        onEdit: () => Navigator.pop(context, 'edit'),
        onSendForApproval: () async {
          await _repository.sendForApproval(announcement.id);
          if (context.mounted) Navigator.pop(context, 'refresh');
        },
      ),
    );
    if (!mounted) return;
    if (result == 'edit') {
      final saved = await showDialog<bool>(
        context: context,
        builder: (context) => _AnnouncementEditorDialog(
          repository: _repository,
          announcement: announcement,
        ),
      );
      if (saved == true && mounted) await _reload();
    } else if (result == 'refresh') {
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 4,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Announcements'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
              TextButton.icon(
                onPressed: _createAnnouncement,
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text(
                  'Add',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.accentLight,
              tabs: [
                Tab(text: 'Draft'),
                Tab(text: 'Awaiting Approval'),
                Tab(text: 'Active'),
                Tab(text: 'Retired'),
              ],
            ),
          ),
          body: FutureBuilder<SocietyAdminAnnouncementsData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _AnnouncementsError(
                  message: snapshot.error is SocietyAdminApiException
                      ? (snapshot.error! as SocietyAdminApiException).message
                      : 'Could not load announcements.',
                  onRetry: _reload,
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              final data = snapshot.data!;
              return TabBarView(
                children: [
                  _AnnouncementList(
                    announcements: data.forStatus('DRAFT'),
                    onRefresh: _reload,
                    onView: _viewAnnouncement,
                  ),
                  _AnnouncementList(
                    announcements: data.forStatus('PENDING_APPROVAL'),
                    onRefresh: _reload,
                    onView: _viewAnnouncement,
                  ),
                  _AnnouncementList(
                    announcements: data.forStatus('ACTIVE'),
                    onRefresh: _reload,
                    onView: _viewAnnouncement,
                  ),
                  _AnnouncementList(
                    announcements: data.forStatus('RETIRED'),
                    onRefresh: _reload,
                    onView: _viewAnnouncement,
                  ),
                ],
              );
            },
          ),
        ),
      );
}

class _AnnouncementList extends StatelessWidget {
  const _AnnouncementList({
    required this.announcements,
    required this.onRefresh,
    required this.onView,
  });

  final List<SocietyAdminAnnouncement> announcements;
  final Future<void> Function() onRefresh;
  final ValueChanged<SocietyAdminAnnouncement> onView;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: AppColors.white,
              elevation: 0,
              child: ListTile(
                leading: const Icon(
                  Icons.campaign_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  announcements.isEmpty
                      ? 'Announcements'
                      : '${_statusLabel(announcements.first.status)} announcements',
                ),
                subtitle: const Text('Society-wide announcement access'),
                trailing: Text(
                  '${announcements.length}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (announcements.isEmpty)
              const Card(
                color: AppColors.white,
                elevation: 0,
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No announcements in this section.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              for (final announcement in announcements)
                Card(
                  color: AppColors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      announcement.brief,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${_typeLabel(announcement.type)} · '
                      '${_recipientLabel(announcement.recipients)}'
                      '${announcement.includeManagers ? ' · Includes managers' : ''}'
                      ' · By ${announcement.createdByName}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => onView(announcement),
                  ),
                ),
          ],
        ),
      );
}

class _AnnouncementDetailsDialog extends StatefulWidget {
  const _AnnouncementDetailsDialog({
    required this.announcement,
    required this.onEdit,
    required this.onSendForApproval,
  });

  final SocietyAdminAnnouncement announcement;
  final VoidCallback onEdit;
  final Future<void> Function() onSendForApproval;

  @override
  State<_AnnouncementDetailsDialog> createState() =>
      _AnnouncementDetailsDialogState();
}

class _AnnouncementDetailsDialogState
    extends State<_AnnouncementDetailsDialog> {
  bool _sending = false;
  String? _error;

  Future<void> _sendForApproval() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSendForApproval();
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final announcement = widget.announcement;
    return AlertDialog(
      title: Text(announcement.brief),
      content: SizedBox(
        width: 440,
        child: ListView(
          shrinkWrap: true,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _StatusChip(label: _statusLabel(announcement.status)),
                _StatusChip(label: _typeLabel(announcement.type)),
                _StatusChip(
                  label: '${_recipientLabel(announcement.recipients)}'
                      '${announcement.includeManagers ? ' + Managers' : ''}',
                ),
              ],
            ),
            if (announcement.rejectionNote?.isNotEmpty == true) ...[
              const SizedBox(height: 12),
              Text(
                'Changes requested: ${announcement.rejectionNote}',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              announcement.detail == null || announcement.detail!.trim().isEmpty
                  ? 'No detailed description provided.'
                  : _plainText(announcement.detail!),
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
            const Divider(height: 24),
            _MetaLine(
              label: 'Created by',
              value: announcement.createdByName,
            ),
            _MetaLine(
              label: 'Created',
              value: _dateTime(announcement.createdAt),
            ),
            _MetaLine(
              label: 'Expires',
              value: _dateTime(announcement.expiresAt),
            ),
            _MetaLine(
              label: 'Posted',
              value: _dateTime(announcement.postedAt),
            ),
            if (announcement.approvedByName != null)
              _MetaLine(
                label: 'Approved by',
                value: announcement.approvedByName!,
              ),
            if (announcement.replyToEmail?.isNotEmpty == true)
              _MetaLine(
                label: 'Reply to',
                value: announcement.replyToEmail!,
              ),
            if (announcement.allAttachments.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Attachments',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final attachment in announcement.allAttachments)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.attach_file_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    attachment.originalName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (announcement.canEdit)
          TextButton(
            onPressed: _sending ? null : widget.onEdit,
            child: const Text('Edit'),
          ),
        if (announcement.status == 'DRAFT')
          TextButton(
            onPressed: _sending ? null : _sendForApproval,
            child: Text(_sending ? 'Sending…' : 'Send for approval'),
          ),
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _AnnouncementEditorDialog extends StatefulWidget {
  const _AnnouncementEditorDialog({
    required this.repository,
    this.announcement,
  });

  final SocietyAdminAnnouncementRepository repository;
  final SocietyAdminAnnouncement? announcement;

  @override
  State<_AnnouncementEditorDialog> createState() =>
      _AnnouncementEditorDialogState();
}

class _AnnouncementEditorDialogState extends State<_AnnouncementEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _briefController;
  late final TextEditingController _detailController;
  late final TextEditingController _replyToController;
  late String _type;
  late String _recipients;
  late bool _includeManagers;
  DateTime? _expiresAt;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.announcement != null;

  @override
  void initState() {
    super.initState();
    final announcement = widget.announcement;
    _briefController = TextEditingController(text: announcement?.brief ?? '');
    _detailController = TextEditingController(text: announcement?.detail ?? '');
    _replyToController =
        TextEditingController(text: announcement?.replyToEmail ?? '');
    _type = announcement?.type ?? 'GENERAL';
    _recipients = announcement?.recipients ?? 'EVERYONE';
    _includeManagers = announcement?.includeManagers ?? false;
    _expiresAt = announcement?.expiresAt;
  }

  @override
  void dispose() {
    _briefController.dispose();
    _detailController.dispose();
    _replyToController.dispose();
    super.dispose();
  }

  Future<void> _chooseExpiry() async {
    final now = DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _expiresAt ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (selectedDate == null || !mounted) return;
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_expiresAt ?? now),
    );
    if (selectedTime == null || !mounted) return;
    setState(() {
      _expiresAt = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final type = _type;
      final brief = _briefController.text.trim();
      final recipients = _recipients;
      final detail = _detailController.text.trim();
      final replyToEmail = _replyToController.text.trim();
      final announcement = widget.announcement;
      if (announcement == null) {
        await widget.repository.createAnnouncement(
          type: type,
          brief: brief,
          recipients: recipients,
          includeManagers: _includeManagers,
          detail: detail,
          replyToEmail: replyToEmail,
          expiresAt: _expiresAt,
        );
      } else {
        await widget.repository.updateAnnouncement(
          id: announcement.id,
          type: type,
          brief: brief,
          recipients: recipients,
          includeManagers: _includeManagers,
          detail: detail,
          replyToEmail: replyToEmail,
          expiresAt: _expiresAt,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on SocietyAdminApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(_isEditing ? 'Edit announcement' : 'Add announcement'),
        content: SizedBox(
          width: 480,
          child: Form(
            key: _formKey,
            child: ListView(
              shrinkWrap: true,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'FM', child: Text('FM')),
                    DropdownMenuItem(
                      value: 'GENERAL',
                      child: Text('General'),
                    ),
                    DropdownMenuItem(
                      value: 'SOCIETY',
                      child: Text('Society'),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _type = value);
                        },
                ),
                TextFormField(
                  controller: _briefController,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    labelText: 'Brief description *',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Brief description is required.'
                      : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _recipients,
                  decoration: const InputDecoration(labelText: 'Recipients'),
                  items: const [
                    DropdownMenuItem(
                      value: 'EVERYONE',
                      child: Text('Everyone'),
                    ),
                    DropdownMenuItem(
                      value: 'OWNERS_AND_TENANTS',
                      child: Text('Owners and Tenants'),
                    ),
                    DropdownMenuItem(
                      value: 'OWNERS_ONLY',
                      child: Text('Owners Only'),
                    ),
                    DropdownMenuItem(
                      value: 'TENANTS_ONLY',
                      child: Text('Tenants Only'),
                    ),
                    DropdownMenuItem(
                      value: 'ALL_MEMBERS',
                      child: Text('All Members'),
                    ),
                    DropdownMenuItem(
                      value: 'SECURITY',
                      child: Text('Security'),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _recipients = value);
                          }
                        },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include managers'),
                  value: _includeManagers,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _includeManagers = value),
                ),
                TextFormField(
                  controller: _detailController,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Detailed description',
                    alignLabelWithHint: true,
                  ),
                ),
                TextFormField(
                  controller: _replyToController,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'Reply-to email'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(value.trim())) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _chooseExpiry,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _expiresAt == null
                        ? 'Set expiry date and time *'
                        : 'Expires ${_dateTime(_expiresAt)}',
                  ),
                ),
                if (_expiresAt == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Text(
                      'An expiry date and time are required.',
                      style: TextStyle(color: AppColors.error, fontSize: 12),
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving || _expiresAt == null ? null : _save,
            child: Text(
              _saving
                  ? 'Saving…'
                  : _isEditing
                      ? 'Save changes'
                      : 'Save draft',
            ),
          ),
        ],
      );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Chip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        visualDensity: VisualDensity.compact,
      );
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    if (value == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        '$label: $value',
        style: const TextStyle(color: AppColors.grey, fontSize: 12),
      ),
    );
  }
}

class _AnnouncementsError extends StatelessWidget {
  const _AnnouncementsError({
    required this.message,
    required this.onRetry,
  });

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

String _statusLabel(String status) => switch (status) {
      'DRAFT' => 'Draft',
      'PENDING_APPROVAL' => 'Awaiting approval',
      'ACTIVE' => 'Active',
      'RETIRED' => 'Retired',
      _ => status,
    };

String _typeLabel(String type) => switch (type) {
      'FM' => 'FM',
      'GENERAL' => 'General',
      'SOCIETY' => 'Society',
      _ => type,
    };

String _recipientLabel(String recipients) => switch (recipients) {
      'EVERYONE' => 'Everyone',
      'OWNERS_AND_TENANTS' => 'Owners and Tenants',
      'OWNERS_ONLY' => 'Owners Only',
      'TENANTS_ONLY' => 'Tenants Only',
      'ALL_MEMBERS' => 'All Members',
      'SECURITY' => 'Security',
      _ => recipients,
    };

String _plainText(String value) => value
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'</(p|div|li)>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .trim();

String _dateTime(DateTime? value) {
  if (value == null) return '—';
  return '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year} '
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
}
