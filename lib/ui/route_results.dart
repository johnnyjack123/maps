import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../links/map_link.dart';
import '../routing/route_draft.dart';
import '../routing/route_plan.dart';
import 'maneuver_icon.dart';
import 'place_text.dart';
import 'share_link.dart';
import 'status_message.dart';

/// The routes to choose from and the steps of the chosen one.
class RouteResults extends StatelessWidget {
  const RouteResults({
    required this.session,
    required this.route,
    this.scrollController,
    this.header,
    super.key,
  });

  final MapsSession session;
  final RouteDraft route;
  final ScrollController? scrollController;

  /// Scrolls with the list, such as the handle of a sheet.
  final Widget? header;

  @override
  Widget build(BuildContext context) => ListView(
    controller: scrollController,
    shrinkWrap: scrollController == null,
    padding: EdgeInsets.zero,
    children: [?header, ..._content(context)],
  );

  /// Computers don't know where they are and stay where they are.
  static bool _canNavigate(BuildContext context) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.android || TargetPlatform.iOS => true,
        _ => false,
      };

  List<Widget> _content(BuildContext context) {
    final strings = AppStrings.of(context);
    switch (route.status) {
      case RouteStatus.incomplete:
        return [
          StatusMessage(strings.routeIncomplete, icon: Icons.info_outline),
        ];
      case RouteStatus.loading:
        return [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: LoadingLines(label: strings.routeLoading, lines: 4),
          ),
        ];
      case RouteStatus.failed:
        return [
          StatusMessage(
            failureText(strings, route.failure!, route.mode.name),
            icon: Icons.error_outline,
            onRetry: session.loadRoute,
          ),
        ];
      case RouteStatus.ready:
        final theme = Theme.of(context);
        return [
          for (final (index, option) in route.options.indexed)
            _OptionTile(
              option: option,
              isSelected: index == route.selected,
              isFastest: route.options.every(
                (other) => other.duration >= option.duration,
              ),
              hasAlternatives: route.options.length > 1,
              onTap: () => session.selectOption(index),
              // The others keep its place free: text that wraps differently
              // once a route is chosen would move the whole list.
              action: !_canNavigate(context)
                  ? null
                  : Visibility(
                      visible: index == route.selected,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: _StartButton(session: session),
                    ),
            ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.l,
              AppSpacing.xs,
              AppSpacing.xs,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    strings.routeSteps,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: strings.routeShare,
                  onPressed: () => shareLink(
                    context,
                    RouteLink(stops: route.stops, mode: route.mode),
                  ),
                  icon: const Icon(Icons.share, size: AppSizes.iconSmall),
                ),
              ],
            ),
          ),
          for (final step in route.option!.steps)
            _StepTile(step: step, onTap: () => session.showStep(step)),
          const Divider(),
          _Credit(showTraffic: route.mode == TravelMode.car),
        ];
    }
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.isSelected,
    required this.isFastest,
    required this.hasAlternatives,
    required this.onTap,
    this.action,
  });

  final RouteOption option;
  final bool isSelected;
  final bool isFastest;
  final bool hasAlternatives;
  final VoidCallback onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final via = switch (option.via) {
      [final first, final second] => strings.routeViaTwo(first, second),
      [final only] => only,
      _ => null,
    };
    return Semantics(
      selected: isSelected,
      child: Material(
        color: isSelected ? colors.primaryContainer : colors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.l,
              vertical: AppSpacing.m,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: formatDuration(strings, option.duration),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: isSelected
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  '  ${formatDistance(strings, option.meters)}',
                              style: theme.textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                      if (via != null)
                        Text(strings.routeVia(via), style: muted),
                      if (hasAlternatives)
                        Text(
                          isFastest
                              ? strings.routeFastest
                              : strings.routeAlternative,
                          style: muted,
                        ),
                    ],
                  ),
                ),
                if (action case final action?)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.m),
                    child: action,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.session});

  final MapsSession session;

  Future<void> _start(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final strings = AppStrings.of(context);
    if (await session.startNavigation()) return;
    showLocationProblem(messenger, strings, session.location.status);
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: session.isStartingNavigation ? null : () => _start(context),
    icon: session.isStartingNavigation
        ? const SizedBox.square(
            dimension: AppSizes.iconSmall,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.navigation, size: AppSizes.iconSmall),
    label: Text(AppStrings.of(context).navigationStart),
  );
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step, required this.onTap});

  final RouteStep step;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: Icon(step.maneuver.icon),
      title: Text(step.instruction, style: theme.textTheme.bodyMedium),
      trailing: step.meters < 5
          ? null
          : Text(
              formatDistance(AppStrings.of(context), step.meters),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
    );
  }
}

/// Names the routing server and links to the page for map errors; the terms
/// of the FOSSGIS servers ask for both.
class _Credit extends StatelessWidget {
  const _Credit({required this.showTraffic});

  final bool showTraffic;

  static final _reportUrl = Uri.parse(
    'https://www.openstreetmap.org/fixthemap',
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showTraffic) Text(strings.routeNoTraffic, style: style),
          Text(strings.routeCredit, style: style),
          TextButton(
            onPressed: () => launchUrl(_reportUrl),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              alignment: AlignmentDirectional.centerStart,
            ),
            child: Text(strings.reportMapError),
          ),
        ],
      ),
    );
  }
}
