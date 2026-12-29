/// The public servers the app talks to.
///
/// Both are run by volunteers for light use. Point the app at your own servers
/// with `--dart-define=SEARCH_URL=…` and `--dart-define=ROUTING_URL=…`.
abstract final class ServiceConfig {
  /// A Photon server, https://github.com/komoot/photon.
  static const searchUrl = String.fromEnvironment(
    'SEARCH_URL',
    defaultValue: 'https://photon.komoot.io',
  );

  /// A Valhalla server, https://valhalla.github.io/valhalla/.
  static const routingUrl = String.fromEnvironment(
    'ROUTING_URL',
    defaultValue: 'https://valhalla1.openstreetmap.de',
  );

  /// How the app introduces itself, as the terms of both servers ask.
  static const clientId = String.fromEnvironment(
    'CLIENT_ID',
    defaultValue: 'maps-flutter/0.1',
  );
}
