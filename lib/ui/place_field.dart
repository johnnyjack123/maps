import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../places/place.dart';
import 'place_text.dart';

/// A text field that searches for a place and shows the chosen one.
class PlaceField extends StatefulWidget {
  const PlaceField({
    required this.session,
    required this.target,
    required this.place,
    required this.hint,
    super.key,
  });

  final MapsSession session;
  final SearchTarget target;

  /// The chosen place.
  final Place? place;
  final String hint;

  @override
  State<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends State<PlaceField> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _active = false;

  bool get _isTarget => widget.session.target == widget.target;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_sync);
    _focus.addListener(_onFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _active = _isTarget;
    // This also runs when the header moves within the tree, for example because
    // the suggestions make room to pick a point on the map.
    if (_active && !widget.session.isPicking) _focus.requestFocus();
    _showPlace();
  }

  @override
  void didUpdateWidget(PlaceField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_active) _showPlace();
  }

  @override
  void dispose() {
    widget.session.removeListener(_sync);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _showPlace() {
    final label = widget.place?.label(AppStrings.of(context)) ?? '';
    if (_text.text != label) _text.text = label;
  }

  void _onFocusChange() {
    if (_focus.hasFocus) widget.session.openSearch(widget.target);
  }

  void _onChanged(String text) {
    // A link whose route still lacks this very stop leaves the field active.
    if (widget.session.type(text) && _active) _text.clear();
  }

  void _sync() {
    if (widget.session.isPicking) _focus.unfocus();
    if (_active == _isTarget) return;
    _active = _isTarget;
    if (_active) {
      _focus.requestFocus();
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
    } else {
      // Another field that became the target takes the focus itself.
      if (widget.session.target == null) _focus.unfocus();
      _showPlace();
    }
  }

  @override
  Widget build(BuildContext context) {
    final search = widget.session.search;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            search.highlightNext(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            search.highlightNext(-1),
      },
      child: TextField(
        controller: _text,
        focusNode: _focus,
        // A tap elsewhere is a tap on a suggestion or on the map, and both
        // decide themselves whether the search ends.
        onTapOutside: (_) {},
        onChanged: _onChanged,
        onSubmitted: (_) => widget.session.submitSearch(),
        textInputAction: TextInputAction.search,
        autocorrect: false,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          // Fills the height of a touch target, so taps beside the text count.
          contentPadding: const EdgeInsets.symmetric(
            vertical: AppSpacing.m + 1,
          ),
          hintText: widget.hint,
          hintStyle: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
