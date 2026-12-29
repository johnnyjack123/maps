import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre/maplibre.dart';
import 'package:maps/app/maps_session.dart';
import 'package:maps/location/location_controller.dart';
import 'package:maps/main.dart';
import 'package:maps/places/place.dart';
import 'package:maps/places/place_search.dart';
import 'package:maps/ui/status_message.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_services.dart';

const _here = Geographic(lon: 13.7, lat: 51);
const _longPlace = Place(
  position: _here,
  name:
      'Sächsische Landesbibliothek – Staats- und Universitätsbibliothek '
      'Dresden, Zweigbibliothek Forstwissenschaft',
  kind: 'library',
  address: PlaceAddress(
    street: 'Straße des Friedens der Völkerfreundschaft 128a',
    postcode: '01737',
    city: 'Tharandt',
    countryCode: 'DE',
  ),
);

/// Small phone, phone, tablet upright and computer.
const _screens = [
  Size(320, 568),
  Size(390, 844),
  Size(820, 1180),
  Size(1280, 800),
];

void main() {
  late FakeServices services;
  late MapsSession session;
  setUp(() => services = FakeServices());

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    double textScale = 1,
    FakeLocation? location,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    session = services.session(location: location);
    await tester.pumpWidget(
      MapsApp(
        key: UniqueKey(),
        session: session,
        map: const ColoredBox(color: Color(0xFFEEEEEE)),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Overflowing text or buttons fail a widget test on their own.
  for (final size in _screens) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('every state fits ${size.width}×${size.height} '
          'at text size $scale', (tester) async {
        final location = FakeLocation(
          position: _here,
          status: LocationStatus.on,
        );
        await open(tester, size: size, textScale: scale, location: location);

        session.openSearch(const ExploreTarget());
        await tester.pumpAndSettle();
        session.search.type('dresden');
        await tester.pump(PlaceSearch.typingPause);
        await tester.pumpAndSettle();
        expect(find.text('Dresden Hauptbahnhof'), findsOneWidget);

        services.answer = (_) => FakeServices.json({'features': <Object>[]});
        session.search.type('a very long query without any result at all');
        await tester.pump(PlaceSearch.typingPause);
        await tester.pumpAndSettle();
        expect(find.textContaining('Nichts gefunden'), findsOneWidget);
        services.answer = null;

        session.choose(_longPlace);
        await tester.pumpAndSettle();
        expect(find.text('Bibliothek'), findsOneWidget);

        session.openRoute(destination: _longPlace);
        await tester.pumpAndSettle();
        expect(find.text('Schnellste Route'), findsOneWidget);

        services.answer = (_) => FakeServices.json({'error_code': 154}, 400);
        await tester.tap(find.text('Zu Fuß'));
        await tester.pumpAndSettle();
        expect(find.textContaining('eine Route zu Fuß'), findsOneWidget);
        services.answer = null;

        location
          ..status = LocationStatus.denied
          ..notifyListeners();
        session.openSearch(const StopTarget(0));
        await tester.pumpAndSettle();
        expect(find.textContaining('nicht freigegeben'), findsOneWidget);
      });
    }
  }

  testWidgets('search by keyboard, then route and back with Escape', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'dresden');
    await tester.pump(PlaceSearch.typingPause);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(session.place!.name, 'Dresden Hbf');
    expect(find.text('Bahnhof'), findsOneWidget);
    expect(session.target, isNull);

    await tester.tap(find.text('Route'));
    await tester.pumpAndSettle();
    expect(session.target, const StopTarget(0));
    final start = tester.widget<EditableText>(find.byType(EditableText).first);
    expect(start.focusNode.hasFocus, isTrue);

    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
    expect(session.canGoBack, isFalse);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      isEmpty,
    );
  });

  testWidgets('choosing the start moves on to the destination', (tester) async {
    await open(tester, size: const Size(390, 844));
    await tester.tap(find.byTooltip('Route planen'));
    await tester.pumpAndSettle();
    session.choose(_longPlace);
    await tester.pumpAndSettle();
    expect(session.target, const StopTarget(1));
    final fields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    expect(fields.first.controller.text, _longPlace.name);
    expect(fields.last.focusNode.hasFocus, isTrue);

    await tester.tap(find.byTooltip('Start und Ziel tauschen'));
    await tester.pumpAndSettle();
    expect(session.target, const StopTarget(0));
    expect(fields.first.focusNode.hasFocus, isTrue);
  });

  testWidgets('phones make room to pick a point on the map', (tester) async {
    await open(tester, size: const Size(390, 844));
    session.openRoute(destination: _longPlace);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auf der Karte wählen'));
    await tester.pumpAndSettle();
    expect(find.text('Mein Standort'), findsNothing);
    final hint = find.byType(StatusMessage);
    expect(hint, findsOneWidget);
    expect(tester.getSize(hint).height, lessThan(80));
    expect(session.target, const StopTarget(0));

    // Tapping the field again brings the suggestions back.
    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    expect(find.text('Mein Standort'), findsOneWidget);

    session
      ..pickOnMap()
      ..tapMap(_here, null);
    await tester.pumpAndSettle();
    expect(session.route!.stops.first!.position, _here);
    expect(session.isPicking, isFalse);
    expect(find.text('Schnellste Route'), findsOneWidget);
  });

  testWidgets('a pulled up sheet stays up when another route is chosen', (
    tester,
  ) async {
    await open(
      tester,
      size: const Size(390, 844),
      location: FakeLocation(position: _here, status: LocationStatus.on),
    );
    session.openRoute(destination: _longPlace);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('Schnellste Route')).dy;
    await tester.fling(
      find.text('Schnellste Route'),
      const Offset(0, -300),
      1500,
    );
    await tester.pumpAndSettle();
    final raised = tester.getTopLeft(find.text('Schnellste Route')).dy;
    expect(raised, lessThan(before - 100));
    session.selectOption(1);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Schnellste Route')).dy,
      closeTo(raised, 1),
    );
  });

  testWidgets('a failed search offers another try', (tester) async {
    services.answer = (_) => throw http.ClientException('no network');
    await open(tester);
    session.openSearch(const ExploreTarget());
    session.search.type('dresden');
    await tester.pump(PlaceSearch.typingPause);
    await tester.pumpAndSettle();
    expect(find.textContaining('Keine Verbindung'), findsOneWidget);
    services.answer = null;
    await tester.tap(find.text('Erneut versuchen'));
    await tester.pumpAndSettle();
    expect(session.place!.name, 'Dresden Hauptbahnhof');
  });

  testWidgets('icon buttons have labels and enough room', (tester) async {
    final handle = tester.ensureSemantics();
    await open(
      tester,
      size: const Size(390, 844),
      location: FakeLocation(position: _here, status: LocationStatus.on),
    );
    Future<void> check() async {
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    await check();
    session.showPlace(_longPlace);
    await tester.pumpAndSettle();
    await check();
    session.openRoute(destination: _longPlace);
    await tester.pumpAndSettle();
    await check();
    handle.dispose();
  });
}
