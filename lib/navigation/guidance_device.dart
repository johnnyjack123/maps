import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What navigation needs from the phone besides its position: a screen that
/// stays on and a voice.
///
/// Only Android has both so far, see `Guidance.kt`. Elsewhere nothing happens.
class GuidanceDevice {
  static const _channel = MethodChannel('maps/guidance');

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Keeps the screen on and prepares the voice for [language], a tag such as
  /// `de-DE`. Returns whether the phone can speak it, or null where the app
  /// has no voice at all.
  Future<bool?> begin(String language) => _invoke('begin', language);

  Future<void> speak(String text) => _invoke('speak', text);

  /// Stops in the middle of the sentence.
  Future<void> hush() => _invoke('hush');

  /// Lets the screen turn off again. A sentence goes on until its end.
  Future<void> end() => _invoke('end');

  Future<T?> _invoke<T>(String method, [String? argument]) async {
    if (!_isSupported) return null;
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on PlatformException catch (error) {
      // Navigation goes on without a voice.
      debugPrint('Guidance failed: $error');
      return null;
    }
  }
}
