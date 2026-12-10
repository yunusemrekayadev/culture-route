import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services.dart';
import '../data/demo.dart';
import '../domain/events.dart';
import 'feed.dart';

final editorProvider = NotifierProvider<EditorController, EditorState>(
  EditorController.new,
);

class EditorState {
  const EditorState({
    this.token,
    this.drafts = const [],
    this.busy = false,
    this.issue,
  });
  final String? token;
  final List<CultureEvent> drafts;
  final bool busy;
  final EventIssue? issue;
}

class EditorController extends Notifier<EditorState> {
  late CultureRepository _repo;
  late CultureStore _store;
  bool get demo => _repo.demo;

  @override
  EditorState build() {
    _repo = ref.watch(cultureRepositoryProvider);
    _store = ref.watch(cultureStoreProvider);
    unawaited(Future<void>.microtask(_restore));
    return const EditorState(busy: true);
  }

  Future<void> _restore() async {
    if (!ref.mounted) return;
    String? token;
    try {
      token = await _store.readToken();
    } on Exception {
      if (ref.mounted) state = const EditorState(issue: EventIssue.storage);
      return;
    }
    if (!ref.mounted) return;
    state = EditorState(token: token);
    if (token != null) await refresh();
  }

  Future<void> signIn(String entered) async {
    if (state.busy) return;
    final token = demo ? DemoCultureRepository.demoToken : entered.trim();
    if (!demo &&
        (token.length > 4096 ||
            !RegExp(r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$')
                .hasMatch(token))) {
      state = const EditorState(issue: EventIssue.invalid);
      return;
    }
    await _load(token, save: true);
  }

  Future<void> refresh() async {
    final token = state.token;
    if (token == null || state.busy) return;
    await _load(token, save: false);
  }

  Future<void> _load(String token, {required bool save}) async {
    state = EditorState(token: save ? null : token, busy: true);
    final result = await _repo.drafts(token);
    if (!ref.mounted) return;
    switch (result) {
      case Success(:final value):
        if (save) {
          try {
            await _store.saveToken(token);
          } on Exception {
            if (ref.mounted) {
              state = const EditorState(issue: EventIssue.storage);
            }
            return;
          }
        }
        if (ref.mounted) state = EditorState(token: token, drafts: value);
      case Failure(:final issue):
        if (issue == EventIssue.unauthorized && !save) {
          await _clear(issue);
        } else {
          state = EditorState(token: save ? null : token, issue: issue);
        }
    }
  }

  Future<bool> publish(String id) async {
    final token = state.token;
    if (state.busy || token == null) return false;
    final previous = state.drafts;
    if (!previous.any((event) => event.id == id)) return false;
    state = EditorState(token: token, drafts: previous, busy: true);
    final result = await _repo.publish(token, id);
    if (!ref.mounted) return false;
    switch (result) {
      case Success():
        state = EditorState(
          token: token,
          drafts: previous.where((event) => event.id != id).toList(),
        );
        unawaited(ref.read(feedProvider.notifier).refresh());
        return true;
      case Failure(:final issue):
        if (issue == EventIssue.unauthorized) {
          await _clear(issue);
        } else {
          state = EditorState(token: token, drafts: previous, issue: issue);
        }
        return false;
    }
  }

  Future<void> signOut() async {
    if (!state.busy) await _clear();
  }

  Future<void> _clear([EventIssue? issue]) async {
    state = const EditorState(busy: true);
    try {
      await _store.saveToken(null);
      if (ref.mounted) state = EditorState(issue: issue);
    } on Exception {
      if (ref.mounted) state = const EditorState(issue: EventIssue.storage);
    }
  }
}
