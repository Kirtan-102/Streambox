import '../core/constants/app_config.dart';

/// TMDB genre id -> name (used for genre chips, rows and recommendations).
const Map<int, String> genreNames = {
  28: 'Action',
  12: 'Adventure',
  16: 'Animation',
  35: 'Comedy',
  80: 'Crime',
  99: 'Documentary',
  18: 'Drama',
  10751: 'Family',
  14: 'Fantasy',
  36: 'History',
  27: 'Horror',
  10402: 'Music',
  9648: 'Mystery',
  10749: 'Romance',
  878: 'Sci-Fi',
  53: 'Thriller',
  10752: 'War',
  37: 'Western',
};

const String _tmdbImageHost = 'https://image.tmdb.org/t/p';

/// A movie. It comes either from Firestore (your cloud movies)
/// or from TMDB (browse-only movies with a red light).
class Movie {
  final String id;
  final String title;
  final String description;
  final String thumbnailUrl; // tall poster (2:3)
  final String backdropUrl; // wide image (16:9), may be empty
  final String videoKey; // S3 object key, e.g. movies/sintel.mp4
  final String category;
  final bool isVipRequired;
  final bool isAvailable; // true = green light, false = red light
  final int? tmdbId; // links a Firestore movie to its TMDB entry
  final List<int> genreIds; // used for recommendations and genre rows
  final double rating; // 0 = unknown
  final String year; // '' = unknown

  const Movie({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.videoKey,
    required this.category,
    required this.isVipRequired,
    required this.isAvailable,
    this.backdropUrl = '',
    this.tmdbId,
    this.genreIds = const [],
    this.rating = 0,
    this.year = '',
  });

  /// Wide image if we have one, otherwise the poster.
  String get bannerUrl => backdropUrl.isNotEmpty ? backdropUrl : thumbnailUrl;

  factory Movie.fromMap(String id, Map<String, dynamic> data) {
    final g = data['genreIds'];
    return Movie(
      id: id,
      title: data['title'] ?? 'Untitled',
      description: data['description'] ?? '',
      thumbnailUrl: data['thumbnailUrl'] ?? '',
      backdropUrl: data['backdropUrl'] ?? '',
      videoKey: data['videoKey'] ?? '',
      category: data['category'] ?? 'Movies',
      isVipRequired: data['isVipRequired'] ?? false,
      isAvailable: data['isAvailable'] ?? false,
      tmdbId: (data['tmdbId'] as num?)?.toInt(),
      genreIds: g is List ? g.map((e) => (e as num).toInt()).toList() : const [],
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
      year: (data['year'] ?? '').toString(),
    );
  }

  /// Builds a browse-only movie from a TMDB JSON object.
  /// It is never playable, so it always gets a red light.
  factory Movie.fromTmdb(Map<String, dynamic> json) {
    final poster = json['poster_path'];
    final backdrop = json['backdrop_path'];
    List<int> genres = [];
    if (json['genre_ids'] is List) {
      // from list endpoints (trending, popular, discover, search)
      genres =
          (json['genre_ids'] as List).map((e) => (e as num).toInt()).toList();
    } else if (json['genres'] is List) {
      // from the single-movie endpoint
      genres = (json['genres'] as List)
          .map((g) => ((g as Map)['id'] as num).toInt())
          .toList();
    }
    final date = (json['release_date'] as String?) ?? '';
    return Movie(
      id: 'tmdb_${json['id']}',
      title: json['title'] ?? 'Untitled',
      description: json['overview'] ?? '',
      thumbnailUrl: poster == null ? '' : '${AppConfig.tmdbImageBaseUrl}$poster',
      backdropUrl: backdrop == null ? '' : '$_tmdbImageHost/w780$backdrop',
      videoKey: '',
      category: 'TMDB',
      isVipRequired: false,
      isAvailable: false,
      tmdbId: (json['id'] as num?)?.toInt(),
      genreIds: genres,
      rating: (json['vote_average'] as num?)?.toDouble() ?? 0,
      year: date.length >= 4 ? date.substring(0, 4) : '',
    );
  }

  Movie copyWith({
    String? thumbnailUrl,
    String? backdropUrl,
    String? description,
    List<int>? genreIds,
    double? rating,
    String? year,
  }) {
    return Movie(
      id: id,
      title: title,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      backdropUrl: backdropUrl ?? this.backdropUrl,
      videoKey: videoKey,
      category: category,
      isVipRequired: isVipRequired,
      isAvailable: isAvailable,
      tmdbId: tmdbId,
      genreIds: genreIds ?? this.genreIds,
      rating: rating ?? this.rating,
      year: year ?? this.year,
    );
  }
}
