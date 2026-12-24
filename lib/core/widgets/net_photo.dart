import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import '../theme/aura.dart';
import '../theme/motion.dart';

/// Wikimedia asks apps to identify themselves; anonymous clients are
/// throttled first.
const photoHeaders = {
  // Add the app's website here once it exists (Wikimedia's UA policy).
  'User-Agent': 'Dawnlit/1.0 (com.zap.dawnlit; study app by ZAP)',
};

/// Photos stay on the phone for 90 days. At most three download at once:
/// Wikimedia answers bursts with "429 Too Many Requests", which used to
/// leave photos blank.
final photoCache = CacheManager(Config(
  'dawnlit_photos',
  stalePeriod: const Duration(days: 90),
  maxNrOfCacheObjects: 800,
  fileService: HttpFileService()..concurrentFetches = 3,
));

/// News pictures have their own, smaller cache, so they never push out study
/// photos.
final newsCache = CacheManager(Config(
  'dawnlit_news',
  stalePeriod: const Duration(days: 7),
  maxNrOfCacheObjects: 150,
  fileService: HttpFileService()..concurrentFetches = 3,
));

/// The screen's width in physical pixels, for pictures that fill it.
int screenPx(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context))
        .round();

/// Off in widget tests, which have no network or disk plugins, unless a test
/// passes its own cache.
@visibleForTesting
bool netPhotoUsesCache =
    kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

/// A network photo that is kept on the phone after the first view and
/// retries on its own when a download fails, instead of staying blank.
class NetPhoto extends StatefulWidget {
  final String url;
  final BoxFit fit;

  /// Decode at this width (physical pixels) to save memory.
  final int? decodeWidth;

  /// Shown while loading. Defaults to a shimmer box.
  final Widget? placeholder;

  /// Shown instead of the usual icon when the photo can't load. It stays up
  /// while retries run, so the page around it doesn't move. A tap retries.
  final Widget? failed;

  /// Where the photo is kept. Defaults to [photoCache].
  final CacheManager? cache;
  const NetPhoto(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.decodeWidth,
    this.placeholder,
    this.failed,
    this.cache,
  });

  @override
  State<NetPhoto> createState() => _NetPhotoState();
}

class _NetPhotoState extends State<NetPhoto> {
  static const _maxAttempts = 6;
  static final _jitter = math.Random();
  int _attempt = 0;
  Timer? _retry;

  CacheManager get _cache => widget.cache ?? photoCache;

  @override
  void didUpdateWidget(NetPhoto old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _retry?.cancel();
      _attempt = 0;
    }
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  void _again() {
    _retry?.cancel();
    CachedNetworkImage.evictFromCache(widget.url, cacheManager: _cache);
    if (mounted) setState(() => _attempt++);
  }

  Widget _failed(BuildContext context) {
    // Back off 1.5, 3, 6, 12, 24 s (plus a little jitter so photos on the
    // same page don't retry together), then wait for a tap.
    if (_attempt < _maxAttempts - 1 && !(_retry?.isActive ?? false)) {
      final ms = 1500 * (1 << _attempt) + _jitter.nextInt(700);
      _retry = Timer(Duration(milliseconds: ms), _again);
    }
    return _retryOnTap(widget.failed ?? _icon(context));
  }

  Widget _retryOnTap(Widget child) => GestureDetector(
      behavior: HitTestBehavior.opaque, onTap: _again, child: child);

  Widget _icon(BuildContext context) {
    final a = context.aura;
    return ColoredBox(
      color: a.bgTint,
      child: Center(
        child: Icon(
          _attempt >= _maxAttempts - 1
              ? CupertinoIcons.arrow_clockwise
              : CupertinoIcons.photo,
          color: a.inkFaint,
          size: 26,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Photos bundled with the app are named 'asset:path'.
    if (widget.url.startsWith('asset:')) {
      return Image.asset(widget.url.substring(6),
          fit: widget.fit, filterQuality: FilterQuality.medium);
    }
    final failed = widget.failed;
    final loading = _attempt > 0 && failed != null
        ? _retryOnTap(failed)
        : widget.placeholder ??
            ColoredBox(color: context.aura.hairline.withValues(alpha: 0.6));
    if (!netPhotoUsesCache) {
      return Image.network(widget.url,
          key: ValueKey(_attempt),
          fit: widget.fit,
          errorBuilder: (_, __, ___) =>
              failed == null ? loading : _retryOnTap(failed));
    }
    return CachedNetworkImage(
      key: ValueKey('${widget.url}#$_attempt'),
      imageUrl: widget.url,
      cacheManager: _cache,
      httpHeaders: photoHeaders,
      fit: widget.fit,
      memCacheWidth: widget.decodeWidth,
      filterQuality: FilterQuality.medium,
      fadeInDuration: AuraMotion.normal,
      fadeOutDuration: AuraMotion.quick,
      placeholder: (_, __) => loading,
      errorWidget: (context, _, __) => _failed(context),
    );
  }
}
