import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import 'floating_card.dart';
import 'place_field.dart';

/// The search bar at the top of the page.
class SearchHeader extends StatelessWidget {
  const SearchHeader({required this.session, super.key});

  final MapsSession session;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isSearching = session.target != null;
    return FloatingCard(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.searchBar),
        child: Row(
          children: [
            const SizedBox(width: AppSpacing.xs),
            if (session.canGoBack)
              IconButton(
                tooltip: strings.back,
                onPressed: session.back,
                icon: const Icon(Icons.arrow_back),
              )
            else
              const SizedBox.square(
                dimension: AppSizes.touchTarget,
                child: Icon(Icons.search),
              ),
            Expanded(
              child: PlaceField(
                session: session,
                target: const ExploreTarget(),
                place: session.place,
                hint: strings.searchHint,
              ),
            ),
            if (!isSearching && session.place == null)
              IconButton(
                tooltip: strings.routePlan,
                onPressed: session.openRoute,
                color: Theme.of(context).colorScheme.primary,
                icon: const Icon(Icons.directions),
              ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
      ),
    );
  }
}
