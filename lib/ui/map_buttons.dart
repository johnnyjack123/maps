import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../location/location_controller.dart';
import '../map/map_commands.dart';
import 'floating_card.dart';
import 'status_message.dart';

/// North, position and zoom, stacked at the edge of the map.
class MapButtons extends StatelessWidget {
  const MapButtons({
    required this.commands,
    required this.location,
    required this.showZoom,
    super.key,
  });

  final MapCommands commands;
  final LocationController location;

  /// Touch screens zoom with two fingers instead.
  final bool showZoom;

  static const _positionZoom = 15.0;

  Future<void> _locate(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final strings = AppStrings.of(context);
    final position = await location.locate();
    if (position != null) {
      return commands.show(position, minZoom: _positionZoom);
    }
    if (locationProblem(strings, location.status) case final problem?) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(problem), duration: AppDurations.message),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.m,
      children: [
        ValueListenableBuilder(
          valueListenable: commands.bearing,
          builder: (context, bearing, _) => bearing.abs() < 0.5
              ? const SizedBox.shrink()
              : _RoundButton(
                  label: strings.mapNorth,
                  onPressed: commands.faceNorth,
                  child: Transform.rotate(
                    angle: -bearing * pi / 180,
                    child: Icon(
                      Icons.navigation,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
        ),
        ListenableBuilder(
          listenable: location,
          builder: (context, _) => _RoundButton(
            label: strings.mapLocate,
            onPressed: () => _locate(context),
            child: switch (location.status) {
              LocationStatus.searching => const SizedBox.square(
                dimension: AppSizes.iconSmall,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              LocationStatus.on => Icon(
                Icons.my_location,
                color: Theme.of(context).colorScheme.primary,
              ),
              LocationStatus.denied ||
              LocationStatus.disabled => const Icon(Icons.location_disabled),
              LocationStatus.off || LocationStatus.unavailable => const Icon(
                Icons.location_searching,
              ),
            },
          ),
        ),
        if (showZoom)
          FloatingCard(
            child: Column(
              children: [
                IconButton(
                  tooltip: strings.mapZoomIn,
                  onPressed: () => commands.zoomBy(1),
                  icon: const Icon(Icons.add),
                ),
                const SizedBox(width: AppSpacing.xl, child: Divider()),
                IconButton(
                  tooltip: strings.mapZoomOut,
                  onPressed: () => commands.zoomBy(-1),
                  icon: const Icon(Icons.remove),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.onPressed,
    required this.child,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => FloatingCard(
    borderRadius: BorderRadius.circular(AppSizes.touchTarget),
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(
        width: AppSizes.touchTarget,
        height: AppSizes.touchTarget,
      ),
      icon: child,
    ),
  );
}
