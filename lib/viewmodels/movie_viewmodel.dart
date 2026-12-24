import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/constants/app_config.dart';
import '../models/movie.dart';
import '../repositories/movie_repository.dart';
import '../services/tmdb_service.dart';

/// Merges your Firestore movies (green light) with TMDB movies (red light)
/// and builds every row of the home screen.
class MovieViewModel extends ChangeNotifier {
  /// Genre rows shown on the home screen, in this order.
  static const List<int> homeGenreIds = [
    28, 35, 16, 878, 27, 18, 53, 10749, 14, 12, 10751, 80, 9648, 99,
  ];

  final MovieRepository _repo;
  final TmdbService _tmdb = TmdbService();
  StreamSubscription<List<Movie>>? _sub;
  bool _disposed = false;
  bool _tmdbBusy = false;

  List<Movie> _raw = []; // straight from Firestore
  List<Movie> _tmdbTrending = [];
  List<Movie> _tmdbPopular = [];
  List<Movie> _tmdbTopRated = [];
  final Map<int, List<Movie>> _tmdbGenre = {};
  final Map<int, Movie> _tmdbById = {};

  List<Movie> movies = []; // your cloud movies (with TMDB posters if known)
  List<Movie> trending = [];
  List<Movie> popular = [];
  List<Movie> topRated = [];
  Map<int, List<Movie>> genreRows = {};

  bool isLoading = true;
  String? error; // Firestore problem
  String? tmdbError; // TMDB problem (the app still works without it)

  MovieViewModel({MovieRepository? repo}) : _repo = repo ?? MovieRepository() {
    load();
  }

  Movie? get featured => movies.isEmpty ? null : movies.first;
  List<Movie> get freeMovies => movies.where((m) => !m.isVipRequired).toList();
  List<Movie> get vipMovies => movies.where((m) => m.isVipRequired).toList();

  /// Every known movie once.
  List<Movie> get allMovies {
    final seen = <String>{};
    final out = <Movie>[];
    final all = [
      ...movies,
      ...trending,
      ...popular,
      ...topRated,
      for (final list in genreRows.values) ...list,
    ];
    for (final m in all) {
      if (seen.add(m.id)) out.add(m);
    }
    return out;
  }

  /// If a TMDB movie is also in your cloud, use the cloud one (green light).
  List<Movie> withCloud(List<Movie> list) {
    final byTmdb = {
      for (final m in movies)
        if (m.tmdbId != null) m.tmdbId!: m
    };
    return list.map((t) => byTmdb[t.tmdbId] ?? t).toList();
  }

  /// Simple genre-based recommendations.
  /// Score = shared genres, plus a small bonus for playable (green) movies.
  List<Movie> recommendationsFor(Movie movie, {int limit = 12}) {
    final candidates = allMovies.where((m) {
      if (m.id == movie.id) return false;
      if (movie.tmdbId != null && m.tmdbId == movie.tmdbId) return false;
      return true;
    }).toList();

    double score(Movie m) {
      final shared = m.genreIds.where(movie.genreIds.contains).length;
      return shared + (m.isAvailable ? 0.5 : 0);
    }

    candidates.sort((a, b) => score(b).compareTo(score(a)));
    return candidates.take(limit).toList();
  }

  /// Starts (or restarts) the Firestore listener. Used by Retry.
  void load() {
    _sub?.cancel();
    isLoading = true;
    error = null;
    _notify();

    _sub = _repo.watchMovies().listen((list) {
      _raw = list;
      isLoading = false;
      _merge();
      _notify();
      _loadTmdb(); // posters and rows arrive a moment later
    }, onError: (_) {
      error = 'Could not load movies. Check your connection.';
      isLoading = false;
      _notify();
    });
  }

  /// Pull-to-refresh: forget TMDB data and download it again.
  Future<void> refreshAll() async {
    _tmdbTrending = [];
    _tmdbPopular = [];
    _tmdbTopRated = [];
    _tmdbGenre.clear();
    tmdbError = null;
    load();
  }

  void retryTmdb() {
    tmdbError = null;
    _notify();
    _loadTmdb();
  }

  Future<List<Movie>> _safe(Future<List<Movie>> Function() f) async {
    try {
      return await f();
    } catch (e) {
      debugPrint('TMDB ERROR: $e');
      return [];
    }
  }

  Future<void> _loadTmdb() async {
    if (!AppConfig.tmdbConfigured || _tmdbBusy) return;
    _tmdbBusy = true;
    try {
      // 1) Trending first (if this fails, TMDB is unreachable)
      if (_tmdbTrending.isEmpty) {
        try {
          _tmdbTrending = await _tmdb.fetchTrending();
          tmdbError = null;
        } catch (e) {
          debugPrint('TMDB ERROR: $e');
          tmdbError =
              'Could not load movies from TMDB. Check your connection or try another network.';
          _notify();
          return;
        }
        _merge();
        _notify();
      }
      if (_disposed) return;

      // 2) Popular and Top Rated
      if (_tmdbPopular.isEmpty) _tmdbPopular = await _safe(_tmdb.fetchPopular);
      if (_tmdbTopRated.isEmpty) {
        _tmdbTopRated = await _safe(_tmdb.fetchTopRated);
      }
      _merge();
      _notify();
      if (_disposed) return;

      // 3) Posters, genres and ratings for your cloud movies
      for (final m in _raw) {
        final id = m.tmdbId;
        if (id != null && !_tmdbById.containsKey(id)) {
          final details = await _tmdb.fetchById(id);
          if (details != null) _tmdbById[id] = details;
        }
      }
      _merge();
      _notify();

      // 4) Genre rows, three at a time, so rows appear one after another
      for (var i = 0; i < homeGenreIds.length; i += 3) {
        if (_disposed) return;
        final batch = homeGenreIds
            .skip(i)
            .take(3)
            .where((id) => !_tmdbGenre.containsKey(id))
            .toList();
        await Future.wait(batch.map((id) async {
          final list = await _safe(() => _tmdb.fetchByGenre(id));
          if (list.isNotEmpty) _tmdbGenre[id] = list;
        }));
        _merge();
        _notify();
      }
    } finally {
      _tmdbBusy = false;
    }
  }

  /// Cloud movie + real TMDB poster, backdrop, genres, rating.
  /// (Your own description and genres win if you set them in Firestore.)
  Movie _enrich(Movie m) {
    final t = m.tmdbId == null ? null : _tmdbById[m.tmdbId];
    if (t == null) return m;
    return m.copyWith(
      thumbnailUrl: t.thumbnailUrl.isNotEmpty ? t.thumbnailUrl : null,
      backdropUrl: m.backdropUrl.isEmpty ? t.backdropUrl : null,
      description: m.description.isEmpty ? t.description : null,
      genreIds: m.genreIds.isEmpty ? t.genreIds : null,
      rating: m.rating == 0 ? t.rating : null,
      year: m.year.isEmpty ? t.year : null,
    );
  }

  void _merge() {
    movies = _raw.map(_enrich).toList();

    if (!AppConfig.tmdbConfigured || _tmdbTrending.isEmpty) {
      trending = movies;
      popular = [];
      topRated = [];
      genreRows = {};
      return;
    }

    final tr = withCloud(_tmdbTrending);
    final cloudFirst = movies.where((m) => !tr.contains(m)).toList();
    trending = [...cloudFirst, ...tr];
    popular = withCloud(_tmdbPopular);
    topRated = withCloud(_tmdbTopRated);

    // Genre rows: your playable movies of that genre come first.
    final rows = <int, List<Movie>>{};
    for (final e in _tmdbGenre.entries) {
      final base = withCloud(e.value);
      final cloud = movies
          .where((m) => m.genreIds.contains(e.key) && !base.contains(m))
          .toList();
      rows[e.key] = [...cloud, ...base];
    }
    genreRows = rows;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
