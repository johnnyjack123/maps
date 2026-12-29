import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'app/maps_session.dart';
import 'design/app_theme.dart';
import 'l10n/app_strings.dart';
import 'location/location_controller.dart';
import 'places/photon_client.dart';
import 'routing/valhalla_client.dart';
import 'services/json_client.dart';
import 'ui/home_page.dart';

void main() {
  final client = JsonClient(http.Client());
  runApp(
    MapsApp(
      session: MapsSession(
        places: PhotonClient(client),
        routes: ValhallaClient(client),
        location: LocationController(),
      ),
    ),
  );
}

class MapsApp extends StatelessWidget {
  const MapsApp({required this.session, this.map, super.key});

  final MapsSession session;

  /// Stands in for the map in tests, which can't render it.
  final Widget? map;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppStrings.of(context).appTitle,
    debugShowCheckedModeBanner: false,
    localizationsDelegates: AppStrings.localizationsDelegates,
    supportedLocales: AppStrings.supportedLocales,
    theme: buildAppTheme(),
    home: HomePage(session: session, map: map),
  );
}
