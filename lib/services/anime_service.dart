import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../models/anime.dart';
import '../models/anime_page.dart';

/// Anime filters the Home page offers (`filter[status]=...`).
enum AnimeStatus {
  all(null, 'All'),
  current('current', 'Airing'),
  finished('finished', 'Finished'),
  upcoming('upcoming', 'Upcoming');

  final String? apiValue;
  final String label;
  const AnimeStatus(this.apiValue, this.label);
}

/// All anime requests. Uses the shared [ApiClient], no headers here.
class AnimeService {
  AnimeService._();

  /// 20 is the maximum page size Kitsu allows (try 2.4 in kitsu.http).
  static const pageSize = 20;

  /// One page of anime, optionally filtered by text (search) and status.
  static Future<AnimePage> getPage({
    int offset = 0,
    String? search,
    AnimeStatus status = AnimeStatus.all,
  }) {
    final query = <String, dynamic>{
      'page[limit]': pageSize,
      'page[offset]': offset,
      'fields[anime]': Anime.listFields,
      if (search != null && search.trim().isNotEmpty)
        'filter[text]': search.trim(),
      if (status.apiValue != null) 'filter[status]': status.apiValue,
    };
    return _get('/anime', query);
  }

  /// All anime with these ids, in ONE request: `/anime?filter[id]=1,5,11`.
  /// (Only if someone has more than 20 favourites do we follow `links.next`.)
  static Future<List<Anime>> getByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final result = <Anime>[];
    var page = await _get('/anime', {
      'filter[id]': ids.join(','),
      'page[limit]': pageSize,
      'fields[anime]': Anime.listFields,
    });
    result.addAll(page.items);
    while (page.nextUrl != null) {
      page = await _get(page.nextUrl!, null);
      result.addAll(page.items);
    }
    // Keep the order the user added them in.
    result.sort((a, b) => ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
    return result;
  }

  static Future<AnimePage> _get(String path, Map<String, dynamic>? query) async {
    try {
      final response = await ApiClient.dio.get(path, queryParameters: query);
      return AnimePage.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (_) {
      throw const ApiException('Failed to read data from the server.');
    }
  }
}
