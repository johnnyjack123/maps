import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../location/location_controller.dart';
import '../places/place.dart';
import '../places/place_search.dart';
import 'place_text.dart';
import 'status_message.dart';

/// What the active text field offers to pick.
class SuggestionList extends StatelessWidget {
  const SuggestionList({
    required this.session,
    required this.coversMap,
    super.key,
  });

  final MapsSession session;

  /// Whether the map is out of reach while this list shows.
  final bool coversMap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session.search, session.location]),
    builder: (context, _) {
      final strings = AppStrings.of(context);
      final search = session.search;
      final forRoute = session.target is StopTarget;
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
        children: [
          if (forRoute) _MyLocationTile(session: session),
          if (forRoute && coversMap)
            ListTile(
              onTap: session.pickOnMap,
              leading: Icon(
                Icons.touch_app_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: Text(strings.fieldPickOnMap),
            ),
          for (final (index, place) in search.results.indexed)
            _SuggestionTile(
              place: place,
              isHighlighted: index == search.highlighted,
              onTap: () => session.choose(place),
            ),
          if (search.results.isEmpty)
            switch (search.status) {
              SearchStatus.idle when forRoute && coversMap =>
                const SizedBox.shrink(),
              SearchStatus.idle => StatusMessage(
                forRoute ? strings.fieldOnMapHint : strings.searchStart,
                icon: Icons.info_outline,
              ),
              SearchStatus.tooShort => StatusMessage(
                strings.searchTypeMore,
                icon: Icons.info_outline,
              ),
              SearchStatus.loading => Padding(
                padding: const EdgeInsets.all(AppSpacing.l),
                child: LoadingLines(label: strings.searchLoading, lines: 4),
              ),
              SearchStatus.done => StatusMessage(
                strings.searchEmpty(search.query),
                icon: Icons.search_off,
              ),
              SearchStatus.failed => StatusMessage(
                failureText(strings, search.failure!, ''),
                icon: Icons.cloud_off,
                onRetry: session.submitSearch,
              ),
            },
        ],
      );
    },
  );
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.place,
    required this.isHighlighted,
    required this.onTap,
  });

  final Place place;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final summary = place.summary(strings);
    return ListTile(
      onTap: onTap,
      selected: isHighlighted,
      selectedTileColor: colors.surfaceContainerHighest,
      selectedColor: colors.onSurface,
      leading: Icon(place.icon, color: colors.onSurfaceVariant),
      title: Text(
        place.label(strings),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: summary.isEmpty
          ? null
          : Text(
              summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
    );
  }
}

class _MyLocationTile extends StatelessWidget {
  const _MyLocationTile({required this.session});

  final MapsSession session;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final status = session.location.status;
    final problem = locationProblem(strings, status);
    return ListTile(
      onTap: session.chooseMyLocation,
      leading: status == LocationStatus.searching
          ? const SizedBox.square(
              dimension: AppSizes.icon,
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xs),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Icon(Icons.my_location, color: colors.primary),
      title: Text(strings.myLocation),
      subtitle: problem == null
          ? null
          : Text(problem, style: TextStyle(color: colors.error)),
    );
  }
}
