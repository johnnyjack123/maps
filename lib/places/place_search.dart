import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:maplibre/maplibre.dart';

import '../services/json_client.dart';
import 'photon_client.dart';
import 'place.dart';

enum SearchStatus { idle, tooShort, loading, done, failed }

/// The suggestions for the text the user is typing.
class PlaceSearch extends ChangeNotifier {
  PlaceSearch(this._client, {required this.language});

  final PhotonClient _client;
  final String language;

  /// The public server is meant for light use, so wait for a pause in typing.
  static const typingPause = Duration(milliseconds: 500);
  static const minLength = 3;

  /// Where the map looks, to rank nearby places first.
  Geographic? near;
  double zoom = 12;

  String get query => _query;
  String _query = '';

  SearchStatus get status => _status;
  SearchStatus _status = SearchStatus.idle;

  ServiceFailure? get failure => _failure;
  ServiceFailure? _failure;

  List<Place> get results => _results;
  List<Place> _results = const [];

  /// The result that Enter picks.
  int get highlighted => _highlighted;
  int _highlighted = 0;

  Timer? _pause;
  int _request = 0;

  void type(String text) {
    final query = text.trim();
    if (query == _query) return;
    _query = query;
    _pause?.cancel();
    _request++;
    _highlighted = 0;
    if (query.length < minLength) {
      _results = const [];
      _status = query.isEmpty ? SearchStatus.idle : SearchStatus.tooShort;
    } else {
      // Earlier results stay visible until the new ones are here.
      _status = SearchStatus.loading;
      _pause = Timer(typingPause, () => unawaited(_load()));
    }
    notifyListeners();
  }

  void clear() => type('');

  void highlightNext(int step) {
    if (_results.isEmpty) return;
    _highlighted = (_highlighted + step) % _results.length;
    notifyListeners();
  }

  /// Searches right away, also for short texts such as "Au", and returns the
  /// place to pick, if there is one.
  Future<Place?> submit() async {
    if (_query.isEmpty) return null;
    if (_status != SearchStatus.done) {
      _pause?.cancel();
      await _load();
    }
    return _status == SearchStatus.done
        ? _results.elementAtOrNull(_highlighted)
        : null;
  }

  Future<void> _load() async {
    final request = ++_request;
    _status = SearchStatus.loading;
    _failure = null;
    notifyListeners();
    try {
      final results = await _client.search(
        _query,
        language: language,
        near: near,
        zoom: zoom,
      );
      if (request != _request) return;
      _results = results;
      _status = SearchStatus.done;
    } on ServiceException catch (error) {
      if (request != _request) return;
      _results = const [];
      _failure = error.failure;
      _status = SearchStatus.failed;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _pause?.cancel();
    _request++;
    super.dispose();
  }
}
