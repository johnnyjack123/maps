import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// The page reads these files through a part of the package that is not public.
// ignore: implementation_imports, depend_on_referenced_packages
import 'package:maplibre_native/src/notices.dart' show noticeEntries;
import 'package:maps/app/licenses.dart';
import 'package:maps/l10n/app_strings.dart';
import 'package:maps/map/map_credits.dart';
import 'package:material_ui/material_ui.dart';

const _sources = [
  '<a href="https://openfreemap.org">OpenFreeMap</a> '
      '<a href="https://www.openmaptiles.org/">&copy; OpenMapTiles</a> '
      'Data from <a href="https://www.openstreetmap.org/copyright">'
      'OpenStreetMap</a>',
  '<a href="https://esa-worldcover.org/en/data-access">'
      '© ESA WorldCover 2021</a>',
];

void main() {
  Future<void> show(
    WidgetTester tester, {
    Object? camera,
    Size size = const Size(1280, 800),
    double textScale = 1,
  }) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    return tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppStrings.localizationsDelegates,
        supportedLocales: AppStrings.supportedLocales,
        home: Scaffold(
          body: MapCredits(sources: _sources, foldOnChangeOf: camera),
        ),
      ),
    );
  }

  testWidgets('names every source', (tester) async {
    await show(tester);
    for (final credit in [
      'OpenFreeMap',
      '© OpenMapTiles',
      'Data from',
      'OpenStreetMap',
      '© ESA WorldCover 2021',
    ]) {
      expect(find.text(credit), findsOneWidget);
    }
  });

  testWidgets('folds when the map moves and opens again', (tester) async {
    await show(tester, camera: 1, size: const Size(390, 844));
    expect(find.text('OpenStreetMap'), findsOneWidget);
    await show(tester, camera: 2, size: const Size(390, 844));
    expect(find.text('OpenStreetMap'), findsNothing);
    await tester.tap(find.byTooltip('Quellen der Karte'));
    await tester.pump();
    expect(find.text('OpenStreetMap'), findsOneWidget);
  });

  testWidgets('stays open on computers', (tester) async {
    await show(tester);
    await show(tester);
    expect(find.text('OpenStreetMap'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await show(tester, size: const Size(320, 568), textScale: 2);
    expect(tester.takeException(), isNull);
  });

  // The package is published with CRLF, which its own parser can't read: the
  // licence page then shows an error instead of any licence.
  test('the notices of the map package are readable', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final notices = await noticeEntries(rootBundle, windows: true).toList();
    expect(notices, isNotEmpty);
  });

  testWidgets('leads to the full notice and the licences', (tester) async {
    registerLicenses();
    await show(tester);
    await tester.tap(find.text('Lizenzen'));
    await tester.pumpAndSettle();
    // The wording that VersaTiles asks for.
    expect(
      find.textContaining(
        '© ESA WorldCover project 2021 / Contains modified Copernicus '
        'Sentinel data (2021) processed by ESA WorldCover consortium',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('MIT-Lizenz'), findsOneWidget);
  });
}
