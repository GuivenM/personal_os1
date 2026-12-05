import 'package:flutter/services.dart';

/// Opens the phone's share sheet with some text, without any plugin.
///
/// Android: a few lines in MainActivity.kt (channel below) start an
/// ACTION_SEND chooser. Anywhere else (iOS, desktop) the text is copied to the
/// clipboard instead. The returned value says which one happened.
class ShareService {
  static const _channel = MethodChannel('personal_os/share');

  /// true  = the share sheet was opened.
  /// false = it could not be (no native side): the text was copied instead.
  static Future<bool> shareText(String text) async {
    try {
      await _channel.invokeMethod<void>('shareText', {'text': text});
      return true;
    } on MissingPluginException {
      // no handler on this platform
    } on PlatformException {
      // the native side refused
    }
    await Clipboard.setData(ClipboardData(text: text));
    return false;
  }
}
