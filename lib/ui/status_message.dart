import 'package:material_ui/material_ui.dart';

import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../location/location_controller.dart';
import '../services/json_client.dart';

/// A short explanation with an optional way to try again.
class StatusMessage extends StatelessWidget {
  const StatusMessage(this.text, {this.icon, this.onRetry, super.key});

  final String text;
  final IconData? icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: AppSizes.iconSmall),
              const SizedBox(width: AppSpacing.m),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (onRetry != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s),
                      child: OutlinedButton(
                        onPressed: onRetry,
                        child: Text(AppStrings.of(context).retry),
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

/// Grey bars in the place of text that is still loading.
class LoadingLines extends StatelessWidget {
  const LoadingLines({required this.label, this.lines = 2, super.key});

  /// Read out by screen readers.
  final String label;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: FractionallySizedBox(
                widthFactor: i.isEven ? 0.75 : 0.5,
                child: Container(
                  height: AppSpacing.m,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadii.s),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String failureText(AppStrings strings, ServiceFailure failure, String mode) =>
    switch (failure) {
      ServiceFailure.offline => strings.failureOffline,
      ServiceFailure.busy => strings.failureBusy,
      ServiceFailure.tooFar => strings.failureTooFar(mode),
      ServiceFailure.noRoute => strings.failureNoRoute,
      ServiceFailure.unexpected => strings.failureUnexpected,
    };

void showLocationProblem(
  ScaffoldMessengerState messenger,
  AppStrings strings,
  LocationStatus status,
) {
  final problem = locationProblem(strings, status);
  if (problem == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(problem), duration: AppDurations.message),
    );
}

/// Why there is no position, or null while nothing is wrong.
String? locationProblem(AppStrings strings, LocationStatus status) =>
    switch (status) {
      LocationStatus.denied => strings.locationDenied,
      LocationStatus.disabled => strings.locationDisabled,
      LocationStatus.unavailable => strings.locationUnavailable,
      LocationStatus.off ||
      LocationStatus.searching ||
      LocationStatus.on => null,
    };
