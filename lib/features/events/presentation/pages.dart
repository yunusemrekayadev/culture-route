import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/services.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/events.dart';
import 'feed.dart';
import 'widgets.dart';

class CultureShell extends ConsumerWidget {
  const CultureShell(this.tab, {super.key});
  final int tab;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    final state = ref.watch(feedProvider);
    final controller = ref.read(feedProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          text.app,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: state.loading ? null : controller.refresh,
            icon: const Icon(Icons.refresh),
            tooltip: text.refresh,
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
            tooltip: text.settings,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) =>
            context.go(index == 0 ? '/' : '/saved'),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: text.discover,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bookmark_border),
            selectedIcon: const Icon(Icons.bookmark),
            label: text.saved,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, size) {
          final events = tab == 0 ? state.events : state.saved;
          final cards = [
            for (final event in events)
              EventCard(
                event,
                saved: state.isSaved(event.id),
                onSave: () => controller.toggleSaved(event),
              ),
          ];
          return PageBody(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  tab == 0 ? text.heading : text.saved,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
              ),
              if (tab == 0) _Filters(state),
              if (state.issue case final issue?)
                if (tab == 0 || issue == EventIssue.storage)
                  StatusNotice(
                    state.cached && issue == EventIssue.unavailable
                        ? text.offline
                        : issueText(text, issue),
                  ),
              if (state.loading && tab == 0)
                LinearProgressIndicator(semanticsLabel: text.loading),
              if (cards.isEmpty && (!state.loading || tab == 1))
                Text(tab == 0 ? text.empty : text.emptySaved),
              if (size.maxWidth < 650)
                ...cards
              else
                for (var i = 0; i < cards.length; i += 2)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[i]),
                      const SizedBox(width: 14),
                      Expanded(
                        child: i + 1 < cards.length
                            ? cards[i + 1]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
              if (tab == 0 && state.next != null)
                OutlinedButton(
                  key: const Key('more-events'),
                  onPressed: state.loading ? null : controller.more,
                  child: Text(text.loaded),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters(this.state);
  final FeedState state;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    final filter = state.filter;
    final selectedDay = filter.day;
    final selectedVenue = state.venues
        .where((v) => v.id == filter.venue)
        .firstOrNull;
    final controller = ref.read(feedProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 5,
            children: [
              OutlinedButton.icon(
                key: const Key('date-filter'),
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text(
                  selectedDay == null
                      ? text.anyDay
                      : DateFormat.MMMEd(text.localeName).format(selectedDay),
                ),
                onPressed: () async {
                  final now = cityDate(ref.read(clockProvider)());
                  final today = DateTime(now.year, now.month, now.day);
                  final initial = selectedDay == null
                      ? today
                      : DateTime(
                          selectedDay.year,
                          selectedDay.month,
                          selectedDay.day,
                        );
                  final limit = DateTime(now.year + 2, now.month, now.day);
                  final chosen = await showDatePicker(
                    context: context,
                    initialDate:
                        initial.isBefore(today) || initial.isAfter(limit)
                        ? today
                        : initial,
                    firstDate: today,
                    lastDate: limit,
                    helpText: text.pickDay,
                  );
                  if (chosen != null && context.mounted) {
                    await controller.refresh(
                      EventFilter(
                        day: DateTime.utc(
                          chosen.year,
                          chosen.month,
                          chosen.day,
                        ),
                        venue: filter.venue,
                        stepFree: filter.stepFree,
                        captions: filter.captions,
                      ),
                    );
                  }
                },
              ),
              PopupMenuButton<String>(
                key: const Key('venue-filter'),
                tooltip: text.venue,
                onSelected: (id) => controller.refresh(
                  EventFilter(
                    day: filter.day,
                    venue: id.isEmpty ? null : id,
                    stepFree: filter.stepFree,
                    captions: filter.captions,
                  ),
                ),
                itemBuilder: (context) => [
                  PopupMenuItem(value: '', child: Text(text.allVenues)),
                  for (final v in state.venues)
                    PopupMenuItem(
                      value: v.id,
                      child: Text(textFor(context, v.name)),
                    ),
                ],
                child: Chip(
                  avatar: const Icon(Icons.place_outlined, size: 18),
                  label: Text(
                    selectedVenue != null
                        ? textFor(context, selectedVenue.name)
                        : text.allVenues,
                  ),
                ),
              ),
              FilterChip(
                key: const Key('step-free-filter'),
                label: Text(text.stepFree),
                selected: filter.stepFree,
                onSelected: (value) => controller.refresh(
                  EventFilter(
                    day: filter.day,
                    venue: filter.venue,
                    stepFree: value,
                    captions: filter.captions,
                  ),
                ),
              ),
              FilterChip(
                key: const Key('captions-filter'),
                label: Text(text.captions),
                selected: filter.captions,
                onSelected: (value) => controller.refresh(
                  EventFilter(
                    day: filter.day,
                    venue: filter.venue,
                    stepFree: filter.stepFree,
                    captions: value,
                  ),
                ),
              ),
            ],
          ),
          if (filter.active)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => controller.refresh(const EventFilter()),
                child: Text(text.reset),
              ),
            ),
        ],
      ),
    );
  }
}

class DetailPage extends ConsumerWidget {
  const DetailPage(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    final feed = ref.watch(feedProvider);
    final fetch = ref.watch(eventProvider(id));
    final result = fetch.value;
    final local = feed.find(id);
    final event = switch (result) {
      Success(:final value) => value,
      Failure(issue: EventIssue.missing) => null,
      _ => local,
    };
    return Scaffold(
      appBar: AppBar(title: Text(text.details), leading: routeBack(context)),
      body: PageBody(
        children: [
          if (event != null) ...[
            if (result case Failure()) StatusNotice(text.offline),
            EventInfo(event),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              key: const Key('detail-save'),
              icon: Icon(
                feed.isSaved(id) ? Icons.bookmark : Icons.bookmark_border,
              ),
              onPressed: () =>
                  ref.read(feedProvider.notifier).toggleSaved(event),
              label: Text(feed.isSaved(id) ? text.remove : text.save),
            ),
          ] else if (fetch.isLoading)
            LinearProgressIndicator(semanticsLabel: text.loading)
          else ...[
            StatusNotice(
              issueText(
                text,
                result is Failure<CultureEvent>
                    ? result.issue
                    : EventIssue.unavailable,
              ),
            ),
            OutlinedButton(
              onPressed: () => ref.invalidate(eventProvider(id)),
              child: Text(text.retry),
            ),
          ],
        ],
      ),
    );
  }
}
