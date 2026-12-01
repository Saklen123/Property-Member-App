import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/announcement_repository.dart';
import 'resident_announcement_detail_page.dart';
import '../widgets/announcement_widgets.dart';

class ResidentAnnouncementsPage extends StatefulWidget {
  const ResidentAnnouncementsPage({super.key});

  @override
  State<ResidentAnnouncementsPage> createState() =>
      _ResidentAnnouncementsPageState();
}

class _ResidentAnnouncementsPageState extends State<ResidentAnnouncementsPage> {
  final _repository = AnnouncementRepository();
  final _searchController = TextEditingController();
  late Future<List<ResidentAnnouncement>> _announcementsFuture;
  String _searchQuery = '';
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _announcementsFuture = _repository.loadResidentAnnouncements();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _repository.close();
    super.dispose();
  }

  void _reload() {
    setState(
      () => _announcementsFuture = _repository.loadResidentAnnouncements(),
    );
  }

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _dateRange,
      helpText: 'Filter by announcement date',
    );
    if (selected != null) setState(() => _dateRange = selected);
  }

  Future<void> _openAnnouncement(ResidentAnnouncement announcement) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ResidentAnnouncementDetailPage(id: announcement.id),
      ),
    );
  }

  List<ResidentAnnouncement> _filterAnnouncements(
    List<ResidentAnnouncement> announcements,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    return announcements.where((announcement) {
      final matchesSearch = query.isEmpty ||
          announcement.brief.toLowerCase().contains(query) ||
          announcementDetailText(announcement.detail ?? '')
              .toLowerCase()
              .contains(query);
      final localPostedDate = announcement.displayDate.toLocal();
      final matchesDate = _dateRange == null ||
          (!localPostedDate.isBefore(_dateRange!.start) &&
              localPostedDate.isBefore(
                _dateRange!.end.add(const Duration(days: 1)),
              ));
      return matchesSearch && matchesDate;
    }).toList()
      ..sort(
          (first, second) => second.displayDate.compareTo(first.displayDate));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Announcements'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<ResidentAnnouncement>>(
        future: _announcementsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _AnnouncementsError(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final announcements = snapshot.data;
          if (announcements == null) {
            return _AnnouncementsError(
              message: 'No announcements data was returned.',
              onRetry: _reload,
            );
          }
          return _buildList(announcements);
        },
      ),
    );
  }

  Widget _buildList(List<ResidentAnnouncement> announcements) {
    final filtered = _filterAnnouncements(announcements);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'News and updates from your community',
                style: TextStyle(color: AppColors.grey, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search announcements...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: _dateRange == null
                            ? 'Filter by date'
                            : 'Date: ${_formatDate(_dateRange!.start)} – ${_formatDate(_dateRange!.end)}',
                        onPressed: _chooseDateRange,
                        color: _dateRange == null
                            ? AppColors.grey
                            : AppColors.primary,
                        icon: const Icon(Icons.filter_list_rounded),
                      ),
                      if (_dateRange != null)
                        IconButton(
                          tooltip: 'Clear date filter',
                          onPressed: () => setState(() => _dateRange = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      if (_searchQuery.isNotEmpty)
                        IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                  filled: true,
                  fillColor: AppColors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: AppColors.lightGrey),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: AppColors.lightGrey),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? _EmptyAnnouncements(
                  hasAnnouncements: announcements.isNotEmpty,
                  onClearFilters: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                      _dateRange = null;
                    });
                  },
                )
              : RefreshIndicator(
                  onRefresh: () async {
                    final future = _repository.loadResidentAnnouncements();
                    setState(() => _announcementsFuture = future);
                    await future;
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _AnnouncementCard(
                      announcement: filtered[index],
                      onTap: () => _openAnnouncement(filtered[index]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.announcement,
    required this.onTap,
  });

  final ResidentAnnouncement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final attachments = announcement.allAttachments;
    final description = announcementDetailText(announcement.detail ?? '');
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.lightGrey),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      announcement.brief,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const _ActiveBadge(),
                ],
              ),
              const SizedBox(height: 11),
              _AnnouncementMetadata(
                icon: Icons.schedule_rounded,
                text:
                    'Posted ${formatAnnouncementDate(announcement.displayDate)}',
              ),
              const SizedBox(height: 6),
              _AnnouncementMetadata(
                icon: Icons.business_outlined,
                text:
                    'By ${normalizeAnnouncementCreator(announcement.createdByName)}',
              ),
              if (announcement.expiresAt != null) ...[
                const SizedBox(height: 6),
                _AnnouncementMetadata(
                  icon: Icons.event_outlined,
                  text:
                      'Expires ${formatAnnouncementDate(announcement.expiresAt!)}',
                ),
              ],
              if (attachments.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.attach_file_rounded,
                      size: 15,
                      color: AppColors.primaryLight,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${attachments.length} attachment${attachments.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(
                description.isEmpty ? 'No description provided.' : description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: description.isEmpty ? AppColors.grey : AppColors.black,
                  fontSize: 13,
                  height: 1.4,
                  fontStyle:
                      description.isEmpty ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementMetadata extends StatelessWidget {
  const _AnnouncementMetadata({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.grey),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.grey, fontSize: 11),
          ),
        ),
      ],
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.greenTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Active',
        style: TextStyle(
          color: AppColors.success,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyAnnouncements extends StatelessWidget {
  const _EmptyAnnouncements({
    required this.hasAnnouncements,
    required this.onClearFilters,
  });

  final bool hasAnnouncements;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 70),
        Icon(
          Icons.campaign_outlined,
          size: 48,
          color: AppColors.grey.withValues(alpha: 0.55),
        ),
        const SizedBox(height: 12),
        Text(
          hasAnnouncements
              ? 'No announcements match your search.'
              : 'No announcements yet.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.grey, fontSize: 14),
        ),
        if (hasAnnouncements) ...[
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: onClearFilters,
              child: const Text('Clear filters'),
            ),
          ),
        ],
      ],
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
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.campaign_outlined,
              size: 44,
              color: AppColors.grey,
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

String _formatDate(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}-${local.month.toString().padLeft(2, '0')}-${local.year}';
}
