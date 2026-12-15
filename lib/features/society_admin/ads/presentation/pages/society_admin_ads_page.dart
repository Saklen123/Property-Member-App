import 'package:flutter/material.dart';
import 'package:jinanam_property_member/core/widgets/in_app_file_preview.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../data/society_admin_api.dart';
import '../../data/society_admin_ads_models.dart';
import '../../data/society_admin_ads_repository.dart';

class SocietyAdminAdsPage extends StatefulWidget {
  const SocietyAdminAdsPage({
    super.key,
    this.repository,
  });

  final SocietyAdminAdsRepository? repository;

  @override
  State<SocietyAdminAdsPage> createState() => _SocietyAdminAdsPageState();
}

class _SocietyAdminAdsPageState extends State<SocietyAdminAdsPage> {
  late final SocietyAdminAdsRepository _repository;
  late Future<SocietyAdminAdsData> _data;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SocietyAdminAdsRepository();
    _data = _repository.loadData();
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _repository.loadData();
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

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            title: const Text('Ads'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: AppColors.accentLight,
              tabs: [
                Tab(text: 'Admin'),
                Tab(text: 'Member'),
                Tab(text: 'Popup'),
              ],
            ),
          ),
          body: FutureBuilder<SocietyAdminAdsData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _AdsError(
                  message: snapshot.error is SocietyAdminApiException
                      ? (snapshot.error! as SocietyAdminApiException).message
                      : 'Could not load ads.',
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
                  _AdsList(
                    section: 'Admin',
                    banners: data.admin,
                    onRefresh: _reload,
                  ),
                  _AdsList(
                    section: 'Member',
                    banners: data.member,
                    onRefresh: _reload,
                  ),
                  _AdsList(
                    section: 'Popup',
                    banners: data.popup,
                    onRefresh: _reload,
                  ),
                ],
              );
            },
          ),
        ),
      );
}

class _AdsList extends StatelessWidget {
  const _AdsList({
    required this.section,
    required this.banners,
    required this.onRefresh,
  });

  final String section;
  final List<SocietyAdminAdBanner> banners;
  final Future<void> Function() onRefresh;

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
                title: Text('$section banners'),
                subtitle: const Text('Society-wide'),
                trailing: Text(
                  '${banners.length}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (banners.isEmpty)
              const Card(
                color: AppColors.white,
                elevation: 0,
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No banners in this section.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              for (final banner in banners) _BannerCard(banner: banner),
          ],
        ),
      );
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner});

  final SocietyAdminAdBanner banner;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 3,
              child: InkWell(
                onTap: () => showInAppFilePreview(
                  context,
                  banner.imageUrl,
                  title: banner.title,
                ),
                child: Image.network(
                  banner.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const ColoredBox(
                    color: AppColors.primaryTint,
                    child: Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: AppColors.primary,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          banner.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        banner.status,
                        style: TextStyle(
                          color: banner.status == 'ACTIVE'
                              ? AppColors.success
                              : AppColors.grey,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => _openLink(context, banner.linkUrl),
                    child: Text(
                      banner.linkUrl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Expires: ${_date(banner.expiresAt)} · By ${banner.createdByName}',
                    style: const TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                  if (banner.section == 'MEMBER' && banner.showInPopup)
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Text(
                        'Also shown in the popup carousel',
                        style: TextStyle(color: AppColors.grey, fontSize: 11),
                      ),
                    ),
                  if (banner.section == 'POPUP')
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        'Popup order: ${banner.popupOrder + 1}',
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _AdsError extends StatelessWidget {
  const _AdsError({required this.message, required this.onRetry});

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

Future<void> _openLink(BuildContext context, String value) async {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open this ad link.')),
    );
  }
}

String _date(DateTime? value) {
  if (value == null) return '—';
  return '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';
}
