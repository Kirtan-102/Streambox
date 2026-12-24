import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/movie.dart';
import 'availability_dot.dart';
import 'poster_image.dart';

/// Poster card. The poster keeps its real 2:3 shape (never stretched or cut).
/// Pass [width] inside horizontal rows; leave it null inside grids.
class MovieCard extends StatelessWidget {
  final Movie movie;
  final bool userIsVip;
  final VoidCallback onTap;
  final double? width;

  const MovieCard({
    super.key,
    required this.movie,
    required this.userIsVip,
    required this.onTap,
    this.width,
  });

  /// Card width grows with the screen (phone -> tablet -> web).
  static double widthFor(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1200) return 190;
    if (w >= 800) return 170;
    return 130;
  }

  static double rowHeightFor(BuildContext context) =>
      widthFor(context) * 1.5 + 46;

  @override
  Widget build(BuildContext context) {
    final locked = movie.isVipRequired && !userIsVip;
    final card = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 2 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PosterImage(url: movie.thumbnailUrl, memCacheWidth: 400),
                Positioned(
                  top: 8,
                  left: 8,
                  child: AvailabilityDot(available: movie.isAvailable),
                ),
                if (movie.isVipRequired)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.vipGold,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(locked ? Icons.lock : Icons.lock_open,
                              size: 12, color: Colors.black),
                          const SizedBox(width: 2),
                          const Text('VIP',
                              style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(movie.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );

    return GestureDetector(
      onTap: onTap,
      child: width == null
          ? card
          : Container(
              width: width,
              margin: const EdgeInsets.only(right: 12),
              child: card,
            ),
    );
  }
}
