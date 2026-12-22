import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';

/// Default fallback image URL when no image is provided or path is empty.
const String kDefaultFallbackImageUrl =
    'https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=1200';

const String kDefaultAvatarBoyfriendUrl =
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=300';

const String kDefaultAvatarGirlfriendUrl =
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=300';

const int _maxFileExistsCacheSize = 200;
final Map<String, bool> _localFileExistsCache = {};

bool _isNetworkOrBackendRelativePath(String value) {
  return value.startsWith('http://') ||
      value.startsWith('https://') ||
      value.startsWith('/uploads/') ||
      value.startsWith('uploads/') ||
      value.startsWith('/avatars/') ||
      value.startsWith('avatars/') ||
      value.startsWith('/covers/') ||
      value.startsWith('covers/') ||
      value.startsWith('/audio/') ||
      value.startsWith('audio/') ||
      value.startsWith('/static/') ||
      value.startsWith('static/');
}

bool _cachedLocalFileExists(String path) {
  if (_isNetworkOrBackendRelativePath(path)) return false;
  final cached = _localFileExistsCache[path];
  if (cached != null) return cached;
  bool exists = false;
  try {
    exists = File(path).existsSync();
  } catch (_) {}
  if (_localFileExistsCache.length >= _maxFileExistsCacheSize) {
    _localFileExistsCache.clear();
  }
  _localFileExistsCache[path] = exists;
  return exists;
}

/// Checks if a string looks like a local device filesystem path rather than a server URL.
bool _isLocalFileSystemPath(String path) {
  if (path.startsWith('file://')) return true;
  return path.startsWith('/') &&
      (path.startsWith('/data/') ||
          path.startsWith('/var/') ||
          path.startsWith('/private/') ||
          path.startsWith('/storage/') ||
          path.startsWith('/Users/') ||
          path.startsWith('/home/') ||
          path.startsWith('/tmp/') ||
          path.contains('/cache/') ||
          path.contains('/app_flutter/') ||
          path.contains('image_picker') ||
          path.contains('image_cropper'));
}

/// Resolves an image path (relative or absolute) into a valid absolute URL or local file path.
///
/// - If [path] is null or blank, returns [defaultFallbackUrl].
/// - If [path] is already an HTTP or HTTPS URL, validates scheme & host and returns it trimmed.
/// - If [path] starts with 'file:///uploads/' or 'file://uploads/', strips 'file://' and prepends [ApiEndpoints.baseUrl].
/// - If [path] points to an existing file on the local filesystem, returns the clean file path.
/// - If [path] points to a NON-EXISTENT local filesystem file, returns [defaultFallbackUrl] (never prepends baseUrl).
/// - If [path] is a relative path (e.g., '/uploads/avatars/...' or 'uploads/avatars/...'), prepends [ApiEndpoints.baseUrl].
String getImageUrl(
  String? path, {
  String defaultFallbackUrl = kDefaultFallbackImageUrl,
}) {
  if (path == null) {
    return defaultFallbackUrl;
  }

  final trimmed = path.trim();
  if (trimmed.isEmpty) {
    return defaultFallbackUrl;
  }

  // Already an absolute HTTP or HTTPS URL
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      return trimmed;
    }
    return defaultFallbackUrl;
  }

  // Handle 'file:///uploads/' or 'file://uploads/' caused by Uri.base.resolve on relative paths
  if (trimmed.startsWith('file:///uploads/')) {
    final sub = trimmed.substring('file://'.length);
    return _prependBaseUrl(sub);
  }
  if (trimmed.startsWith('file://uploads/')) {
    final sub = trimmed.substring('file://'.length);
    return _prependBaseUrl(sub);
  }

  // Skip filesystem checks for known backend relative paths
  if (_isNetworkOrBackendRelativePath(trimmed)) {
    return _prependBaseUrl(trimmed);
  }

  // Check if it's an existing local file on the device (cached)
  String localCandidate = trimmed;
  if (localCandidate.startsWith('file://')) {
    localCandidate = localCandidate.replaceFirst('file://', '');
  }

  if (_cachedLocalFileExists(localCandidate)) {
    return localCandidate;
  }

  // If candidate was a device filesystem path that DOES NOT exist locally:
  // Fall back to default placeholder so we never create bogus URLs like https://host/data/user/0/...
  if (_isLocalFileSystemPath(trimmed) || _isLocalFileSystemPath(localCandidate)) {
    return defaultFallbackUrl;
  }

  // Generic relative path on backend
  if (trimmed.startsWith('/')) {
    return _prependBaseUrl(trimmed);
  }

  return defaultFallbackUrl;
}

/// Helper to safely prepend [ApiEndpoints.baseUrl] without double slashes.
String _prependBaseUrl(String relativePath) {
  final base = ApiEndpoints.baseUrl.endsWith('/')
      ? ApiEndpoints.baseUrl.substring(0, ApiEndpoints.baseUrl.length - 1)
      : ApiEndpoints.baseUrl;
  final path = relativePath.startsWith('/') ? relativePath : '/$relativePath';
  return '$base$path';
}

/// Resolves an audio path (relative or absolute) into a valid absolute URL or local file path.
String? getAudioUrl(String? path) {
  if (path == null) return null;
  final trimmed = path.trim();
  if (trimmed.isEmpty) return null;

  // 1. Already an absolute HTTP or HTTPS URL
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      return trimmed;
    }
    return null;
  }

  // 2. Handle 'file:///uploads/' or 'file://uploads/'
  if (trimmed.startsWith('file:///uploads/')) {
    final sub = trimmed.substring('file://'.length);
    return _prependBaseUrl(sub);
  }
  if (trimmed.startsWith('file://uploads/')) {
    final sub = trimmed.substring('file://'.length);
    return _prependBaseUrl(sub);
  }

  // 3. Skip filesystem checks for backend relative paths
  if (_isNetworkOrBackendRelativePath(trimmed)) {
    return _prependBaseUrl(trimmed);
  }

  // 4. Genuine local file on the device (cached)
  String localCandidate = trimmed;
  if (localCandidate.startsWith('file://')) {
    localCandidate = localCandidate.replaceFirst('file://', '');
  }
  if (_cachedLocalFileExists(localCandidate)) {
    return localCandidate;
  }

  if (_isLocalFileSystemPath(trimmed) || _isLocalFileSystemPath(localCandidate)) {
    return null;
  }

  // 5. Generic relative backend path
  if (trimmed.startsWith('/')) {
    return _prependBaseUrl(trimmed);
  }

  return null;
}

/// Returns a suitable [ImageProvider] for a given [path].
///
/// Seamlessly handles:
/// - null or empty paths -> [CachedNetworkImageProvider] with fallback URL
/// - local file paths / URIs -> [FileImage] if file exists
/// - remote URLs -> [CachedNetworkImageProvider] with disk and memory cache
/// - relative backend paths (e.g., '/uploads/avatars/...') -> resolved [CachedNetworkImageProvider]
ImageProvider getCustomImageProvider(
  String? path, {
  String defaultFallbackUrl = kDefaultFallbackImageUrl,
  int? maxWidth,
  int? maxHeight,
}) {
  if (path == null || path.trim().isEmpty) {
    return CachedNetworkImageProvider(
      defaultFallbackUrl,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
  }

  final trimmed = path.trim();

  // If it's a genuine local file that exists (never stat network/backend paths), use FileImage
  if (!_isNetworkOrBackendRelativePath(trimmed)) {
    String localCandidate = trimmed;
    if (localCandidate.startsWith('file://') &&
        !localCandidate.startsWith('file:///uploads') &&
        !localCandidate.startsWith('file://uploads')) {
      localCandidate = localCandidate.replaceFirst('file://', '');
    }
    if (_cachedLocalFileExists(localCandidate)) {
      return ResizeImage.resizeIfNeeded(
        maxWidth,
        maxHeight,
        FileImage(File(localCandidate)),
      );
    }

    if (_isLocalFileSystemPath(trimmed) || _isLocalFileSystemPath(localCandidate)) {
      return CachedNetworkImageProvider(
        defaultFallbackUrl,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
    }
  }

  // Resolve to absolute URL or local path
  final resolved = getImageUrl(trimmed, defaultFallbackUrl: defaultFallbackUrl);

  if (resolved.startsWith('http://') || resolved.startsWith('https://')) {
    final uri = Uri.tryParse(resolved);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      return CachedNetworkImageProvider(
        resolved,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        errorListener: (err) {
          debugPrint('[ImageProvider] Failed to load image from $resolved: $err');
        },
      );
    }
  }

  // Check if resolved string is an existing cached local file
  if (_cachedLocalFileExists(resolved)) {
    return ResizeImage.resizeIfNeeded(
      maxWidth,
      maxHeight,
      FileImage(File(resolved)),
    );
  }

  // Fallback to default
  return CachedNetworkImageProvider(
    defaultFallbackUrl,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
  );
}

/// Reusable safe image widget that uses [CachedNetworkImage] for network URLs
/// and [FileImage] for local files, with reliable placeholders and error fallbacks
/// so images NEVER disappear during state rebuilds or network hiccups.
class SafeCoupleImage extends StatelessWidget {
  final String? imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String fallbackUrl;
  final Widget? placeholder;
  final Widget? errorWidget;
  final int? memCacheWidth;
  final int? memCacheHeight;

  const SafeCoupleImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackUrl = kDefaultFallbackImageUrl,
    this.placeholder,
    this.errorWidget,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  int? _resolveCacheDimension(int? explicit, double? logicalSize, double dpr) {
    if (explicit != null && explicit > 0) return explicit;
    if (logicalSize != null && logicalSize.isFinite && logicalSize > 0) {
      return (logicalSize * dpr).round().clamp(1, 2048);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = getImageUrl(imagePath, defaultFallbackUrl: fallbackUrl);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheW = _resolveCacheDimension(memCacheWidth, width, dpr);
    final cacheH = _resolveCacheDimension(memCacheHeight, height, dpr);

    // If local file exists (cached lookup, skipped for network/backend paths), show resized FileImage
    if (!_isNetworkOrBackendRelativePath(resolvedUrl) &&
        _cachedLocalFileExists(resolvedUrl)) {
      return Image.file(
        File(resolvedUrl),
        width: width,
        height: height,
        cacheWidth: cacheW,
        cacheHeight: cacheH,
        fit: fit,
        errorBuilder: (ctx, err, stack) =>
            _buildFallbackNetwork(context, fallbackUrl, cacheW, cacheH),
      );
    }

    return _buildCachedNetwork(resolvedUrl, cacheW, cacheH);
  }

  Widget _buildCachedNetwork(String url, int? cacheW, int? cacheH) {
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      memCacheWidth: cacheW,
      memCacheHeight: cacheH,
      fit: fit,
      placeholder: (context, url) =>
          placeholder ??
          Container(
            width: width,
            height: height,
            color: Colors.grey.withValues(alpha: 0.15),
          ),
      errorWidget: (context, url, error) {
        if (url != fallbackUrl) {
          return _buildFallbackNetwork(context, fallbackUrl, cacheW, cacheH);
        }
        return errorWidget ??
            Container(
              width: width,
              height: height,
              color: Colors.grey.withValues(alpha: 0.2),
              child: const Icon(Icons.broken_image_rounded, color: Colors.grey),
            );
      },
    );
  }

  Widget _buildFallbackNetwork(
    BuildContext context,
    String fallback,
    int? cacheW,
    int? cacheH,
  ) {
    return CachedNetworkImage(
      imageUrl: fallback,
      width: width,
      height: height,
      memCacheWidth: cacheW,
      memCacheHeight: cacheH,
      fit: fit,
      placeholder: (context, url) => Container(
        width: width,
        height: height,
        color: Colors.grey.withValues(alpha: 0.15),
      ),
      errorWidget: (context, url, err) =>
          errorWidget ??
          Container(
            width: width,
            height: height,
            color: Colors.grey.withValues(alpha: 0.2),
            child: const Icon(Icons.favorite_rounded, color: Colors.pinkAccent),
          ),
    );
  }
}
