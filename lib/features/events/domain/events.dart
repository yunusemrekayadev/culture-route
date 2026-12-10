import 'package:timezone/timezone.dart' as tz;

enum Category { workshop, film, music, exhibition }

enum EventIssue {
  unavailable,
  missing,
  invalid,
  unauthorized,
  conflict,
  storage,
}

sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.issue);
  final EventIssue issue;
}

typedef Names = ({String en, String tr});
String displayName(Names names, String language) =>
    language == 'tr' ? names.tr : names.en;
Names localizedField(Map<String, Object?> map, String prefix) =>
    (en: field(map, '${prefix}_en'), tr: field(map, '${prefix}_tr'));
Map<String, String> nameFields(String prefix, Names names) => {
  '${prefix}_en': names.en,
  '${prefix}_tr': names.tr,
};

Map<String, Object?> object(Object? value) {
  if (value is Map<String, Object?>) return value;
  throw const FormatException('Expected an object');
}

List<Object?> array(Object? value) {
  if (value is List<Object?>) return value;
  throw const FormatException('Expected an array');
}

T field<T>(Map<String, Object?> map, String name) {
  if (map[name] case final T value) return value;
  throw FormatException('Invalid field: $name');
}

class Venue {
  const Venue(this.id, this.name, this.address, this.stepFree);
  factory Venue.fromJson(Map<String, Object?> map) => Venue(
    field(map, 'id'),
    localizedField(map, 'name'),
    localizedField(map, 'address'),
    field(map, 'step_free'),
  );
  final String id;
  final Names name;
  final Names address;
  final bool stepFree;
  Map<String, Object> toJson() => {
    'id': id,
    ...nameFields('name', name),
    ...nameFields('address', address),
    'step_free': stepFree,
  };
}

class CultureEvent {
  const CultureEvent({
    required this.id,
    required this.title,
    required this.summary,
    required this.access,
    required this.startsAt,
    required this.endsAt,
    required this.venue,
    required this.organizer,
    required this.category,
    this.captions = false,
    this.draft = false,
  });

  factory CultureEvent.fromJson(Map<String, Object?> map) {
    final category = Category.values
        .where((item) => item.name == map['category'])
        .firstOrNull;
    final status = field<String>(map, 'status');
    if (category == null || !{'draft', 'published'}.contains(status)) {
      throw const FormatException('Invalid event');
    }
    return CultureEvent(
      id: field(map, 'id'),
      title: localizedField(map, 'title'),
      summary: localizedField(map, 'summary'),
      access: localizedField(map, 'access'),
      startsAt: DateTime.parse(field(map, 'starts_at')).toUtc(),
      endsAt: DateTime.parse(field(map, 'ends_at')).toUtc(),
      venue: Venue.fromJson(object(map['venue'])),
      organizer: localizedField(object(map['organizer']), 'name'),
      category: category,
      captions: field(map, 'captions'),
      draft: status == 'draft',
    );
  }

  final String id;
  final Names title;
  final Names summary;
  final Names access;
  final DateTime startsAt;
  final DateTime endsAt;
  final Venue venue;
  final Names organizer;
  final Category category;
  final bool captions;
  final bool draft;

  Cursor get cursor => (startsAt: startsAt, id: id);

  Map<String, Object> toJson() => {
    'id': id,
    ...nameFields('title', title),
    ...nameFields('summary', summary),
    ...nameFields('access', access),
    'starts_at': startsAt.toIso8601String(),
    'ends_at': endsAt.toIso8601String(),
    'venue': venue.toJson(),
    'organizer': nameFields('name', organizer),
    'category': category.name,
    'captions': captions,
    'status': draft ? 'draft' : 'published',
  };
}

typedef Cursor = ({DateTime startsAt, String id});
typedef CataloguePage = ({
  List<CultureEvent> events,
  List<Venue> venues,
  Cursor? next,
});

int compareCursor(Cursor a, Cursor b) {
  final time = a.startsAt.compareTo(b.startsAt);
  return time == 0 ? a.id.compareTo(b.id) : time;
}

tz.TZDateTime cityDate(DateTime date) =>
    tz.TZDateTime.from(date, tz.getLocation('Europe/Istanbul'));

class EventFilter {
  const EventFilter({
    this.day,
    this.venue,
    this.stepFree = false,
    this.captions = false,
  });
  factory EventFilter.fromJson(Map<String, Object?> map) => EventFilter(
    day: map['day'] == null ? null : DateTime.parse(field(map, 'day')),
    venue: map['venue'] == null ? null : field<String>(map, 'venue'),
    stepFree: field(map, 'stepFree'),
    captions: field(map, 'captions'),
  );
  final DateTime? day;
  final String? venue;
  final bool stepFree;
  final bool captions;

  bool get active => day != null || venue != null || stepFree || captions;
  Map<String, Object?> toJson() => {
    'day': day?.toIso8601String(),
    'venue': venue,
    'stepFree': stepFree,
    'captions': captions,
  };

  ({DateTime start, DateTime? end}) window(DateTime now) {
    final selected = day;
    if (selected == null) return (start: now.toUtc(), end: null);
    final city = tz.getLocation('Europe/Istanbul');
    final start = tz.TZDateTime(
      city,
      selected.year,
      selected.month,
      selected.day,
    ).toUtc();
    final end = tz.TZDateTime(
      city,
      selected.year,
      selected.month,
      selected.day + 1,
    ).toUtc();
    return (start: start.isAfter(now) ? start : now.toUtc(), end: end);
  }

  bool includes(CultureEvent event, DateTime now) {
    final dates = window(now);
    final end = dates.end;
    return !event.draft &&
        !event.startsAt.isBefore(dates.start) &&
        (end == null || event.startsAt.isBefore(end)) &&
        (venue == null || venue == event.venue.id) &&
        (!stepFree || event.venue.stepFree) &&
        (!captions || event.captions);
  }
}

abstract interface class CultureRepository {
  bool get demo;
  Future<Result<CataloguePage>> browse(
    EventFilter filter,
    DateTime now, {
    Cursor? after,
  });
  Future<Result<CultureEvent>> event(String id);
  Future<Result<List<CultureEvent>>> drafts(String token);
  Future<Result<void>> publish(String token, String id);
}

typedef Library = ({
  EventFilter filter,
  List<CultureEvent> recent,
  List<Venue> venues,
  List<CultureEvent> saved,
});

abstract interface class CultureStore {
  Future<Library?> readLibrary();
  Future<void> saveLibrary(Library library);
  Future<String?> readToken();
  Future<void> saveToken(String? token);
}
