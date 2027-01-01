import 'package:material_ui/material_ui.dart';

import '../design/app_tokens.dart';

/// The surface of everything that floats above the map.
class FloatingCard extends StatelessWidget {
  const FloatingCard({
    required this.child,
    this.color,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.l)),
    super.key,
  });

  /// A card that rises from the bottom edge of the screen.
  const FloatingCard.sheet({required this.child, super.key})
    : color = null,
      borderRadius = const BorderRadius.vertical(
        top: Radius.circular(AppRadii.l),
      );

  final Widget child;

  /// The surface colour of the theme by default.
  final Color? color;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Theme.of(context).colorScheme.surface,
    elevation: AppElevation.floating,
    borderRadius: borderRadius,
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
