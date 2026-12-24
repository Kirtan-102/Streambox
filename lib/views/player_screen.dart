import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../core/theme/app_theme.dart';
import '../models/movie.dart';
import '../services/video_service.dart';

class PlayerScreen extends StatefulWidget {
  final Movie movie;
  const PlayerScreen({super.key, required this.movie});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _video;
  ChewieController? _chewie;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Clean up an earlier attempt (used by the Retry button).
    _chewie?.dispose();
    _video?.dispose();
    _chewie = null;
    _video = null;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Asks the Lambda for a temporary link (checks login and VIP).
      final url = await VideoService().getVideoUrl(widget.movie);
            debugPrint('VIDEO URL: $url');
      final video = VideoPlayerController.networkUrl(Uri.parse(url));
      _video = video;
      await video.initialize();

      _chewie = ChewieController(
        videoPlayerController: video,
        autoPlay: true,
        aspectRatio: video.value.aspectRatio,
        errorBuilder: (_, msg) => Center(
            child: Text('Playback error: $msg', textAlign: TextAlign.center)),
      );
    } on VideoException catch (e) {
      _error = e.message;
        } catch (e) {
      debugPrint('VIDEO ERROR: $e');
      _error = 'Could not play this video.\n$e';
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    // Release player resources when leaving the screen.
    _chewie?.dispose();
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.movie.title)),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator(color: AppTheme.accent)
            : _error != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 160,
                          child: ElevatedButton(
                              onPressed: _init, child: const Text('Retry')),
                        ),
                      ],
                    ),
                  )
                : Chewie(controller: _chewie!),
      ),
    );
  }
}