import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/maps_session.dart';
import '../design/app_tokens.dart';
import '../l10n/app_strings.dart';
import '../links/map_link.dart';
import '../map/map_commands.dart';
import '../map/map_view.dart';
import '../navigation/navigation.dart';
import '../routing/route_draft.dart';
import 'floating_card.dart';
import 'map_buttons.dart';
import 'navigation_view.dart';
import 'place_card.dart';
import 'route_header.dart';
import 'route_results.dart';
import 'search_header.dart';
import 'size_reporter.dart';
import 'status_message.dart';
import 'suggestion_list.dart';

/// The map with a panel beside it, or with sheets above it on narrow screens.
///
/// docs/ui-plan.md says what belongs where.
class HomePage extends StatefulWidget {
  const HomePage({required this.session, this.links, this.map, super.key});

  final MapsSession session;

  /// Links that the operating system hands to the app.
  final Stream<String>? links;

  /// Replaces the map in tests.
  final Widget? map;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _commands = MapCommands();

  /// How much of the map the bottom sheet covers right now.
  final _sheetHeight = ValueNotifier<double>(0);

  // Rotating a tablet switches the layout; both keep their state.
  final _mapKey = GlobalKey();
  final _headerKey = GlobalKey();

  (Object?, double)? _sheet;
  double _headerHeight = 0;
  double _cardHeight = 0;

  StreamSubscription<String>? _links;

  MapsSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _links = widget.links?.listen(_onLink);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _commands.reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    unawaited(_links?.cancel());
    HardwareKeyboard.instance.removeHandler(_onKey);
    _commands.dispose();
    _sheetHeight.dispose();
    super.dispose();
  }

  void _onLink(String text) {
    // Browsers report the address of the website here.
    if (!MapLink.isIn(text)) return;
    if (MapLink.find(text) case final link?) {
      // The map may lie under the licence page.
      Navigator.of(context).popUntil((route) => route.isFirst);
      return _session.openLink(link);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).linkInvalid),
          duration: AppDurations.message,
        ),
      );
  }

  /// Escape works wherever the focus is, also on the map.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return true;
    }
    if (!_session.canGoBack) return false;
    _session.back();
    return true;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _session,
    builder: (context, _) => PopScope(
      canPop: !_session.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _session.back();
      },
      child: Scaffold(
        // The map must not shrink and jump while the keyboard opens.
        resizeToAvoidBottomInset: false,
        body: LayoutBuilder(
          builder: (context, constraints) => switch (_session.navigation) {
            final navigation? => _navigating(
              context,
              navigation,
              constraints.biggest,
            ),
            null when constraints.maxWidth >= AppBreakpoints.wide => _wide(
              context,
            ),
            null => _narrow(context, constraints.maxHeight),
          },
        ),
      ),
    ),
  );

  Widget _map(EdgeInsets padding) =>
      widget.map ??
      MapView(
        key: _mapKey,
        session: _session,
        commands: _commands,
        padding: padding,
        creditInset: _sheetHeight,
      );

  Widget _header() => SizeReporter(
    key: _headerKey,
    onSize: (size) => setState(() => _headerHeight = size.height),
    child: switch (_session.route) {
      final route? => RouteHeader(session: _session, route: route),
      null => SearchHeader(session: _session),
    },
  );

  Widget _buttons({required bool showZoom}) => MapButtons(
    commands: _commands,
    location: _session.location,
    showZoom: showZoom,
  );

  /// Resets the covered height when [sheet] changes, and only then: the user
  /// may have pulled the current one up.
  void _setSheetHeight(double height, [Object? sheet]) {
    if (_sheet == (sheet, height)) return;
    _sheet = (sheet, height);
    // The map credit listens and may not rebuild while this widget does.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sheetHeight.value = height;
    });
  }

  Widget _wide(BuildContext context) {
    _setSheetHeight(0);
    final content = switch (_session) {
      MapsSession(target: _?) => SuggestionList(
        session: _session,
        coversMap: false,
      ),
      MapsSession(:final route?) => RouteResults(
        session: _session,
        route: route,
      ),
      MapsSession(:final place?) => PlaceCard(session: _session, place: place),
      _ => null,
    };
    final covered = content == null
        ? 0.0
        : AppSizes.panelWidth + 2 * AppSpacing.l;
    return Stack(
      children: [
        Positioned.fill(child: _map(EdgeInsets.only(left: covered))),
        PositionedDirectional(
          start: AppSpacing.l,
          top: AppSpacing.l,
          bottom: AppSpacing.l,
          width: AppSizes.panelWidth,
          child: SafeArea(
            child: Column(
              children: [
                _header(),
                const SizedBox(height: AppSpacing.s),
                Flexible(
                  child: _Entrance(
                    child: content == null
                        ? null
                        : FloatingCard(child: content),
                  ),
                ),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          end: AppSpacing.l,
          bottom: AppSpacing.l + AppSizes.touchTarget,
          child: SafeArea(child: _buttons(showZoom: true)),
        ),
      ],
    );
  }

  Widget _narrow(BuildContext context, double height) {
    final safe = MediaQuery.paddingOf(context);
    final headerBottom = safe.top + AppSpacing.s + _headerHeight;
    final route = _session.route;
    final place = _session.place;
    final isSearching = _session.target != null && !_session.isPicking;

    final double covered;
    Widget? sheet;
    if (isSearching) {
      covered = 0;
    } else if (_session.isPicking) {
      covered = _cardHeight;
      sheet = _bottomCard(
        height,
        StatusMessage(
          AppStrings.of(context).fieldPickHint,
          icon: Icons.touch_app_outlined,
        ),
      );
    } else if (route != null) {
      covered = min(AppSizes.sheetPeek + safe.bottom, height / 2);
      sheet = _routeSheet(route, height, headerBottom, covered);
    } else if (place != null) {
      covered = _cardHeight;
      sheet = _bottomCard(height, PlaceCard(session: _session, place: place));
    } else {
      covered = 0;
    }
    _setSheetHeight(
      covered,
      isSearching
          ? null
          : (_session.isPicking, route?.stops, route?.mode, place),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: _map(
            EdgeInsets.only(
              top: route == null ? 0 : headerBottom,
              bottom: covered,
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _sheetHeight,
          builder: (context, sheetHeight, child) => PositionedDirectional(
            end: AppSpacing.m,
            bottom:
                sheetHeight + safe.bottom + AppSpacing.l + AppSizes.touchTarget,
            // A sheet that is pulled up leaves no room for buttons.
            child: Visibility(
              visible: sheetHeight <= height / 2,
              child: child!,
            ),
          ),
          child: _buttons(showZoom: false),
        ),
        Positioned.fill(child: _Entrance(fromBottom: true, child: sheet)),
        if (isSearching)
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: EdgeInsets.only(
                  top: headerBottom,
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: SuggestionList(session: _session, coversMap: true),
                ),
              ),
            ),
          ),
        Positioned(
          top: safe.top + AppSpacing.s,
          left: AppSpacing.s,
          right: AppSpacing.s,
          child: _header(),
        ),
      ],
    );
  }

  /// The next maneuver above the map and the rest of the way below it. A phone
  /// held sideways has both beside the map.
  Widget _navigating(BuildContext context, Navigation navigation, Size size) {
    final safe = MediaQuery.paddingOf(context);
    final isBeside =
        size.width >= AppBreakpoints.phone && size.width > size.height;
    final banner = SizeReporter(
      key: _headerKey,
      onSize: (size) => setState(() => _headerHeight = size.height),
      child: NavigationBanner(navigation: navigation),
    );
    final panel = NavigationPanel(session: _session, navigation: navigation);
    final buttons = NavigationButtons(navigation: navigation);
    if (isBeside) {
      _setSheetHeight(0);
      final width = min(
        AppSizes.panelWidth,
        size.width * AppSizes.navigationShare,
      );
      return Stack(
        children: [
          Positioned.fill(
            child: _map(
              EdgeInsets.only(left: safe.left + AppSpacing.l + width),
            ),
          ),
          PositionedDirectional(
            start: safe.left + AppSpacing.l,
            top: safe.top + AppSpacing.l,
            bottom: safe.bottom + AppSpacing.l,
            width: width,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: SingleChildScrollView(child: banner)),
                const SizedBox(height: AppSpacing.s),
                FloatingCard(child: panel),
              ],
            ),
          ),
          PositionedDirectional(
            end: safe.right + AppSpacing.l,
            bottom: safe.bottom + AppSpacing.l + AppSizes.touchTarget,
            child: buttons,
          ),
        ],
      );
    }
    _setSheetHeight(_cardHeight);
    final top = safe.top + AppSpacing.s;
    return Stack(
      children: [
        Positioned.fill(
          child: _map(
            EdgeInsets.only(top: top + _headerHeight, bottom: _cardHeight),
          ),
        ),
        PositionedDirectional(
          end: AppSpacing.m,
          bottom: _cardHeight + AppSpacing.l + AppSizes.touchTarget,
          child: buttons,
        ),
        _bottomCard(size.height, panel),
        Positioned(
          top: top,
          left: AppSpacing.s,
          right: AppSpacing.s,
          child: banner,
        ),
      ],
    );
  }

  /// A card at the bottom that is as high as its content.
  Widget _bottomCard(double height, Widget child) => Align(
    alignment: Alignment.bottomCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height / 2),
      child: SizeReporter(
        onSize: (size) => setState(() => _cardHeight = size.height),
        child: SizedBox(
          width: double.infinity,
          child: FloatingCard.sheet(child: SafeArea(top: false, child: child)),
        ),
      ),
    ),
  );

  Widget _routeSheet(
    RouteDraft route,
    double height,
    double headerBottom,
    double peek,
  ) {
    final minimum = peek / height;
    final maximum = max(
      minimum,
      (height - headerBottom - AppSizes.mapStrip) / height,
    );
    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (notification) {
        _sheetHeight.value = notification.extent * height;
        return false;
      },
      child: DraggableScrollableSheet(
        // A new result starts low again and scrolled to its top.
        key: ValueKey((route.stops, route.mode)),
        initialChildSize: minimum,
        minChildSize: minimum,
        maxChildSize: maximum,
        snap: true,
        builder: (context, controller) => FloatingCard.sheet(
          child: RouteResults(
            session: _session,
            route: route,
            scrollController: controller,
            header: const _SheetHandle(),
          ),
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: AppSizes.sheetHandleWidth,
      height: AppSpacing.xs,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.s),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.outlineVariant,
        borderRadius: BorderRadius.circular(AppRadii.s),
      ),
    ),
  );
}

/// Fades and slides [child] in when it appears and out when it goes.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.child, this.fromBottom = false});

  final Widget? child;
  final bool fromBottom;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: still ? Duration.zero : AppDurations.enter,
      reverseDuration: still ? Duration.zero : AppDurations.exit,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: Offset(0, fromBottom ? 0.08 : -0.03),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
