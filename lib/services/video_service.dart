import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../core/constants/app_config.dart';
import '../models/movie.dart';

/// An error with a message that is safe to show to the user.
class VideoException implements Exception {
  final String message;
  VideoException(this.message);
  @override
  String toString() => message;
}

/// Returns a playable video URL for a movie.
/// With the Lambda URL set: a temporary, private S3 link (checks login + VIP).
/// Without it: a public test video, so the app still works.
class VideoService {
  static const String _testUrl =
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

  bool get _awsReady => AppConfig.videoApiUrl.startsWith('https://');

  Future<String> getVideoUrl(Movie movie) async {
    if (!_awsReady) {
      await Future.delayed(const Duration(milliseconds: 400));
      return _testUrl;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw VideoException('Please log in again.');
    final token = await user.getIdToken();

    http.Response res;
    try {
      res = await http
          .post(
            Uri.parse(AppConfig.videoApiUrl),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'movieId': movie.id}),
          )
          .timeout(const Duration(seconds: 20));
          } catch (e) {
      throw VideoException('Cannot reach the video server: ${e.runtimeType}\n$e');
    }

    if (res.statusCode == 200) {
      final url = jsonDecode(res.body)['url'];
      if (url is String && url.isNotEmpty) return url;
      throw VideoException('The video server sent no link.');
    }

    var message = 'Could not load the video (error ${res.statusCode}).';
    try {
      message = jsonDecode(res.body)['error'] ?? message;
    } catch (_) {}
    throw VideoException(message);
  }
}
