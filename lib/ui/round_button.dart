import 'package:material_ui/material_ui.dart';

import '../design/app_tokens.dart';
import 'floating_card.dart';

/// A button with an icon that floats above the map.
class RoundButton extends StatelessWidget {
  const RoundButton({
    required this.label,
    required this.onPressed,
    required this.child,
    super.key,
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
