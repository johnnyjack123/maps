import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../links/map_link.dart';
import '../places/place.dart';
import 'copy_text.dart';
import 'place_text.dart';
import 'share_link.dart';
import 'status_message.dart';

/// What is known about the selected place.
class PlaceCard extends StatelessWidget {
  const PlaceCard({required this.session, required this.place, super.key});

  final MapsSession session;
  final Place place;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final kind = place.kindLabel(strings);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.l,
                    top: AppSpacing.l,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.label(strings),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (kind != null)
                        Text(
                          kind,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: IconButton(
                  tooltip: strings.close,
                  onPressed: session.closePlace,
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Wrap(
              spacing: AppSpacing.s,
              runSpacing: AppSpacing.s,
              children: [
                FilledButton.icon(
                  onPressed: () => session.openRoute(destination: place),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, AppSizes.touchTarget),
                  ),
                  icon: const Icon(Icons.directions, size: AppSizes.iconSmall),
                  label: Text(strings.placeRoute),
                ),
                OutlinedButton.icon(
                  onPressed: () => shareLink(context, PlaceLink(place)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppSizes.touchTarget),
                  ),
                  icon: const Icon(Icons.share, size: AppSizes.iconSmall),
                  label: Text(strings.share),
                ),
              ],
            ),
          ),
          const Divider(),
          _address(context, strings),
          _Coordinates(place: place),
          const SizedBox(height: AppSpacing.s),
        ],
      ),
    );
  }

  Widget _address(BuildContext context, AppStrings strings) {
    final lines = place.details;
    return switch (session.addressStatus) {
      AddressStatus.loading => ListTile(
        leading: const Icon(Icons.place_outlined),
        title: LoadingLines(label: strings.searchLoading),
      ),
      AddressStatus.failed => ListTile(
        leading: const Icon(Icons.cloud_off),
        title: Text(strings.placeAddressFailed),
        trailing: TextButton(
          onPressed: session.loadAddress,
          child: Text(strings.retry),
        ),
      ),
      AddressStatus.known when lines.isNotEmpty => ListTile(
        leading: const Icon(Icons.place_outlined),
        title: Text(lines.join('\n')),
      ),
      AddressStatus.known when place.address.isEmpty && place.kind == null =>
        ListTile(
          leading: const Icon(Icons.place_outlined),
          title: Text(strings.placeNoAddress),
        ),
      AddressStatus.known => const SizedBox.shrink(),
    };
  }
}

class _Coordinates extends StatelessWidget {
  const _Coordinates({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: AppStrings.of(context).placeCopyCoordinates,
    child: ListTile(
      onTap: () => copyText(
        context,
        place.coordinates,
        confirmation: AppStrings.of(context).placeCopied,
      ),
      leading: const Icon(Icons.explore_outlined),
      title: Text(place.coordinates),
      trailing: const Icon(Icons.copy, size: AppSizes.iconSmall),
    ),
  );
}
