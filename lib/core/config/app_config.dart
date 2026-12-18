class AppConfig {
  static const String pocketbaseUrl =
      'https://pb-surprise-me.thedeadmaskedcompany.com';

  static const String shareBaseUrl = 'https://jouby.github.io/surprise_me/join';

  /// DSN du projet Sentry `the-dead-masked-company/surprise-me`.
  /// Surchargeable avec --dart-define=SENTRY_DSN=...
  static const String sentryDsn = String.fromEnvironment(
    'SENTRY_DSN',
    defaultValue: 'https://39bed07a65b8f71d1e15985437f10538@o4504282331152384.ingest.us.sentry.io/4512624764846081',
  );

  static String shareUrl(String code) => '$shareBaseUrl/$code';
}
