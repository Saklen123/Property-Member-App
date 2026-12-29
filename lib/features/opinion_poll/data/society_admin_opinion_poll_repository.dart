import '../../society_admin/data/society_admin_api.dart';
import '../../../core/widgets/in_app_file_preview.dart';
import 'opinion_poll_models.dart';

class SocietyAdminOpinionPollRepository {
  SocietyAdminOpinionPollRepository({SocietyAdminApi? api})
      : _api = api ?? SocietyAdminApi();

  final SocietyAdminApi _api;

  void close() => _api.close();

  Future<List<SocietyOpinionPoll>> loadPolls() async {
    final decoded = await _api.get('opinion-polls');
    if (decoded is! List) {
      throw const SocietyAdminApiException(
        'The server returned an invalid poll list.',
      );
    }
    try {
      return decoded.map(SocietyOpinionPoll.fromJson).toList(growable: false);
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'The server returned invalid poll data: ${error.message}',
      );
    }
  }

  Future<void> createPoll(Map<String, Object?> body) async {
    await _api.post('opinion-polls', body);
  }

  Future<void> updatePoll(
    String pollId,
    Map<String, Object?> body,
  ) async {
    await _api.patch('opinion-polls/${Uri.encodeComponent(pollId)}', body);
  }

  Future<void> updateStatus(
    String pollId, {
    required String status,
  }) async {
    await _api.patch(
      'opinion-polls/${Uri.encodeComponent(pollId)}/status',
      {'status': status},
    );
  }

  Future<void> deletePoll(String pollId) async {
    await _api.delete('opinion-polls/${Uri.encodeComponent(pollId)}');
  }

  Future<SocietyOpinionPollResponses> loadResponses(
    String pollId, {
    int page = 1,
    int limit = 20,
    String? search,
    String? fromDate,
    String? toDate,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      if (fromDate?.isNotEmpty == true) 'fromDate': fromDate!,
      if (toDate?.isNotEmpty == true) 'toDate': toDate!,
    };
    final path = 'opinion-polls/${Uri.encodeComponent(pollId)}/responses?'
        '${Uri(queryParameters: query).query}';
    try {
      return SocietyOpinionPollResponses.fromJson(await _api.get(path));
    } on FormatException catch (error) {
      throw SocietyAdminApiException(
        'The server returned an invalid poll response report: ${error.message}',
      );
    }
  }

  Future<InAppFilePreviewData> downloadResponsesPdf(
    String pollId, {
    String? search,
    String? fromDate,
    String? toDate,
  }) async {
    final query = <String, String>{
      if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      if (fromDate?.isNotEmpty == true) 'fromDate': fromDate!,
      if (toDate?.isNotEmpty == true) 'toDate': toDate!,
    };
    final suffix = query.isEmpty ? '' : '?${Uri(queryParameters: query).query}';
    final response = await _api.getFile(
      'opinion-polls/${Uri.encodeComponent(pollId)}/responses/pdf$suffix',
      accept: 'application/pdf',
    );
    final bytes = response.bodyBytes;
    if (bytes.length < 4 ||
        bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46) {
      throw const SocietyAdminApiException(
        'The server did not return a valid poll response PDF.',
      );
    }
    return InAppFilePreviewData(
      bytes: bytes,
      fileName: 'poll-$pollId-responses.pdf',
      contentType: 'application/pdf',
    );
  }
}
