/// Where the app's photos and practice questions are served from.
///
/// Photos and practice questions are served from Firebase Hosting (content
/// site `dawnlit-content`, files in firebase_content/public) and stay on the
/// phone after the first view. Override with `--dart-define=CONTENT_BASE=`
/// (empty) to use the questions bundled in the app only.
class ContentConfig {
  static const base = String.fromEnvironment('CONTENT_BASE',
      defaultValue: 'https://dawnlit-content.web.app');
  static bool get online => base.isNotEmpty;

  /// The address of a bundled file such as `assets/people/tapir_gao.jpg`.
  static String imageUrl(String assetPath) =>
      '$base/img/${assetPath.replaceFirst('assets/', '')}';
}
