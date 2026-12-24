import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Network image that fills its parent, fades in, and RETRIES by itself
/// when the download fails (slow network, temporary block). This is what
/// stops posters from staying blank.
class PosterImage extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final Alignment alignment;
  final int? memCacheWidth;

  const PosterImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.memCacheWidth,
  });

  @override
  State<PosterImage> createState() => _PosterImageState();
}

class _PosterImageState extends State<PosterImage> {
  static const int _maxRetries = 5;
  int _attempt = 0;
  bool _retryScheduled = false;

  @override
  void didUpdateWidget(covariant PosterImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _attempt = 0;
      _retryScheduled = false;
    }
  }

  void _scheduleRetry() {
    if (_retryScheduled || _attempt >= _maxRetries) return;
    _retryScheduled = true;
    final seconds = 2 * (_attempt + 1);
    Future.delayed(Duration(seconds: seconds > 10 ? 10 : seconds), () {
      if (!mounted) return;
      setState(() {
        _attempt++;
        _retryScheduled = false;
      });
    });
  }

  Widget _box({bool loading = false}) {
    return Container(
      color: AppTheme.surface,
      alignment: Alignment.center,
      child: loading
          ? null
          : const Icon(Icons.movie_outlined, color: Colors.white24, size: 32),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.url.isEmpty) return _box();
    return CachedNetworkImage(
      // A new key forces a fresh download on every retry.
      key: ValueKey('${widget.url}#$_attempt'),
      imageUrl: widget.url,
      fit: widget.fit,
      alignment: widget.alignment,
      width: double.infinity,
      height: double.infinity,
      memCacheWidth: widget.memCacheWidth,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, _) => _box(loading: true),
      errorWidget: (_, _, _) {
        _scheduleRetry();
        return _box();
      },
    );
  }
}
