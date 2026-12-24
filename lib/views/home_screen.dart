import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/movie.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/movie_viewmodel.dart';
import '../viewmodels/user_viewmodel.dart';
import '../widgets/availability_dot.dart';
import '../widgets/movie_card.dart';
import '../widgets/poster_image.dart';
import 'movie_details_screen.dart';
import 'player_screen.dart';
import 'qr_scanner_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Opens the details page. Pages opened with Navigator sit outside the
  /// providers, so we pass both view models along explicitly.
  static void openDetails(BuildContext context, Movie movie) {
    final userVm = context.read<UserViewModel>();
    final movieVm = context.read<MovieViewModel>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: userVm),
            ChangeNotifierProvider.value(value: movieVm),
          ],
          child: MovieDetailsScreen(movie: movie),
        ),
      ),
    );
  }

  static void openSearch(BuildContext context) {
    final userVm = context.read<UserViewModel>();
    final movieVm = context.read<MovieViewModel>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: userVm),
            ChangeNotifierProvider.value(value: movieVm),
          ],
          child: const SearchScreen(),
        ),
      ),
    );
  }

  /// Decides what happens when Play is pressed.
  static Future<void> onMovieTap(BuildContext context, Movie movie) async {
    final userVm = context.read<UserViewModel>();

    // 1) Red light: not in our cloud.
    if (!movie.isAvailable) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Not available'),
          content: Text('"${movie.title}" is not available to watch yet.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'))
          ],
        ),
      );
      return;
    }

    // 2) VIP movie and user is not VIP: create request, open QR scanner.
    if (movie.isVipRequired && !userVm.isVip) {
      if (userVm.user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Loading your profile, try again.')));
        return;
      }
      final go = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('VIP required'),
          content: const Text(
              'This movie is for VIP members. Continue to payment? '
              'An admin will unlock it after verifying your payment.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continue')),
          ],
        ),
      );
      if (go != true || !context.mounted) return;

      final saved = await userVm.requestVip();
      if (!context.mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(userVm.error ?? 'Could not create request.')));
        return;
      }
      // Coming back from here does NOT grant VIP.
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const QrScannerScreen()));
      return;
    }

    // 3) Free movie, or VIP user: play.
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => PlayerScreen(movie: movie)));
  }

  @override
  Widget build(BuildContext context) {
    final movieVm = context.watch<MovieViewModel>();
    final userVm = context.watch<UserViewModel>();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => movieVm.refreshAll(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: AppTheme.background,
              title: const Text('STREAMBOX',
                  style: TextStyle(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3)),
              actions: [
                IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.search),
                  onPressed: () => openSearch(context),
                ),
                if (userVm.isVip)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Chip(
                      label: Text('VIP',
                          style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold)),
                      backgroundColor: AppTheme.vipGold,
                    ),
                  ),
                IconButton(
                  tooltip: 'Logout',
                  icon: const Icon(Icons.logout),
                  onPressed: () => context.read<AuthViewModel>().logout(),
                ),
              ],
            ),
            if (userVm.paymentPending && !userVm.isVip)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.vipGold),
                  ),
                  child: const Text(
                      'VIP request pending. Waiting for admin approval.',
                      style: TextStyle(color: AppTheme.vipGold)),
                ),
              ),
            if (movieVm.tmdbError != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(movieVm.tmdbError!,
                            style: const TextStyle(
                                color: Colors.amber, fontSize: 12)),
                      ),
                      TextButton(
                          onPressed: movieVm.retryTmdb,
                          child: const Text('Retry')),
                    ],
                  ),
                ),
              ),
            ..._buildBody(context, movieVm, userVm),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 32),
                child: Text(
                  'This product uses the TMDB API but is not endorsed or '
                  'certified by TMDB.\nSample films by the Blender Foundation (CC BY).',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody(
      BuildContext context, MovieViewModel vm, UserViewModel userVm) {
    // Loading state
    if (vm.isLoading) {
      return [
        const SliverFillRemaining(
          child: Center(
              child: CircularProgressIndicator(color: AppTheme.accent)),
        )
      ];
    }
    // Error state with retry
    if (vm.error != null) {
      return [
        SliverFillRemaining(
          child: _MessageWithRetry(message: vm.error!, onRetry: vm.load),
        )
      ];
    }
    // Empty state with retry
    if (vm.movies.isEmpty) {
      return [
        SliverFillRemaining(
          child: _MessageWithRetry(
              message: 'No movies yet. Add documents in Firestore.',
              onRetry: vm.load),
        )
      ];
    }

    // Rows in display order (a Map keeps the order we insert).
    final rows = <String, List<Movie>>{
      'Trending': vm.trending,
      'Free to watch': vm.freeMovies,
      'VIP': vm.vipMovies,
      'Popular': vm.popular,
      'Top Rated': vm.topRated,
      for (final id in MovieViewModel.homeGenreIds)
        if (vm.genreRows[id] != null) genreNames[id] ?? 'Movies': vm.genreRows[id]!,
    };

    return [
      SliverToBoxAdapter(
          child: _FeaturedBanner(
        movie: vm.featured!,
        onPlay: () => onMovieTap(context, vm.featured!),
        onInfo: () => openDetails(context, vm.featured!),
      )),
      ...rows.entries.map((e) => _row(context, e.key, e.value, userVm)),
    ];
  }

  Widget _row(BuildContext context, String title, List<Movie> list,
      UserViewModel userVm) {
    if (list.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    final cardWidth = MovieCard.widthFor(context);
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          SizedBox(
            height: MovieCard.rowHeightFor(context),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16),
              itemCount: list.length,
              itemBuilder: (_, i) => MovieCard(
                movie: list[i],
                width: cardWidth,
                userIsVip: userVm.isVip,
                // Tapping a poster opens the details page (not the video)
                onTap: () => openDetails(context, list[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Big banner. Phone: tall poster. Wide screen (web/tablet): wide backdrop.
class _FeaturedBanner extends StatelessWidget {
  final Movie movie;
  final VoidCallback onPlay;
  final VoidCallback onInfo;
  const _FeaturedBanner(
      {required this.movie, required this.onPlay, required this.onInfo});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 800;
      final height = wide
          ? (c.maxWidth * 0.45).clamp(360.0, 560.0).toDouble()
          : (c.maxWidth * 1.2).clamp(380.0, 520.0).toDouble();
      final pad = wide ? 32.0 : 16.0;

      return SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PosterImage(
              url: wide ? movie.bannerUrl : movie.thumbnailUrl,
              alignment: Alignment.topCenter,
            ),
            if (wide)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xDD0B0B10), Color(0x000B0B10)],
                    stops: [0.0, 0.65],
                  ),
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x000B0B10), AppTheme.background],
                  stops: [0.45, 1.0],
                ),
              ),
            ),
            Positioned(
              left: pad,
              bottom: pad,
              right: wide ? null : pad,
              width: wide ? 560 : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    AvailabilityDot(available: movie.isAvailable),
                    const SizedBox(width: 8),
                    Text(movie.isVipRequired ? 'VIP' : 'Free',
                        style: const TextStyle(color: Colors.white70)),
                  ]),
                  const SizedBox(height: 6),
                  Text(movie.title,
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(movie.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onPlay,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Play'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onInfo,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white24),
                          icon: const Icon(Icons.info_outline),
                          label: const Text('More Info'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _MessageWithRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _MessageWithRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: ElevatedButton(
                  onPressed: onRetry, child: const Text('Retry')),
            ),
          ],
        ),
      ),
    );
  }
}
