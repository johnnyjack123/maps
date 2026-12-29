import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../routing/route_draft.dart';
import '../routing/route_plan.dart';
import 'floating_card.dart';
import 'place_field.dart';

/// The stops of the route and the way to travel.
class RouteHeader extends StatelessWidget {
  const RouteHeader({required this.session, required this.route, super.key});

  final MapsSession session;
  final RouteDraft route;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return FloatingCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.s,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: strings.back,
                  onPressed: session.back,
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Column(
                    children: [
                      for (final (index, _) in route.stops.indexed) ...[
                        if (index > 0) const SizedBox(height: AppSpacing.s),
                        _StopField(
                          session: session,
                          route: route,
                          index: index,
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: strings.routeSwap,
                  onPressed: session.swapStops,
                  icon: const Icon(Icons.swap_vert),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
              child: Row(
                children: [
                  for (final mode in TravelMode.values)
                    Expanded(
                      child: _ModeButton(
                        mode: mode,
                        isSelected: mode == route.mode,
                        onPressed: () => session.setMode(mode),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StopField extends StatelessWidget {
  const _StopField({
    required this.session,
    required this.route,
    required this.index,
  });

  final MapsSession session;
  final RouteDraft route;
  final int index;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final isDestination = index == route.stops.length - 1;
    final target = StopTarget(index);
    return Semantics(
      label: isDestination ? strings.routeDestination : strings.routeStart,
      child: AnimatedContainer(
        duration: AppDurations.exit,
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadii.m),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.m),
          border: Border.all(
            width: 2,
            color: session.target == target
                ? colors.primary
                : colors.surfaceContainerHighest,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isDestination ? Icons.place : Icons.trip_origin,
              size: AppSizes.iconSmall,
              color: isDestination ? colors.error : null,
            ),
            const SizedBox(width: AppSpacing.m),
            Expanded(
              child: PlaceField(
                session: session,
                target: target,
                place: route.stops[index],
                hint: isDestination
                    ? strings.routeDestinationHint
                    : strings.routeStartHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.mode,
    required this.isSelected,
    required this.onPressed,
  });

  final TravelMode mode;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final color = isSelected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;
    final (icon, label) = switch (mode) {
      TravelMode.car => (Icons.directions_car, strings.modeCar),
      TravelMode.bicycle => (Icons.directions_bike, strings.modeBicycle),
      TravelMode.foot => (Icons.directions_walk, strings.modeFoot),
    };
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: AppSizes.touchTarget,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: AppSizes.iconSmall, color: color),
                const SizedBox(width: AppSpacing.s),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
