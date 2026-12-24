import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/constants/app_config.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import 'movie_viewmodel.dart';

/// State of the search screen: typed query OR chosen genre.
class SearchViewModel extends ChangeNotifier {
  final MovieViewModel _catalog;
  final TmdbService _tmdb = TmdbService();
  Timer? _debounce;
  bool _disposed = false;
  int _token = 0; // ignores answers of outdated searches
  int _page = 1;

  SearchViewModel(this._catalog);

  String query = '';
  int? genreId;
  List<Movie> results = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  bool canLoadMore = false;
  String? error;

  bool get isIdle => query.trim().length < 2 && genreId == null;

  String get title {
    if (query.trim().length >= 2) return 'Results for "${query.trim()}"';
    if (genreId != null) return genreNames[genreId] ?? 'Movies';
    return 'Recommended for you';
  }

  /// Shown before the user types anything.
  List<Movie> get idleItems {
    final seen = <String>{};
    final out = <Movie>[];
    for (final m in [
      ..._catalog.trending,
      ..._catalog.popular,
      ..._catalog.topRated,
    ]) {
      if (seen.add(m.id)) out.add(m);
    }
    return out;
  }

  List<Movie> get items => isIdle ? idleItems : results;

  void onQueryChanged(String q) {
    query = q;
    _debounce?.cancel();
    if (q.trim().length < 2) {
      if (genreId == null) {
        results = [];
        error = null;
        isLoading = false;
        _token++;
      }
      _notify();
      return;
    }
    genreId = null; // typing replaces the genre filter
    isLoading = true;
    error = null;
    _notify();
    _debounce = Timer(const Duration(milliseconds: 450), () => _fetch(reset: true));
  }

  void selectGenre(int? id) {
    _debounce?.cancel();
    query = '';
    genreId = id;
    if (id == null) {
      results = [];
      error = null;
      isLoading = false;
      _token++;
      _notify();
      return;
    }
    _fetch(reset: true);
  }

  void retry() => _fetch(reset: true);

  void loadMore() {
    if (canLoadMore && !isLoadingMore && !isLoading) _fetch(reset: false);
  }

  Future<void> _fetch({required bool reset}) async {
    final q = query.trim();
    final gid = genreId;
    if (q.length < 2 && gid == null) return;

    final myToken = reset ? ++_token : _token;
    if (reset) {
      _page = 1;
      isLoading = true;
      error = null;
    } else {
      _page++;
      isLoadingMore = true;
    }
    _notify();

    List<Movie> remote = [];
    String? remoteError;
    if (AppConfig.tmdbConfigured) {
      try {
        remote = q.length >= 2
            ? await _tmdb.search(q, page: _page)
            : await _tmdb.fetchByGenre(gid!, page: _page);
      } catch (e) {
        debugPrint('TMDB ERROR: $e');
        remoteError = 'Could not reach TMDB.';
        if (!reset) _page--;
      }
    }
    if (_disposed || myToken != _token) return;

    final withCloud = _catalog.withCloud(remote);
    if (reset) {
      // Your own movies that match come first.
      final needle = q.toLowerCase();
      final local = _catalog.allMovies.where((m) {
        if (q.length >= 2) return m.title.toLowerCase().contains(needle);
        return m.isAvailable && m.genreIds.contains(gid);
      }).toList();
      final ids = local.map((m) => m.id).toSet();
      results = [...local, ...withCloud.where((m) => !ids.contains(m.id))];
      if (results.isEmpty && remoteError != null) error = remoteError;
    } else {
      final ids = results.map((m) => m.id).toSet();
      results = [...results, ...withCloud.where((m) => !ids.contains(m.id))];
    }
    canLoadMore = remote.length >= 10;
    isLoading = false;
    isLoadingMore = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
