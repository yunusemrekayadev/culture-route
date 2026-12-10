import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../features/events/data/demo.dart';
import '../features/events/data/device.dart';
import '../features/events/data/graphql.dart';
import '../features/events/domain/events.dart';

class AppConfig {
  const AppConfig(this.endpoint);
  final Uri? endpoint;

  static AppConfig fromEnvironment() {
    const mode = String.fromEnvironment(
      'CULTURE_BACKEND',
      defaultValue: 'demo',
    );
    const value = String.fromEnvironment('CULTURE_GRAPHQL_URL');
    if (mode == 'demo') return const AppConfig(null);
    final uri = Uri.tryParse(value);
    if (mode != 'hasura' ||
        uri == null ||
        uri.host.isEmpty ||
        uri.path.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !(uri.scheme == 'https' ||
            (kDebugMode &&
                uri.scheme == 'http' &&
                {'localhost', '127.0.0.1', '10.0.2.2'}.contains(uri.host)))) {
      throw const FormatException('Invalid GraphQL endpoint');
    }
    return AppConfig(uri);
  }
}

final configProvider = Provider((ref) => const AppConfig(null));
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final cultureRepositoryProvider = Provider<CultureRepository>((ref) {
  final endpoint = ref.watch(configProvider).endpoint;
  if (endpoint == null) {
    return DemoCultureRepository(ref.watch(clockProvider)());
  }
  final client = http.Client();
  ref.onDispose(client.close);
  return GraphqlCultureRepository(endpoint, client);
});
final cultureStoreProvider = Provider<CultureStore>(
  (ref) => DeviceCultureStore(
    ref.watch(configProvider).endpoint?.toString() ?? 'demo',
  ),
);
