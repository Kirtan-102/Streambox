import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/app_config.dart';
import '../models/movie.dart';

/// Talks to the TMDB API. Needs only the API key in app_config.dart.
class TmdbService {
  Future<Map<String, dynamic>> _get(String path,
      [Map<String, String> params = const {}]) async {
    final uri = Uri.parse('${AppConfig.tmdbBaseUrl}$path').replace(
      queryParameters: {
        'api_key': AppConfig.tmdbApiKey,
        'language': 'en-US',
        ...params,
      },
    );
    // Try twice: the first request can be slow on some networks.
    for (var attempt = 1; attempt <= 2; attempt++) {
      try {
        final res = await http.get(uri).timeout(const Duration(seconds: 20));
        if (res.statusCode != 200) {
          throw Exception('TMDB error ${res.statusCode}');
        }
        return jsonDecode(res.body) as Map<String, dynamic>;
      } catch (e) {
        if (attempt == 2) rethrow;
        await Future.delayed(const Duration(milliseconds: 600));
      }
    }
    throw Exception('TMDB request failed');
  }

  Future<List<Movie>> _list(String path,
      [Map<String, String> params = const {}]) async {
    final data = await _get(path, params);
    final results = data['results'] as List;
    return results
        .map((m) => Movie.fromTmdb(m as Map<String, dynamic>))
        .where((m) => m.thumbnailUrl.isNotEmpty) // skip movies without poster
        .toList();
  }

  Future<List<Movie>> fetchTrending() => _list('/trending/movie/week');
  Future<List<Movie>> fetchPopular() => _list('/movie/popular');
  Future<List<Movie>> fetchTopRated() => _list('/movie/top_rated');

  /// Popular movies of one genre (genre ids are in genreNames).
  Future<List<Movie>> fetchByGenre(int genreId, {int page = 1}) =>
      _list('/discover/movie', {
        'with_genres': '$genreId',
        'sort_by': 'popularity.desc',
        'vote_count.gte': '200',
        'include_adult': 'false',
        'page': '$page',
      });

  Future<List<Movie>> search(String query, {int page = 1}) =>
      _list('/search/movie', {
        'query': query,
        'include_adult': 'false',
        'page': '$page',
      });

  /// One movie by its TMDB id (used to get posters for your cloud movies).
  Future<Movie?> fetchById(int id) async {
    try {
      return Movie.fromTmdb(await _get('/movie/$id'));
    } catch (_) {
      return null;
    }
  }
}
