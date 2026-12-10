import 'package:timezone/timezone.dart' as tz;

import '../domain/events.dart';
import 'graphql.dart' show pageSize;

class DemoCultureRepository implements CultureRepository {
  DemoCultureRepository(DateTime now) : _events = _fixtures(now);
  static const demoToken = 'culture-route-demo-editor';
  final List<CultureEvent> _events;
  bool online = true;

  @override
  bool get demo => true;
  @override
  Future<Result<CataloguePage>> browse(
    EventFilter filter,
    DateTime now, {
    Cursor? after,
  }) async {
    if (!online) return const Failure(EventIssue.unavailable);
    final rows =
        _events
            .where(
              (event) =>
                  filter.includes(event, now) &&
                  (after == null || compareCursor(event.cursor, after) > 0),
            )
            .toList()
          ..sort((a, b) => compareCursor(a.cursor, b.cursor));
    final page = rows.take(pageSize).toList();
    return Success((
      events: page,
      venues: _venues,
      next: rows.length > pageSize ? page.last.cursor : null,
    ));
  }

  @override
  Future<Result<CultureEvent>> event(String id) async {
    if (!online) return const Failure(EventIssue.unavailable);
    final match = _events
        .where((event) => event.id == id && !event.draft)
        .firstOrNull;
    return match == null ? const Failure(EventIssue.missing) : Success(match);
  }

  @override
  Future<Result<List<CultureEvent>>> drafts(String token) async =>
      token != demoToken
      ? const Failure(EventIssue.unauthorized)
      : Success(_events.where((event) => event.draft).toList());

  @override
  Future<Result<void>> publish(String token, String id) async {
    if (token != demoToken) return const Failure(EventIssue.unauthorized);
    final index = _events.indexWhere((event) => event.id == id && event.draft);
    if (index == -1) return const Failure(EventIssue.conflict);
    _events[index] = CultureEvent.fromJson({
      ..._events[index].toJson(),
      'status': 'published',
    });
    return const Success(null);
  }
}

const _venues = [
  Venue(
    'pier',
    (en: 'Pier Arts House', tr: 'İskele Sanat Evi'),
    (en: 'Kadıköy, Istanbul', tr: 'Kadıköy, İstanbul'),
    true,
  ),
  Venue(
    'courtyard',
    (en: 'The Courtyard', tr: 'Avlu'),
    (en: 'Karaköy, Istanbul', tr: 'Karaköy, İstanbul'),
    true,
  ),
  Venue(
    'hill',
    (en: 'Hill Room', tr: 'Tepe Salonu'),
    (en: 'Beyoğlu, Istanbul', tr: 'Beyoğlu, İstanbul'),
    false,
  ),
];

List<CultureEvent> _fixtures(DateTime now) {
  final today = cityDate(now);
  return [
    _sample(
      today,
      'blue-clay',
      (en: 'Blue Clay Studio', tr: 'Mavi Kil Atölyesi'),
      (
        en: 'Glaze a small ceramic bowl and learn how color changes in the kiln. All materials are provided.',
        tr: 'Küçük bir seramik kâseyi sırlayın ve fırında rengin nasıl değiştiğini öğrenin. Tüm malzemeler sağlanır.',
      ),
      0,
      1,
      11,
      Category.workshop,
    ),
    _sample(
      today,
      'courtyard-cinema',
      (en: 'Courtyard Cinema', tr: 'Avlu Sineması'),
      (
        en: 'Watch an evening of short films in an open-air courtyard.',
        tr: 'Açık hava avlusunda kısa film seçkisi izleyin.',
      ),
      1,
      1,
      19,
      Category.film,
      captions: true,
    ),
    _sample(
      today,
      'late-set',
      (en: 'Late Set Jazz', tr: 'Gece Cazı'),
      (
        en: 'A small trio plays contemporary jazz in a listening room.',
        tr: 'Küçük bir üçlü, dinleti salonunda çağdaş caz çalar.',
      ),
      2,
      2,
      20,
      Category.music,
    ),
    _sample(
      today,
      'open-gallery',
      (en: 'Open Gallery', tr: 'Açık Galeri'),
      (
        en: 'Explore a neighborhood exhibition of sculpture and color.',
        tr: 'Renk ve heykel üzerine bir mahalle sergisini keşfedin.',
      ),
      0,
      3,
      14,
      Category.exhibition,
    ),
    _sample(
      today,
      'small-screen',
      (en: 'Short Films in the City', tr: 'Kentte Kısa Filmler'),
      (
        en: 'Discover three short stories from the waterfront.',
        tr: 'Kıyı çevresinde geçen üç kısa öyküyü keşfedin.',
      ),
      1,
      5,
      18,
      Category.film,
      captions: true,
    ),
    _sample(
      today,
      'hands-on',
      (en: 'Clay for Beginners', tr: 'Başlangıç Seramiği'),
      (
        en: 'Try simple ceramic forms with guidance from the studio team.',
        tr: 'Atölye ekibinin yardımıyla basit seramik formlar deneyin.',
      ),
      0,
      7,
      12,
      Category.workshop,
    ),
    _sample(
      today,
      'gallery-preview',
      (en: 'Gallery Preview', tr: 'Galeri Ön Gösterimi'),
      (
        en: 'Preview the next exhibition before public opening.',
        tr: 'Sıradaki sergiyi halka açılmadan önce görün.',
      ),
      0,
      4,
      15,
      Category.exhibition,
      draft: true,
    ),
  ];
}

CultureEvent _sample(
  tz.TZDateTime today,
  String id,
  Names title,
  Names summary,
  int venue,
  int days,
  int hour,
  Category category, {
  bool captions = false,
  bool draft = false,
}) {
  final start = tz.TZDateTime(
    today.location,
    today.year,
    today.month,
    today.day + days,
    hour,
  ).toUtc();
  return CultureEvent(
    id: id,
    title: title,
    summary: summary,
    access: venue == 2
        ? (
            en: 'The room is reached by stairs. There is no lift.',
            tr: 'Salona merdivenle çıkılır. Asansör yoktur.',
          )
        : (
            en: 'Use the street-level entrance.',
            tr: 'Sokak seviyesindeki girişi kullanın.',
          ),
    startsAt: start,
    endsAt: start.add(const Duration(hours: 2)),
    venue: _venues[venue],
    organizer: venue == 1
        ? (en: 'Street Screen Society', tr: 'Sokak Sineması Topluluğu')
        : (en: 'Civic Arts Collective', tr: 'Kent Sanat Kolektifi'),
    category: category,
    captions: captions,
    draft: draft,
  );
}
