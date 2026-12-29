import 'package:material_ui/material_ui.dart';

import '../design/app_tokens.dart';

/// The surface of everything that floats above the map.
class FloatingCard extends StatelessWidget {
  const FloatingCard({
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.l)),
    super.key,
  });

  /// A card that rises from the bottom edge of the screen.
  const FloatingCard.sheet({required this.child, super.key})
    : borderRadius = const BorderRadius.vertical(
        top: Radius.circular(AppRadii.l),
      );

  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    elevation: AppElevation.floating,
    borderRadius: borderRadius,
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
