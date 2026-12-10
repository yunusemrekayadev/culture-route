import 'dart:async';
import 'dart:convert';

import 'package:culture_route/core/services.dart';
import 'package:culture_route/features/events/data/demo.dart';
import 'package:culture_route/features/events/data/graphql.dart';
import 'package:culture_route/features/events/domain/events.dart';
import 'package:culture_route/features/events/presentation/editor.dart';
import 'package:culture_route/features/events/presentation/feed.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'support/store.dart';

final now = DateTime.utc(2026, 12, 10, 9);

void main() {
  setUpAll(tz.initializeTimeZones);

  test('Istanbul date matching uses a half-open UTC range', () {
    final filter = EventFilter(day: DateTime.utc(2026, 12, 11));
    final range = filter.window(now);
    expect(range.start, DateTime.utc(2026, 12, 10, 21));
    expect(range.end, DateTime.utc(2026, 12, 11, 21));
    expect(cityDate(range.start).day, 11);
    expect(
      compareCursor(
        (startsAt: range.start, id: 'a'),
        (startsAt: range.start, id: 'b'),
      ),
      lessThan(0),
    );
  });

  test('demo applies venue and accessibility filters and pages only published rows', () async {
    final repo = DemoCultureRepository(now);
    final first = (await repo.browse(
      const EventFilter(),
      now,
    ) as Success<CataloguePage>).value;
    final next = (await repo.browse(
      const EventFilter(),
      now,
      after: first.next,
    ) as Success<CataloguePage>).value;
    expect(
      [...first.events, ...next.events].map((item) => item.id).toSet(),
      hasLength(6),
    );
    expect(first.next!.id, 'late-set');
    expect(next.next, isNull);
    final filtered = (await repo.browse(
      EventFilter(
        venue: 'courtyard',
        day: DateTime.utc(2026, 12, 11),
        captions: true,
        stepFree: true,
      ),
      now,
    ) as Success<CataloguePage>).value;
    expect(filtered.events.map((event) => event.id), ['courtyard-cinema']);
    expect(await repo.event('gallery-preview'), isA<Failure<CultureEvent>>());
    expect(
      CultureEvent.fromJson(first.events.first.toJson()).title.tr,
      'Mavi Kil Atölyesi',
    );
  });

  test('public GraphQL requests use variables and editor tokens stay in authorization headers', () async {
    final demo = DemoCultureRepository(now);
    final sample = (await demo.browse(
      const EventFilter(),
      now,
    ) as Success<CataloguePage>).value;
    final client = MockClient((request) async {
      final body = object(jsonDecode(request.body));
      final query = field<String>(body, 'query');
      if (query.contains('Discover')) {
        expect(request.headers['authorization'], isNull);
        final where = object(object(body['variables'])['where']);
        expect(jsonEncode(where), contains('2026-12-11T21:00:00.000Z'));
        expect(jsonEncode(where), contains('step_free'));
        expect(jsonEncode(where), contains('late-set'));
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'data': {
                'events': [
                  for (final event in sample.events) event.toJson(),
                  sample.events.last.toJson(),
                ],
                'venues': [for (final venue in sample.venues) venue.toJson()],
              },
            }),
          ),
          200,
        );
      }
      expect(request.headers['authorization'], 'Bearer fixture');
      expect(request.headers['x-hasura-role'], 'editor');
      expect(request.body, isNot(contains('fixture')));
      return http.Response(
        '{"errors":[{"extensions":{"code":"invalid-jwt"}}]}',
        200,
      );
    });
    addTearDown(client.close);
    final repo = GraphqlCultureRepository(
      Uri.parse('https://example.test/v1/graphql'),
      client,
    );
    final page = (await repo.browse(
      EventFilter(day: DateTime.utc(2026, 12, 11), stepFree: true),
      now,
      after: sample.next,
    ) as Success<CataloguePage>).value;
    expect(page.events.first.title.tr, 'Mavi Kil Atölyesi');
    expect(page.next!.id, 'late-set');
    final result = await repo.drafts('fixture') as Failure<List<CultureEvent>>;
    expect(result.issue, EventIssue.unauthorized);
  });

  test(
    'offline browsing restores filtered public data and keeps saved events',
    () async {
      final store = MemoryCultureStore();
      final repo = DemoCultureRepository(now);
      final first = _container(repo, store);
      final controller = first.read(feedProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      final event = first.read(feedProvider).events.first;
      await controller.toggleSaved(event);
      first.dispose();

      repo.online = false;
      final restarted = _container(repo, store);
      addTearDown(restarted.dispose);
      final feed = restarted.read(feedProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      expect(restarted.read(feedProvider).isSaved(event.id), isTrue);
      expect(restarted.read(feedProvider).cached, isTrue);
      await feed.refresh(const EventFilter(captions: true));
      expect(restarted.read(feedProvider).events.map((event) => event.id), [
        'courtyard-cinema',
      ]);
      expect(restarted.read(feedProvider).issue, EventIssue.unavailable);
    },
  );

  test(
    'an older GraphQL response cannot replace the selected filter',
    () async {
      final remote = _SlowRepository();
      final container = _container(remote, MemoryCultureStore());
      addTearDown(container.dispose);
      final feed = container.read(feedProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      final change = feed.refresh(const EventFilter(captions: true));
      await change;
      remote.first.complete(
        await remote.demoRepository.browse(const EventFilter(), now),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(feedProvider).filter.captions, isTrue);
      expect(
        container.read(feedProvider).events.every((event) => event.captions),
        isTrue,
      );
    },
  );

  test(
    'editing stays outside the public cache and removes a published draft',
    () async {
      final store = MemoryCultureStore();
      final repo = DemoCultureRepository(now);
      final container = _container(repo, store);
      addTearDown(container.dispose);
      final editor = container.read(editorProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      await editor.signIn('');
      expect(store.token, DemoCultureRepository.demoToken);
      expect(
        container.read(editorProvider).drafts.single.id,
        'gallery-preview',
      );
      expect(store.library, isNull);
      expect(await editor.publish('gallery-preview'), isTrue);
      expect(container.read(editorProvider).drafts, isEmpty);
      expect(await repo.event('gallery-preview'), isA<Success<CultureEvent>>());
      await editor.signOut();
      expect(store.token, isNull);
    },
  );
}

ProviderContainer _container(CultureRepository repo, CultureStore store) =>
    ProviderContainer(
      overrides: [
        cultureRepositoryProvider.overrideWithValue(repo),
        cultureStoreProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
      ],
    );

class _SlowRepository implements CultureRepository {
  final first = Completer<Result<CataloguePage>>();
  final demoRepository = DemoCultureRepository(now);
  @override
  bool get demo => true;
  @override
  Future<Result<CataloguePage>> browse(
    EventFilter filter,
    DateTime now, {
    Cursor? after,
  }) => filter.captions
      ? demoRepository.browse(filter, now, after: after)
      : first.future;
  @override
  Future<Result<CultureEvent>> event(String id) => demoRepository.event(id);
  @override
  Future<Result<List<CultureEvent>>> drafts(String token) =>
      demoRepository.drafts(token);
  @override
  Future<Result<void>> publish(String token, String id) =>
      demoRepository.publish(token, id);
}
