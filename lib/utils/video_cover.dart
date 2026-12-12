import 'dart:io';

import 'package:flutter/services.dart';

/// First clear frame of a video, used as its cover photo.
///
/// Made by the phone once per video and kept in the cache folder. Null where
/// that is not possible (only Android supports it).
class VideoCover {
  VideoCover._();

  static const MethodChannel _channel = MethodChannel('shiv_physio/video');
  static final Map<String, Future<File?>> _covers = {};

  /// [source] is a web address or the path of a file on the phone.
  static Future<File?> of(String source) {
    if (!Platform.isAndroid || source.isEmpty) return Future.value();
    return _covers[source] ??= _create(source);
  }

  static Future<File?> _create(String source) async {
    try {
      final path = await _channel.invokeMethod<String>('cover', source);
      if (path != null) return File(path);
    } catch (_) {
      // Falls through: the caller shows its plain cover
    }
    // ignore: unawaited_futures
    _covers.remove(source); // Try again next time, e.g. after being offline
    return null;
  }
}
