/// Central place for every key/URL used by the app.
///
/// SECRETS ARE NOT STORED IN THIS FILE. They are passed when the app starts:
///   flutter run --dart-define-from-file=env.json
/// (copy env.example.json to env.json and fill in your own values;
///  env.json is listed in .gitignore, so it is never committed).
class AppConfig {
  AppConfig._(); // prevents creating an instance

  static const String appName = 'StreamBox';

  // TMDB API key (the short "API Key", not the long Read Access Token)
  static const String tmdbApiKey =
      String.fromEnvironment('TMDB_API_KEY', defaultValue: 'PASTE_KEY_HERE');
  static const String tmdbBaseUrl = 'https://api.tmdb.org/3';
  static const String tmdbImageBaseUrl = 'https://image.tmdb.org/t/p/w500';

  /// True once a real key has been provided.
  static bool get tmdbConfigured =>
      tmdbApiKey.isNotEmpty &&
      tmdbApiKey != 'YOUR_TMDB_API_KEY' &&
      tmdbApiKey != 'PASTE_KEY_HERE';

  // AWS Lambda Function URL that returns a signed video link
  static const String videoApiUrl = String.fromEnvironment('VIDEO_API_URL',
      defaultValue: 'YOUR_LAMBDA_FUNCTION_URL');
}
