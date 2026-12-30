import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parseFragment;
import 'package:maplibre/maplibre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/licenses.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';

/// The credits that the map data requires, in the corner of the map.
///
/// The line of the map package can only open web addresses, while the
/// complete texts are a page of the app.
class MapCredits extends StatefulWidget {
  const MapCredits({
    required this.sources,
    this.padding = EdgeInsets.zero,
    this.foldOnChangeOf,
    super.key,
  });

  /// The credits as HTML, the way map sources deliver them.
  final List<String> sources;
  final EdgeInsets padding;

  /// The line folds into its button when this changes; null keeps it open.
  final Object? foldOnChangeOf;

  @override
  State<MapCredits> createState() => _MapCreditsState();
}

class _MapCreditsState extends State<MapCredits> {
  bool _open = true;

  @override
  void didUpdateWidget(MapCredits oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.foldOnChangeOf;
    final now = widget.foldOnChangeOf;
    if (before != null && now != null && before != now) _open = false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sources.isEmpty) return const SizedBox.shrink();
    final strings = AppStrings.of(context);
    return MapAlignItem(
      alignment: Alignment.bottomRight,
      padding: widget.padding,
      child: Material(
        color: AppColors.creditSurface,
        borderRadius: BorderRadius.circular(AppRadii.l),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_open)
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width / 2,
                ),
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.s),
                child: Wrap(
                  children: [
                    for (final source in widget.sources)
                      for (final node in parseFragment(source).nodes)
                        if (node.text?.trim() case final text?
                            when text.isNotEmpty)
                          _Credit(text, onTap: _opener(node)),
                    _Credit(
                      strings.licenses,
                      onTap: () => showLicenses(context),
                    ),
                  ],
                ),
              ),
            IconButton(
              onPressed: () => setState(() => _open = !_open),
              tooltip: strings.mapCredits,
              iconSize: AppSizes.creditIcon,
              constraints: const BoxConstraints.tightFor(
                width: AppSizes.credit,
                height: AppSizes.credit,
              ),
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.info),
            ),
          ],
        ),
      ),
    );
  }

  VoidCallback? _opener(dom.Node node) {
    final url = Uri.tryParse(node.attributes['href'] ?? '');
    return url != null && url.hasScheme ? () => launchUrl(url) : null;
  }
}

class _Credit extends StatelessWidget {
  const _Credit(this.text, {this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    link: onTap != null,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxs,
          vertical: AppSpacing.xxs,
        ),
        child: Text(text, style: AppText.credit),
      ),
    ),
  );
}
