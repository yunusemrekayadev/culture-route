import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/events.dart';

const pageSize = 3;
const _fragment = '''
fragment EventFields on events {
  id title_en title_tr summary_en summary_tr access_en access_tr starts_at ends_at
  category captions status
  venue { id name_en name_tr address_en address_tr step_free }
  organizer { name_en name_tr }
}
''';

class GraphqlCultureRepository implements CultureRepository {
  const GraphqlCultureRepository(this.endpoint, this.client);
  final Uri endpoint;
  final http.Client client;

  @override
  bool get demo => false;

  @override
  Future<Result<CataloguePage>> browse(
    EventFilter filter,
    DateTime now, {
    Cursor? after,
  }) {
    final dates = filter.window(now);
    final where = <Map<String, Object>>[
      {
        'status': {'_eq': 'published'},
      },
      {
        'starts_at': {
          '_gte': dates.start.toIso8601String(),
          if (dates.end != null) '_lt': dates.end!.toIso8601String(),
        },
      },
      if (filter.venue case final venue?)
        {
          'venue_id': {'_eq': venue},
        },
      if (filter.stepFree)
        {
          'venue': {
            'step_free': {'_eq': true},
          },
        },
      if (filter.captions)
        {
          'captions': {'_eq': true},
        },
      if (after != null)
        {
          '_or': [
            {
              'starts_at': {'_gt': after.startsAt.toIso8601String()},
            },
            {
              'starts_at': {'_eq': after.startsAt.toIso8601String()},
              'id': {'_gt': after.id},
            },
          ],
        },
    ];
    return _query(
      r'''
      query Discover($where: events_bool_exp!, $limit: Int!) {
        events(where: $where, order_by: [{starts_at: asc}, {id: asc}], limit: $limit) { ...EventFields }
        venues(order_by: {id: asc}) { id name_en name_tr address_en address_tr step_free }
      }
      '''
      '$_fragment',
      {
        'where': {'_and': where},
        'limit': pageSize + 1,
      },
      (data) {
        final rows = _events(data);
        final visible = rows.take(pageSize).toList(growable: false);
        return (
          events: visible,
          venues: array(data['venues'])
              .map((row) => Venue.fromJson(object(row)))
              .toList(growable: false),
          next: rows.length > pageSize ? visible.last.cursor : null,
        );
      },
    );
  }

  @override
  Future<Result<CultureEvent>> event(String id) => _query(
    r'''
    query EventDetails($id: String!) {
      events(where: {id: {_eq: $id}}, limit: 1) { ...EventFields }
    }
    '''
    '$_fragment',
    {'id': id},
    (data) {
      final row = _events(data).firstOrNull;
      if (row == null) throw const _GraphqlProblem(EventIssue.missing);
      return row;
    },
  );

  @override
  Future<Result<List<CultureEvent>>> drafts(String token) => _query(
    '''
    query EditorDrafts {
      events(where: {status: {_eq: "draft"}}, order_by: [{starts_at: asc}, {id: asc}], limit: 50) { ...EventFields }
    }
    '''
    '$_fragment',
    const {},
    _events,
    token: token,
  );

  @override
  Future<Result<void>> publish(String token, String id) => _query<void>(
    r'''
    mutation Publish($id: String!) {
      update_events(where: {id: {_eq: $id}, status: {_eq: "draft"}}, _set: {status: "published"}) {
        affected_rows
      }
    }
    ''',
    {'id': id},
    (data) {
      if (object(data['update_events'])['affected_rows'] != 1) {
        throw const _GraphqlProblem(EventIssue.conflict);
      }
    },
    token: token,
  );

  List<CultureEvent> _events(Map<String, Object?> data) =>
      array(data['events'])
          .map((row) => CultureEvent.fromJson(object(row)))
          .toList(growable: false);

  Future<Result<T>> _query<T>(
    String query,
    Map<String, Object?> variables,
    T Function(Map<String, Object?>) parse, {
    String? token,
  }) async {
    try {
      final request = http.Request('POST', endpoint)
        ..followRedirects = false
        ..headers.addAll({
          'Content-Type': 'application/json',
          if (token != null) ...{
            'Authorization': 'Bearer $token',
            'X-Hasura-Role': 'editor',
          },
        })
        ..body = jsonEncode({'query': query, 'variables': variables});
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 401 || response.statusCode == 403) {
        return const Failure(EventIssue.unauthorized);
      }
      if (response.statusCode != 200) {
        return const Failure(EventIssue.unavailable);
      }
      final decoded = object(jsonDecode(utf8.decode(response.bodyBytes)));
      if (decoded['errors'] case final List<Object?> errors
          when errors.isNotEmpty) {
        final details = object(object(errors.first)['extensions']);
        return Failure(switch (details['code']) {
          'invalid-jwt' ||
          'jwt-missing-role-claims' ||
          'access-denied' ||
          'permission-error' => EventIssue.unauthorized,
          'validation-failed' || 'parse-failed' => EventIssue.invalid,
          _ => EventIssue.unavailable,
        });
      }
      return Success(parse(object(decoded['data'])));
    } on _GraphqlProblem catch (error) {
      return Failure(error.issue);
    } on Exception {
      return const Failure(EventIssue.unavailable);
    }
  }
}

class _GraphqlProblem implements Exception {
  const _GraphqlProblem(this.issue);
  final EventIssue issue;
}
