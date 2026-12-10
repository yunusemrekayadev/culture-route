import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services.dart';
import '../domain/events.dart';

final feedProvider = NotifierProvider<FeedController, FeedState>(
  FeedController.new,
);
final eventProvider = FutureProvider.autoDispose
    .family<Result<CultureEvent>, String>(
      (ref, id) => ref.watch(cultureRepositoryProvider).event(id),
    );

class FeedState {
  const FeedState({
    this.filter = const EventFilter(),
    this.events = const [],
    this.venues = const [],
    this.saved = const [],
    this.next,
    this.loading = false,
    this.cached = false,
    this.issue,
  });
  final EventFilter filter;
  final List<CultureEvent> events;
  final List<Venue> venues;
  final List<CultureEvent> saved;
  final Cursor? next;
  final bool loading;
  final bool cached;
  final EventIssue? issue;

  CultureEvent? find(String id) =>
      [...events, ...saved].where((event) => event.id == id).firstOrNull;
  bool isSaved(String id) => saved.any((event) => event.id == id);
}

class FeedController extends Notifier<FeedState> {
  late CultureRepository _repository;
  late CultureStore _store;
  late DateTime Function() _clock;
  int _request = 0;
  bool _saving = false;
  Library? _last;
  DateTime? _queryTime;

  @override
  FeedState build() {
    _repository = ref.watch(cultureRepositoryProvider);
    _store = ref.watch(cultureStoreProvider);
    _clock = ref.watch(clockProvider);
    unawaited(Future<void>.microtask(_load));
    return const FeedState(loading: true);
  }

  Future<void> _load() async {
    if (!ref.mounted) return;
    Library? library;
    try {
      library = await _store.readLibrary();
    } on Exception {
      // Public cache data can be recovered with the next successful request.
    }
    if (!ref.mounted) return;
    _last = library;
    if (library != null) {
      state = FeedState(
        filter: library.filter,
        events: library.recent,
        venues: library.venues,
        saved: library.saved,
        cached: true,
      );
    }
    await refresh();
  }

  Future<void> refresh([EventFilter? filter]) => _fetch(filter ?? state.filter);

  Future<void> more() async {
    final cursor = state.next;
    if (state.loading || cursor == null) return;
    await _fetch(state.filter, after: cursor);
  }

  Future<void> _fetch(EventFilter filter, {Cursor? after}) async {
    final request = ++_request;
    final now = (after == null ? _clock() : _queryTime) ?? _clock();
    final existing = state.events;
    final oldFilter = state.filter.toJson();
    final filtersMatch = filter.toJson().entries.every(
      (pair) => oldFilter[pair.key] == pair.value,
    );
    state = FeedState(
      filter: filter,
      events: filtersMatch ? existing : const [],
      venues: state.venues,
      saved: state.saved,
      loading: true,
      cached: state.cached,
    );
    final result = await _repository.browse(filter, now, after: after);
    if (!ref.mounted || request != _request) return;
    switch (result) {
      case Failure(:final issue):
        final baseline = after != null || filtersMatch && existing.isNotEmpty
            ? existing
            : _last?.recent ?? const <CultureEvent>[];
        final fallback = baseline
            .where((event) => filter.includes(event, now))
            .toList();
        state = FeedState(
          filter: filter,
          events: fallback,
          venues: state.venues,
          saved: state.saved,
          next: after,
          cached: fallback.isNotEmpty,
          issue: issue,
        );
      case Success(:final value):
        _queryTime = now;
        final byId = {
          if (after != null)
            for (final event in existing) event.id: event,
          for (final event in value.events) event.id: event,
        };
        final saved = state.saved
            .map((event) => byId[event.id] ?? event)
            .toList();
        state = FeedState(
          filter: filter,
          events: byId.values.toList(),
          venues: value.venues,
          saved: saved,
          next: value.next,
        );
        _last = (
          filter: filter,
          recent: state.events,
          venues: state.venues,
          saved: saved,
        );
        await _persist(_last!);
    }
  }

  Future<void> toggleSaved(CultureEvent event) async {
    if (_saving || event.draft) return;
    _saving = true;
    final previous = state.saved;
    final saved = state.isSaved(event.id)
        ? previous.where((item) => item.id != event.id).toList()
        : [event, ...previous];
    _setSaved(saved);
    final library =
        _last ??
        (
          filter: state.filter,
          recent: state.events,
          venues: state.venues,
          saved: previous,
        );
    _last = (
      filter: library.filter,
      recent: library.recent,
      venues: library.venues,
      saved: saved,
    );
    if (!await _persist(_last!) && ref.mounted) {
      _setSaved(previous, issue: EventIssue.storage);
    }
    _saving = false;
  }

  void _setSaved(List<CultureEvent> saved, {EventIssue? issue}) {
    state = FeedState(
      filter: state.filter,
      events: state.events,
      venues: state.venues,
      saved: saved,
      next: state.next,
      loading: state.loading,
      cached: state.cached,
      issue: issue ?? state.issue,
    );
  }

  Future<bool> _persist(Library library) async {
    try {
      await _store.saveLibrary(library);
      return true;
    } on Exception {
      return false;
    }
  }
}
