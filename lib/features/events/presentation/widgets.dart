import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/events.dart';

String textFor(BuildContext context, Names names) =>
    displayName(names, Localizations.localeOf(context).languageCode);

String dateFor(BuildContext context, DateTime date) =>
    DateFormat.MMMEd(Localizations.localeOf(context).languageCode)
        .format(cityDate(date));

String timesFor(BuildContext context, CultureEvent event) {
  final formatter = DateFormat.Hm(Localizations.localeOf(context).languageCode);
  return '${formatter.format(cityDate(event.startsAt))}–${formatter.format(cityDate(event.endsAt))}';
}

String categoryName(AppLocalizations text, Category category) =>
    switch (category) {
      Category.workshop => text.workshop,
      Category.film => text.film,
      Category.music => text.music,
      Category.exhibition => text.exhibition,
    };

String issueText(AppLocalizations text, EventIssue issue) => switch (issue) {
  EventIssue.unavailable => text.unavailable,
  EventIssue.missing => text.missing,
  EventIssue.invalid => text.invalid,
  EventIssue.unauthorized => text.notAuthorized,
  EventIssue.conflict => text.conflict,
  EventIssue.storage => text.storage,
};

class PageBody extends StatelessWidget {
  const PageBody({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: children,
        ),
      ),
    ),
  );
}

class StatusNotice extends StatelessWidget {
  const StatusNotice(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(Icons.info_outline, color: colors.onSecondaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EventPhoto extends StatelessWidget {
  const EventPhoto(this.category, {super.key, this.aspectRatio = 1.78});
  final Category category;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: aspectRatio,
    child: LayoutBuilder(
      builder: (context, size) => Stack(
        children: [
          Positioned(
            left: -(category.index % 2) * size.maxWidth,
            top: -(category.index ~/ 2) * size.maxHeight,
            width: size.maxWidth * 2,
            height: size.maxHeight * 2,
            child: Image.asset(
              'assets/event-photos.png',
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    ),
  );
}

class EventCard extends StatelessWidget {
  const EventCard(
    this.event, {
    required this.saved,
    required this.onSave,
    super.key,
  });
  final CultureEvent event;
  final bool saved;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    return Card(
      key: ValueKey('event-${event.id}'),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => context.push('/event/${event.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EventPhoto(event.category),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${categoryName(strings, event.category)} · ${dateFor(context, event.startsAt)}',
                        style: typography.labelLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        textFor(context, event.title),
                        style: typography.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        textFor(context, event.venue.name),
                        style: typography.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 9,
                    runSpacing: 4,
                    children: [
                      if (event.venue.stepFree)
                        _Feature(Icons.accessible_forward, strings.stepFree),
                      if (event.captions)
                        _Feature(
                          Icons.closed_caption_outlined,
                          strings.captions,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  key: ValueKey('save-${event.id}'),
                  tooltip: saved ? strings.remove : strings.save,
                  icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                  onPressed: onSave,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Icon(icon, size: 16),
        ),
        TextSpan(text: ' $label'),
      ],
    ),
    style: Theme.of(context).textTheme.labelMedium,
  );
}

class EventInfo extends StatelessWidget {
  const EventInfo(this.event, {super.key});
  final CultureEvent event;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context)!;
    final styles = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(categoryName(text, event.category), style: styles.labelLarge),
        Text(
          textFor(context, event.title),
          style: styles.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${dateFor(context, event.startsAt)} · ${timesFor(context, event)} · ${text.cityTime}',
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: EventPhoto(event.category),
        ),
        const SizedBox(height: 16),
        Text(textFor(context, event.summary), style: styles.bodyLarge),
        const SizedBox(height: 14),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.place_outlined),
          title: Text(textFor(context, event.venue.name)),
          subtitle: Text(textFor(context, event.venue.address)),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.groups_outlined),
          title: Text(text.organizer),
          subtitle: Text(textFor(context, event.organizer)),
        ),
        const Divider(height: 26),
        Text(
          text.access,
          style: styles.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            _Feature(
              Icons.accessible_forward,
              event.venue.stepFree ? text.stepFree : text.noStepFree,
            ),
            _Feature(
              Icons.closed_caption_outlined,
              event.captions ? text.captions : text.noCaptions,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(textFor(context, event.access)),
      ],
    );
  }
}

BackButton routeBack(BuildContext context) => BackButton(
  onPressed: () {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  },
);
