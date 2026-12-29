import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'service_config.dart';

/// Why a request to a server failed, as far as the user can act on it.
enum ServiceFailure { offline, busy, tooFar, noRoute, unexpected }

class ServiceException implements Exception {
  const ServiceException(this.failure);

  final ServiceFailure failure;

  @override
  String toString() => 'ServiceException(${failure.name})';
}

/// Sends requests and turns every failure into a [ServiceException].
class JsonClient {
  JsonClient(this._http);

  final http.Client _http;

  static const _timeout = Duration(seconds: 15);

  // Browsers send their own user agent and don't let pages replace it.
  static const _headers = {if (!kIsWeb) 'User-Agent': ServiceConfig.clientId};

  Future<Map<String, Object?>> get(Uri url) =>
      _decode(() => _http.get(url, headers: _headers));

  /// [explain] names the failure behind an error answer of the server.
  Future<Map<String, Object?>> post(
    Uri url,
    Map<String, Object?> body, {
    Map<String, String> headers = const {},
    ServiceFailure? Function(Map<String, Object?> error)? explain,
  }) => _decode(
    () => _http.post(
      url,
      headers: {..._headers, ...headers, 'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ),
    explain: explain,
  );

  Future<Map<String, Object?>> _decode(
    Future<http.Response> Function() send, {
    ServiceFailure? Function(Map<String, Object?> error)? explain,
  }) async {
    final http.Response response;
    try {
      response = await send().timeout(_timeout);
    } on TimeoutException {
      throw const ServiceException(ServiceFailure.busy);
    } on http.ClientException {
      throw const ServiceException(ServiceFailure.offline);
    }
    if (const {429, 502, 503, 504}.contains(response.statusCode)) {
      throw const ServiceException(ServiceFailure.busy);
    }
    final Map<String, Object?> json;
    try {
      json =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
    } on Object {
      throw const ServiceException(ServiceFailure.unexpected);
    }
    if (response.statusCode == 200) return json;
    throw ServiceException(explain?.call(json) ?? ServiceFailure.unexpected);
  }
}
