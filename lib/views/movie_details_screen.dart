import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/movie.dart';
import '../viewmodels/movie_viewmodel.dart';
import '../viewmodels/user_viewmodel.dart';
import '../widgets/availability_dot.dart';
import '../widgets/movie_card.dart';
import '../widgets/poster_image.dart';
import 'home_screen.dart';

/// Netflix-style details page.
/// Phone: full poster on top, info below.
/// Wide screen (web/tablet): wide backdrop with the info on top of it.
class MovieDetailsScreen extends StatelessWidget {
  final Movie movie;
  const MovieDetailsScreen({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    final userVm = context.watch<UserViewModel>();
    final movieVm = context.watch<MovieViewModel>();
    final locked = movie.isVipRequired && !userVm.isVip;
    final recs = movieVm.recommendationsFor(movie);
    final hasGenreMatch =
        recs.any((m) => m.genreIds.any(movie.genreIds.contains));
    final cardWidth = MovieCard.widthFor(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(6),
          child: CircleAvatar(
            backgroundColor: Colors.black54,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
      body: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 800;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              wide
                  ? _wideHero(context, c.maxWidth, locked)
                  : _narrowHero(context, c.maxWidth, locked),
              if (recs.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
                  child: Text(
                      hasGenreMatch ? 'More like this' : 'You may also like',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  height: MovieCard.rowHeightFor(context),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 16),
                    itemCount: recs.length,
                    itemBuilder: (_, i) => MovieCard(
                      movie: recs[i],
                      width: cardWidth,
                      userIsVip: userVm.isVip,
                      onTap: () => HomeScreen.openDetails(context, recs[i]),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 32),
            ],
          ),
        );
      }),
    );
  }

  /// Phone layout: whole poster on top (fades into the page), info below.
  Widget _narrowHero(BuildContext context, double width, bool locked) {
    final height = (width * 1.25).clamp(380.0, 560.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PosterImage(
                  url: movie.thumbnailUrl, alignment: Alignment.topCenter),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x000B0B10), AppTheme.background],
                    stops: [0.55, 1.0],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _info(context, locked, false),
        ),
      ],
    );
  }

  /// Wide layout: backdrop picture, info on the left side of it.
  Widget _wideHero(BuildContext context, double width, bool locked) {
    final height = (width * 0.5).clamp(440.0, 640.0).toDouble();
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PosterImage(url: movie.bannerUrl, alignment: Alignment.topCenter),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xEE0B0B10), Color(0x000B0B10)],
                stops: [0.0, 0.7],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x000B0B10), AppTheme.background],
                stops: [0.65, 1.0],
              ),
            ),
          ),
          Positioned(
            left: 48,
            bottom: 40,
            width: 640,
            child: _info(context, locked, true),
          ),
        ],
      ),
    );
  }

  /// Title, rating, light, genres, Play button and description.
  Widget _info(BuildContext context, bool locked, bool wide) {
    String buttonText = 'Play';
    IconData buttonIcon = Icons.play_arrow;
    if (!movie.isAvailable) {
      buttonText = 'Not available';
      buttonIcon = Icons.block;
    } else if (locked) {
      buttonText = 'Unlock with VIP';
      buttonIcon = Icons.lock;
    }

    final genres = movie.genreIds
        .map((id) => genreNames[id])
        .whereType<String>()
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(movie.title,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (movie.rating > 0)
              Text('★ ${movie.rating.toStringAsFixed(1)}',
                  style: const TextStyle(
                      color: AppTheme.vipGold, fontWeight: FontWeight.bold)),
            if (movie.year.isNotEmpty)
              Text(movie.year, style: const TextStyle(color: Colors.white70)),
            Row(mainAxisSize: MainAxisSize.min, children: [
              AvailabilityDot(available: movie.isAvailable),
              const SizedBox(width: 8),
              Text(
                movie.isAvailable
                    ? 'Available to watch'
                    : 'Not available to stream',
                style: const TextStyle(color: Colors.white70),
              ),
            ]),
            if (movie.isVipRequired)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.vipGold,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  locked ? 'VIP only' : 'VIP unlocked',
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 12,
                      fontWeight: FontWeight.bold),
                ),
              )
            else if (movie.isAvailable)
              const Text('Free', style: TextStyle(color: Colors.white70)),
          ],
        ),
        if (genres.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(genres.join('  •  '),
              style: const TextStyle(color: Colors.white54)),
        ],
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: wide ? 280 : double.infinity),
          child: ElevatedButton.icon(
            onPressed: () => HomeScreen.onMovieTap(context, movie),
            icon: Icon(buttonIcon),
            label: Text(buttonText),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          movie.description.isEmpty
              ? 'No description available.'
              : movie.description,
          maxLines: wide ? 5 : null,
          overflow: wide ? TextOverflow.ellipsis : null,
          style: const TextStyle(
              fontSize: 15, height: 1.5, color: Colors.white70),
        ),
      ],
    );
  }
}
