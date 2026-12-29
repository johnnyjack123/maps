import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_strings.dart';
import '../links/map_link.dart';
import '../places/place.dart';
import 'copy_text.dart';
import 'place_text.dart';

/// Opens the share sheet of phones; computers copy the link instead.
Future<void> shareLink(BuildContext context, MapLink link) async {
  final strings = AppStrings.of(context);
  final hasShareSheet =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (hasShareSheet) {
    // The words help people who don't have the app and can't open the link.
    await SharePlus.instance.share(
      ShareParams(text: '${_describe(strings, link)}\n${link.url}'),
    );
    return;
  }
  await copyText(context, link.url, confirmation: strings.shareCopied);
}

String _describe(AppStrings strings, MapLink link) {
  String? name(Place? stop) =>
      stop == null || stop.isMyLocation ? null : stop.label(strings);
  return switch (link) {
    PlaceLink(:final place) => [
      place.label(strings),
      ...place.details,
    ].join(', '),
    RouteLink(:final stops) => switch ((name(stops.first), name(stops.last))) {
      (final start?, final destination?) => strings.shareRoute(
        start,
        destination,
      ),
      (final start?, null) => strings.shareRouteFrom(start),
      (_, final destination) => strings.shareRouteTo(destination ?? ''),
    },
  };
}
