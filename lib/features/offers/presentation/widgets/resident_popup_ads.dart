import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/resident_offers_models.dart';
import '../../data/resident_offers_repository.dart';

class ResidentPopupAds extends StatefulWidget {
  const ResidentPopupAds({super.key, this.repository, this.adStore});

  final ResidentOffersRepository? repository;
  final ResidentPopupAdStore? adStore;

  @override
  State<ResidentPopupAds> createState() => _ResidentPopupAdsState();
}

class _ResidentPopupAdsState extends State<ResidentPopupAds> {
  late final ResidentOffersRepository _repository;
  late final ResidentPopupAdStore _adStore;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ResidentOffersRepository();
    _adStore = widget.adStore ?? _SecureResidentPopupAdStore();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAndShowBanners();
    });
  }

  @override
  void dispose() {
    _repository.close();
    super.dispose();
  }

  Future<void> _loadAndShowBanners() async {
    if (_started) return;
    _started = true;
    try {
      final banners = await _repository.loadPopupBanners();
      if (!mounted) return;
      if (banners.isEmpty) return;

      final lastShownId = await _adStore.readLastShownAdId();
      if (!mounted) return;
      final banner = _selectNextBanner(banners, lastShownId);
      await _adStore.saveLastShownAdId(banner.id);
      if (!mounted) return;

      final action = await showDialog<_PopupAction>(
        context: context,
        builder: (dialogContext) => _PopupBannerDialog(
          banner: banner,
          onClose: () => Navigator.of(dialogContext).pop(_PopupAction.close),
          onOpen: () => Navigator.of(dialogContext).pop(_PopupAction.openLink),
        ),
      );
      if (mounted && action == _PopupAction.openLink) {
        await _openBanner(banner);
      }
    } on ResidentOffersException catch (error) {
      if (mounted) _showMessage('Could not load popup ads: ${error.message}');
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('Could not remember the last popup ad: ${error.message}');
      }
    }
  }

  ResidentOffer _selectNextBanner(
    List<ResidentOffer> banners,
    String? lastShownId,
  ) {
    final lastIndex = banners.indexWhere((banner) => banner.id == lastShownId);
    if (lastIndex == -1) return banners.first;
    return banners[(lastIndex + 1) % banners.length];
  }

  Future<void> _openBanner(ResidentOffer banner) async {
    final uri = Uri.tryParse(banner.linkUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      _showMessage('This ad link is invalid.');
      return;
    }
    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showMessage('Could not open this ad.');
    } on PlatformException catch (error) {
      if (mounted) _showMessage('Could not open this ad: ${error.message}');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

abstract interface class ResidentPopupAdStore {
  Future<String?> readLastShownAdId();
  Future<void> saveLastShownAdId(String id);
}

class _SecureResidentPopupAdStore implements ResidentPopupAdStore {
  _SecureResidentPopupAdStore() : _storage = const FlutterSecureStorage();

  static const _lastShownAdKey = 'jp_member_last_popup_ad';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readLastShownAdId() => _storage.read(key: _lastShownAdKey);

  @override
  Future<void> saveLastShownAdId(String id) =>
      _storage.write(key: _lastShownAdKey, value: id);
}

enum _PopupAction { close, openLink }

class _PopupBannerDialog extends StatelessWidget {
  const _PopupBannerDialog({
    required this.banner,
    required this.onClose,
    required this.onOpen,
  });

  final ResidentOffer banner;
  final VoidCallback onClose;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 380,
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        banner.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close ad',
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: AspectRatio(
                    aspectRatio: 4 / 5,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Material(
                        color: AppColors.primaryTint,
                        child: InkWell(
                          onTap: onOpen,
                          child: Image.network(
                            banner.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Icon(
                                Icons.local_offer_outlined,
                                color: AppColors.primary,
                                size: 44,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onClose,
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
