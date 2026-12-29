import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';

/// Copies [text] and shows [confirmation], or says that it did not work:
/// browsers may refuse access to the clipboard.
Future<void> copyText(
  BuildContext context,
  String text, {
  required String confirmation,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final failure = AppStrings.of(context).copyFailed;
  String message;
  try {
    await Clipboard.setData(ClipboardData(text: text));
    message = confirmation;
  } on PlatformException {
    message = failure;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
