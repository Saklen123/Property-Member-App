import '../../data/society_admin_api.dart';
import 'society_admin_ads_models.dart';

class SocietyAdminAdsRepository {
  SocietyAdminAdsRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyAdminAdBanner>> loadAdminBanners() =>
      _loadSection('ADMIN');

  Future<SocietyAdminAdsData> loadData() async {
    late final List<SocietyAdminAdBanner> admin;
    late final List<SocietyAdminAdBanner> member;
    late final List<SocietyAdminAdBanner> popup;

    await Future.wait<void>([
      _loadSection('ADMIN').then<void>((value) => admin = value),
      _loadSection('MEMBER').then<void>((value) => member = value),
      _loadSection('POPUP').then<void>((value) => popup = value),
    ]);

    return SocietyAdminAdsData(admin: admin, member: member, popup: popup);
  }

  Future<List<SocietyAdminAdBanner>> _loadSection(String section) async {
    final decoded = await _api.get('ads?section=$section');
    if (decoded is! List) {
      throw SocietyAdminApiException(
        'The server returned invalid $section ads data.',
      );
    }

    final banners = <SocietyAdminAdBanner>[];
    for (var index = 0; index < decoded.length; index++) {
      try {
        banners.add(SocietyAdminAdBanner.fromJson(decoded[index]));
      } on FormatException catch (error) {
        throw SocietyAdminApiException(
          'Invalid $section ads response at item ${index + 1}: ${error.message}',
        );
      }
    }
    return List.unmodifiable(banners);
  }
}
