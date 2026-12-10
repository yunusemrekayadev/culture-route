import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/events.dart';

class DeviceCultureStore implements CultureStore {
  DeviceCultureStore(this.scope);
  final String scope;
  final _prefs = SharedPreferencesAsync();
  static const _vault = FlutterSecureStorage();
  Future<void> _queue = Future.value();

  @override
  Future<Library?> readLibrary() async {
    final json = await _prefs.getString('catalogue:$scope');
    if (json == null) return null;
    final fields = object(jsonDecode(json));
    List<CultureEvent> events(String name) =>
        array(fields[name])
            .map((row) => CultureEvent.fromJson(object(row)))
            .where((event) => !event.draft)
            .toList();
    return (
      filter: EventFilter.fromJson(object(fields['filter'])),
      recent: events('recent'),
      venues: array(fields['venues'])
          .map((row) => Venue.fromJson(object(row)))
          .toList(),
      saved: events('saved'),
    );
  }

  @override
  Future<void> saveLibrary(Library library) {
    final encoded = jsonEncode({
      'filter': library.filter.toJson(),
      'recent': library.recent
          .where((item) => !item.draft)
          .take(120)
          .map((item) => item.toJson())
          .toList(),
      'venues': library.venues.map((item) => item.toJson()).toList(),
      'saved': library.saved
          .where((item) => !item.draft)
          .map((item) => item.toJson())
          .toList(),
    });
    final saved = _queue.then(
      (_) => _prefs.setString('catalogue:$scope', encoded),
    );
    _queue = saved.catchError((Object _) {
      /* The caller handles its write error. */
    });
    return saved;
  }

  @override
  Future<String?> readToken() => _vault.read(key: 'editor:$scope');

  @override
  Future<void> saveToken(String? token) => token == null
      ? _vault.delete(key: 'editor:$scope')
      : _vault.write(key: 'editor:$scope', value: token);
}
