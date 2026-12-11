import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme.dart';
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
        borderRadius: BorderRadius.circular(16),
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: colors.onSecondaryContainer,
            ),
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
    final palette = context.culture;
    final tint = palette.category(event.category);
    return Card(
      key: ValueKey('event-${event.id}'),
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => context.push('/event/${event.id}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    EventPhoto(event.category),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: _DateBadge(event.startsAt),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: _CategoryPill(event.category, onPhoto: true),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        textFor(context, event.title),
                        style: typography.titleLarge?.copyWith(
                          letterSpacing: -.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded, size: 16, color: tint),
                          const SizedBox(width: 6),
                          Text(
                            '${dateFor(context, event.startsAt)} · ${timesFor(context, event)}',
                            style: typography.labelLarge?.copyWith(color: tint),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.place_outlined,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              textFor(context, event.venue.name),
                              style: typography.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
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
                IconButton.filledTonal(
                  key: ValueKey('save-${event.id}'),
                  tooltip: saved ? strings.remove : strings.save,
                  isSelected: saved,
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

class _DateBadge extends StatelessWidget {
  const _DateBadge(this.date);
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final local = cityDate(date);
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: Container(
        width: 52,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              DateFormat.MMM(language).format(local).toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: context.culture.accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              DateFormat.d(language).format(local),
              style: theme.textTheme.titleLarge?.copyWith(height: 1.1),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill(this.category, {this.onPhoto = false});
  final Category category;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tint = context.culture.category(category);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onPhoto
            ? theme.colorScheme.surfaceContainerLowest
            : tint.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(categoryIcon(category), size: 14, color: tint),
            const SizedBox(width: 5),
            Text(
              categoryName(text, category),
              style: theme.textTheme.labelMedium?.copyWith(
                color: tint,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData categoryIcon(Category category) => switch (category) {
  Category.workshop => Icons.palette_outlined,
  Category.film => Icons.movie_outlined,
  Category.music => Icons.music_note_outlined,
  Category.exhibition => Icons.museum_outlined,
};

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.label, {this.available = true});
  final IconData icon;
  final String label;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = available
        ? context.culture.access
        : theme.colorScheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: tint),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded card with an icon-led title for grouping related content.
class SectionCard extends StatelessWidget {
  const SectionCard({required this.children, this.icon, this.title, super.key});
  final IconData? icon;
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title case final title?) ...[
              Row(
                children: [
                  if (icon case final icon?) ...[
                    Icon(icon, size: 20, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

/// The app mark: a compass rose on the Bosphorus gradient.
class CultureMark extends StatelessWidget {
  const CultureMark({this.size = 34, super.key});
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.culture;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: palette.hero,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        Icons.explore_rounded,
        color: palette.accent,
        size: size * 0.58,
      ),
    );
  }
}

class EventInfo extends StatelessWidget {
  const EventInfo(this.event, {super.key});
  final CultureEvent event;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final styles = theme.textTheme;
    final tint = context.culture.category(event.category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: EventPhoto(event.category),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: _CategoryPill(event.category),
        ),
        const SizedBox(height: 10),
        Text(
          textFor(context, event.title),
          style: styles.headlineMedium?.copyWith(letterSpacing: -.8),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(Icons.schedule_rounded, size: 18, color: tint),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${dateFor(context, event.startsAt)} · ${timesFor(context, event)} · ${text.cityTime}',
                style: styles.titleSmall?.copyWith(color: tint),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          icon: Icons.notes_rounded,
          title: text.about,
          children: [
            Text(
              textFor(context, event.summary),
              style: styles.bodyLarge?.copyWith(height: 1.45),
            ),
          ],
        ),
        SectionCard(
          icon: Icons.place_outlined,
          title: text.where,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.place_outlined,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              title: Text(textFor(context, event.venue.name)),
              subtitle: Text(textFor(context, event.venue.address)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.secondaryContainer,
                child: Icon(
                  Icons.groups_outlined,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
              title: Text(text.organizer),
              subtitle: Text(textFor(context, event.organizer)),
            ),
          ],
        ),
        SectionCard(
          icon: Icons.accessibility_new_rounded,
          title: text.access,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Feature(
                  Icons.accessible_forward,
                  event.venue.stepFree ? text.stepFree : text.noStepFree,
                  available: event.venue.stepFree,
                ),
                _Feature(
                  Icons.closed_caption_outlined,
                  event.captions ? text.captions : text.noCaptions,
                  available: event.captions,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              textFor(context, event.access),
              style: styles.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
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
