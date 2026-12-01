import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/announcement_repository.dart';
import 'announcement_widgets.dart';

class HomeAnnouncementsSection extends StatefulWidget {
  const HomeAnnouncementsSection({
    super.key,
    required this.onOpenAnnouncement,
  });

  final ValueChanged<String> onOpenAnnouncement;

  @override
  State<HomeAnnouncementsSection> createState() =>
      _HomeAnnouncementsSectionState();
}

class _HomeAnnouncementsSectionState extends State<HomeAnnouncementsSection> {
  final _repository = AnnouncementRepository();
  late Future<List<ResidentAnnouncement>> _announcementsFuture;

  @override
  void initState() {
    super.initState();
    _announcementsFuture = _repository.loadResidentAnnouncements();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  void _reload() {
    setState(
      () => _announcementsFuture = _repository.loadResidentAnnouncements(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: FutureBuilder<List<ResidentAnnouncement>>(
        future: _announcementsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 2,
                ),
              ),
            );
          }
          if (snapshot.hasError) {
            return _HomeAnnouncementsMessage(
              message: 'Could not load announcements: ${snapshot.error}',
              actionLabel: 'Try again',
              onAction: _reload,
            );
          }
          final announcements = snapshot.data;
          if (announcements == null || announcements.isEmpty) {
            return const _HomeAnnouncementsMessage(
              message: 'No announcements yet.',
            );
          }
          final latest = announcements.toList()
            ..sort(
              (first, second) =>
                  second.displayDate.compareTo(first.displayDate),
            );
          final latestTwo = latest.take(2).toList();
          return Column(
            children: [
              for (var index = 0; index < latestTwo.length; index++) ...[
                _HomeAnnouncementCard(
                  announcement: latestTwo[index],
                  onTap: () => widget.onOpenAnnouncement(latestTwo[index].id),
                ),
                if (index < latestTwo.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HomeAnnouncementCard extends StatelessWidget {
  const _HomeAnnouncementCard({
    required this.announcement,
    required this.onTap,
  });

  final ResidentAnnouncement announcement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final description = announcementDetailText(announcement.detail ?? '');
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.lightGrey),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: AppColors.blueTint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.campaign_outlined,
                  color: AppColors.iconBlue,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      announcement.brief,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.black,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description.isEmpty
                          ? 'No description provided.'
                          : description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      formatAnnouncementDate(announcement.displayDate),
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.grey,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeAnnouncementsMessage extends StatelessWidget {
  const _HomeAnnouncementsMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.lightGrey),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.grey, fontSize: 12),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
