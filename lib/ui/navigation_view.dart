import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../navigation/navigation.dart';
import '../navigation/route_tracker.dart';
import '../routing/route_plan.dart';
import 'floating_card.dart';
import 'maneuver_icon.dart';
import 'place_text.dart';
import 'round_button.dart';

/// What to do next, at the top.
class NavigationBanner extends StatelessWidget {
  const NavigationBanner({required this.navigation, super.key});

  final Navigation navigation;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FloatingCard(
      color: colors.primary,
      child: IconTheme.merge(
        data: IconThemeData(color: colors.onPrimary),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colors.onPrimary),
          child: ListenableBuilder(
            listenable: navigation,
            builder: (context, _) => _content(AppStrings.of(context)),
          ),
        ),
      ),
    );
  }

  Widget _content(AppStrings strings) => switch (navigation) {
    Navigation(status: NavigationStatus.arrived) => _Notice(
      strings.navigationArrived,
      icon: Icons.place,
    ),
    Navigation(status: NavigationStatus.waiting) => _Notice(
      strings.navigationWaiting,
      icon: Icons.location_searching,
    ),
    Navigation(status: NavigationStatus.offRoute, failure: _?) => _Notice(
      strings.navigationRerouteFailed,
      icon: Icons.error_outline,
    ),
    Navigation(status: NavigationStatus.onRoute, :final progress?) =>
      _NextManeuver(route: navigation.route, progress: progress),
    _ => _Notice(strings.navigationRerouting, icon: Icons.alt_route),
  };
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: AppSpacing.l),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: IconTheme.of(context).color),
            ),
          ),
        ],
      ),
    ),
  );
}

class _NextManeuver extends StatelessWidget {
  const _NextManeuver({required this.route, required this.progress});

  final RouteOption route;
  final RouteProgress progress;

  /// The maneuver after the next one shows once it follows within this many
  /// meters, which leaves no time to read it later.
  static const _closeMeters = 150;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final text = Theme.of(context).textTheme;
    final color = IconTheme.of(context).color;
    final next = route.steps.elementAtOrNull(progress.stepIndex + 1);
    final after = route.steps.elementAtOrNull(progress.stepIndex + 2);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Row(
        children: [
          Icon(
            (next?.maneuver ?? Maneuver.destination).icon,
            size: AppSizes.maneuverIcon,
          ),
          const SizedBox(width: AppSpacing.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  progress.metersToNext < 10
                      ? strings.navigationNow
                      : formatDistance(strings, progress.metersToNext),
                  style: text.headlineMedium?.copyWith(color: color),
                ),
                if (next != null)
                  Text(
                    next.instruction,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge?.copyWith(color: color),
                  ),
                if (next != null && after != null && next.meters < _closeMeters)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s),
                    child: Row(
                      children: [
                        Text(
                          strings.navigationThen,
                          style: text.labelLarge?.copyWith(color: color),
                        ),
                        const SizedBox(width: AppSpacing.s),
                        Icon(
                          after.maneuver.icon,
                          size: AppSizes.iconSmall,
                          semanticLabel: after.instruction,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How long it still takes, and the way out, at the bottom.
class NavigationPanel extends StatelessWidget {
  const NavigationPanel({
    required this.session,
    required this.navigation,
    super.key,
  });

  final MapsSession session;
  final Navigation navigation;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: navigation,
    builder: (context, _) {
      final strings = AppStrings.of(context);
      final theme = Theme.of(context);
      final colors = theme.colorScheme;
      final hasArrived = navigation.status == NavigationStatus.arrived;
      final destination = session.route?.stops.last?.label(strings);
      final progress = navigation.progress;
      final (title, details) = switch (progress) {
        final progress? when !hasArrived => (
          formatDuration(strings, progress.timeLeft),
          strings.navigationArrivalTime(
            formatDistance(strings, progress.metersLeft),
            DateFormat.Hm(strings.localeName)
                .format(DateTime.now().add(progress.timeLeft)),
          ),
        ),
        _ => (destination ?? strings.routeDestination, null),
      };
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                  if (details != null)
                    Text(
                      details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.m),
            FilledButton(
              onPressed: session.endNavigation,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, AppSizes.touchTarget),
                backgroundColor: hasArrived ? colors.primary : colors.error,
                foregroundColor: hasArrived ? colors.onPrimary : colors.onError,
              ),
              child: Text(
                hasArrived ? strings.navigationDone : strings.navigationEnd,
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The voice, and the way back to the own position after moving the map.
class NavigationButtons extends StatelessWidget {
  const NavigationButtons({required this.navigation, super.key});

  final Navigation navigation;

  void _toggleVoice(BuildContext context) {
    if (navigation.canSpeak ?? false) return navigation.toggleMuted();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).navigationNoVoice),
          duration: AppDurations.message,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: navigation,
    builder: (context, _) {
      final strings = AppStrings.of(context);
      final canSpeak = navigation.canSpeak;
      final isSilent = navigation.isMuted || canSpeak == false;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpacing.m,
        children: [
          if (canSpeak != null)
            RoundButton(
              label: isSilent
                  ? strings.navigationUnmute
                  : strings.navigationMute,
              onPressed: () => _toggleVoice(context),
              child: Icon(isSilent ? Icons.volume_off : Icons.volume_up),
            ),
          if (!navigation.isFollowing)
            FloatingCard(
              borderRadius: BorderRadius.circular(AppSizes.touchTarget),
              child: TextButton.icon(
                onPressed: () => navigation.isFollowing = true,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppSizes.touchTarget),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                ),
                icon: const Icon(Icons.navigation, size: AppSizes.iconSmall),
                label: Text(strings.navigationCenter),
              ),
            ),
        ],
      );
    },
  );
}
