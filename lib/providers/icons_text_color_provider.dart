import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class IconsTextColorProvider with ChangeNotifier {
  // 0 = black, 1 = white

  final Map<String, int> colorCache = {};

  Future<void> saveColorToCache(String key, int color) async {
    colorCache[key] = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, color);
  }

  Future<void> loadAllCachedColors() async {
    final prefs = await SharedPreferences.getInstance();
    final allKeys = prefs.getKeys();
    colorCache.clear();
    if (allKeys.isNotEmpty) {
      for (final key in allKeys) {
        if (prefs.get(key) is! int) continue;
        final color = prefs.getInt(key);
        if (color != null) {
          colorCache[key] = color;
        }
      }
    }
  }

  Future<Color> getIconTextColor({
    required String key,
    required String? url,
  }) async {
    if (colorCache.containsKey(key)) {
      return colorCache[key] == 1 ? Colors.white : Colors.black;
    } else {
      return await getTextColor(key: key, url: url);
    }
  }

  Future<Color> getTextColor({
    required String key,
    required String? url,
  }) async {
    if (url == null) return Colors.white;

    final ImageProvider provider = CachedNetworkImageProvider(
      url,
      cacheKey: key,
    );
    final Completer<ui.Image> completer = Completer<ui.Image>();
    final ImageStream stream = provider.resolve(
      const ImageConfiguration(size: Size(32, 32)),
    );

    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        completer.complete(info.image);
        stream.removeListener(listener);
      },
      onError: (Object error, StackTrace? stackTrace) {
        if (!completer.isCompleted) completer.completeError(error, stackTrace);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);

    final ui.Image image = await completer.future;
    final ByteData? byteData = await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    image.dispose();

    if (byteData == null) return Colors.white;

    final Uint8List pixels = byteData.buffer.asUint8List();
    double totalLuminance = 0;
    int pixelCount = 0;

    // Sample every 4th pixel for speed (each pixel is 4 bytes: R, G, B, A)
    for (int i = 0; i < pixels.length; i += 16) {
      final int alpha = pixels[i + 3];
      if (alpha < 128) continue; // Ignore transparent background pixels

      final Color color = Color.fromARGB(
        alpha,
        pixels[i],
        pixels[i + 1],
        pixels[i + 2],
      );
      totalLuminance += color.computeLuminance();
      pixelCount++;
    }

    final double avgLuminance = pixelCount > 0
        ? totalLuminance / pixelCount
        : 0;

    if (avgLuminance > 0.5) {
      saveColorToCache(key, 0);
      return Colors.black;
    } else {
      saveColorToCache(key, 1);
      return Colors.white;
    }
  }
}
