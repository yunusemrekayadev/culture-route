import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/events.dart';
import 'editor.dart';
import 'widgets.dart';

class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key});
  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends ConsumerState<EditorPage> {
  final _token = TextEditingController();

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final input = _token.text;
    _token.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    await ref.read(editorProvider.notifier).signIn(input);
  }

  Future<void> _preview(CultureEvent event) async {
    final text = AppLocalizations.of(context)!;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .9,
        child: PageBody(
          children: [
            Text(text.draft, style: Theme.of(context).textTheme.labelLarge),
            EventInfo(event),
            const SizedBox(height: 14),
            Text(text.confirmPublish),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('confirm-publish'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(text.publish),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await ref.read(editorProvider.notifier).publish(event.id);
    if (ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text.published)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editorProvider);
    final controller = ref.read(editorProvider.notifier);
    final text = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(text.editor),
        leading: routeBack(context),
        actions: [
          if (state.token != null) ...[
            IconButton(
              tooltip: text.refresh,
              icon: const Icon(Icons.refresh),
              onPressed: state.busy ? null : controller.refresh,
            ),
            IconButton(
              tooltip: text.signOut,
              icon: const Icon(Icons.logout),
              onPressed: state.busy ? null : controller.signOut,
            ),
          ],
        ],
      ),
      body: PageBody(
        children: [
          if (state.issue case final issue?)
            StatusNotice(issueText(text, issue)),
          if (state.busy) LinearProgressIndicator(semanticsLabel: text.loading),
          if (state.token == null && !state.busy) ...[
            const SizedBox(height: 12),
            const Center(child: CultureMark(size: 72)),
            const SizedBox(height: 16),
            Text(
              text.editorSubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            if (!controller.demo) ...[
              Text(text.editorHint),
              const SizedBox(height: 12),
              TextField(
                key: const Key('editor-token'),
                controller: _token,
                obscureText: true,
                maxLength: 4096,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: text.editorToken,
                  prefixIcon: const Icon(Icons.vpn_key_outlined),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
            ],
            FilledButton.icon(
              key: const Key('open-editor'),
              style: FilledButton.styleFrom(minimumSize: const Size(64, 54)),
              onPressed: _signIn,
              icon: const Icon(Icons.login_rounded),
              label: Text(controller.demo ? text.demoEditor : text.signIn),
            ),
          ],
          if (state.token != null) ...[
            Text(text.drafts, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 10),
            if (!state.busy && state.issue == null && state.drafts.isEmpty)
              Text(text.noDrafts),
            for (final item in state.drafts)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  key: ValueKey('draft-${item.id}'),
                  contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .tertiaryContainer,
                    child: Icon(
                      Icons.edit_calendar_outlined,
                      color: Theme.of(context).colorScheme.onTertiaryContainer,
                    ),
                  ),
                  title: Text(
                    textFor(context, item.title),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  subtitle: Text(dateFor(context, item.startsAt)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: state.busy ? null : () => _preview(item),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    final appearance = ref.watch(appearanceProvider);
    final settings = ref.read(appearanceProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(text.settings), leading: routeBack(context)),
      body: PageBody(
        children: [
          SectionCard(
            icon: Icons.tune_rounded,
            title: text.preferences,
            children: [
              DropdownButtonFormField<ThemeMode>(
                initialValue: appearance.theme,
                decoration: InputDecoration(
                  labelText: text.appearance,
                  prefixIcon: const Icon(Icons.palette_outlined),
                ),
                borderRadius: BorderRadius.circular(16),
                items: [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text(text.system),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text(text.light),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text(text.dark),
                  ),
                ],
                onChanged: (value) async {
                  if (value != null &&
                      !await settings.setTheme(value) &&
                      context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(text.storage)));
                  }
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: appearance.language,
                decoration: InputDecoration(
                  labelText: text.language,
                  prefixIcon: const Icon(Icons.translate_rounded),
                ),
                borderRadius: BorderRadius.circular(16),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'tr', child: Text('Türkçe')),
                ],
                onChanged: (value) async {
                  if (value != null &&
                      !await settings.setLanguage(value) &&
                      context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(text.storage)));
                  }
                },
              ),
            ],
          ),
          SectionCard(
            icon: Icons.campaign_outlined,
            title: text.organizers,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_calendar_outlined),
                title: Text(text.editor),
                subtitle: Text(text.editorSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/editor'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
