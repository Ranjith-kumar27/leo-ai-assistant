import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/theme/app_colors.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/features/sync/presentation/widgets/encrypted_sync_card.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:leo_ai_assistant/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Settings screen for configuring Leo's name, theme, AI provider, and
/// encrypted API keys stored in Keychain / Android Keystore.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _hasGeminiKey = false;
  bool _hasOpenAiKey = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = ref.read(settingsControllerProvider).userName;
    _refreshKeyStatus();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _refreshKeyStatus() async {
    final notifier = ref.read(settingsControllerProvider.notifier);
    final gemini = await notifier.readApiKey(AiProvider.gemini);
    final openAi = await notifier.readApiKey(AiProvider.openAi);
    if (!mounted) return;
    setState(() {
      _hasGeminiKey = (gemini.valueOrNull ?? '').isNotEmpty;
      _hasOpenAiKey = (openAi.valueOrNull ?? '').isNotEmpty;
    });
  }

  Future<void> _configureApiKey(AiProvider provider) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (_) => _ApiKeyDialog(provider: provider),
    );

    if (saved == null || saved.isEmpty) return;

    final result = await ref
        .read(settingsControllerProvider.notifier)
        .saveApiKey(provider, saved);
    if (!mounted) return;
    await _refreshKeyStatus();
    if (!mounted) return;
    result.fold(
      onSuccess: (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${provider.label} API key saved securely')),
        );
      },
      onFailure: (failure) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  Future<void> _removeApiKey(AiProvider provider) async {
    final result = await ref
        .read(settingsControllerProvider.notifier)
        .deleteApiKey(provider);
    if (!mounted) return;
    await _refreshKeyStatus();
    if (!mounted) return;
    result.fold(
      onSuccess: (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${provider.label} API key removed')),
        );
      },
      onFailure: (failure) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        children: <Widget>[
          Text(l10n.settingsProfile, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      maxLength: 32,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: l10n.settingsNameLabel,
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () async {
                      final result = await notifier.updateUserName(
                        _nameController.text,
                      );
                      if (!context.mounted) return;
                      result.fold(
                        onSuccess: (_) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.settingsNameUpdated)),
                          );
                        },
                        onFailure: (failure) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(failure.message)),
                          );
                        },
                      );
                    },
                    child: Text(l10n.settingsSave),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text(l10n.settingsAiProvider, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: RadioGroup<AiProvider>(
              groupValue: settings.provider,
              onChanged: (value) {
                if (value != null) notifier.setProvider(value);
              },
              child: Column(
                children: <Widget>[
                  for (
                    var i = 0;
                    i < AiProvider.values.length;
                    i++
                  ) ...<Widget>[
                    if (i > 0) const Divider(height: 1),
                    RadioListTile<AiProvider>(
                      value: AiProvider.values[i],
                      title: Text(AiProvider.values[i].label),
                      subtitle: Text(AiProvider.values[i].subtitle),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text(l10n.settingsApiKeys, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: <Widget>[
                _ApiKeyTile(
                  provider: AiProvider.gemini,
                  configured: _hasGeminiKey,
                  onConfigure: () => _configureApiKey(AiProvider.gemini),
                  onDelete: () => _removeApiKey(AiProvider.gemini),
                ),
                const Divider(height: 1),
                _ApiKeyTile(
                  provider: AiProvider.openAi,
                  configured: _hasOpenAiKey,
                  onConfigure: () => _configureApiKey(AiProvider.openAi),
                  onDelete: () => _removeApiKey(AiProvider.openAi),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text(l10n.settingsAppearance, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<ThemePreference>(
            segments: ThemePreference.values
                .map(
                  (pref) => ButtonSegment<ThemePreference>(
                    value: pref,
                    label: Text(pref.label),
                  ),
                )
                .toList(growable: false),
            selected: <ThemePreference>{settings.themePreference},
            onSelectionChanged: (selection) =>
                notifier.setThemePreference(selection.first),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text(l10n.settingsLanguage, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<AppLanguage>(
            segments: AppLanguage.values
                .map(
                  (lang) => ButtonSegment<AppLanguage>(
                    value: lang,
                    label: Text(lang.label),
                  ),
                )
                .toList(growable: false),
            selected: <AppLanguage>{settings.language},
            onSelectionChanged: (selection) =>
                notifier.setLanguage(selection.first),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text(l10n.settingsBehavior, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  title: Text(l10n.settingsAutoCreateTitle),
                  subtitle: Text(l10n.settingsAutoCreateSubtitle),
                  value: settings.autoCreateActions,
                  onChanged: notifier.setAutoCreateActions,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(l10n.settingsStreamingTitle),
                  subtitle: Text(l10n.settingsStreamingSubtitle),
                  value: settings.streamResponses,
                  onChanged: notifier.setStreamResponses,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Speak replies aloud (TTS)'),
                  subtitle: const Text(
                    'Automatically read Leo\'s new replies aloud.',
                  ),
                  value: settings.autoSpeakReplies,
                  onChanged: notifier.setAutoSpeakReplies,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Task due-date reminders'),
                  subtitle: const Text(
                    'Schedule local notifications for open tasks with due dates.',
                  ),
                  value: settings.taskRemindersEnabled,
                  onChanged: (enabled) async {
                    final reminders = ref.read(taskReminderServiceProvider);
                    if (enabled) {
                      final permResult = await reminders.requestPermission();
                      final granted = permResult.valueOrNull ?? false;
                      if (!granted) {
                        await notifier.setTaskRemindersEnabled(false);
                        await reminders.cancelAllReminders();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              permResult.failureOrNull?.message ?? 'Notification permission denied. Enable notifications in system settings.',
                            ),
                          ),
                        );
                        return;
                      }
                      await notifier.setTaskRemindersEnabled(true);
                      await reminders.syncTasks(
                        ref.read(tasksControllerProvider).items,
                        now: ref.read(clockProvider)(),
                      );
                    } else {
                      await notifier.setTaskRemindersEnabled(false);
                      await reminders.cancelAllReminders();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Text(
            'Encrypted Backup & Cloud Sync',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          const EncryptedSyncCard(),
          const SizedBox(height: AppConstants.spaceLg),
          Center(
            child: Text(
              'Leo Personal Assistant · v${AppConstants.appVersion}',
              style: theme.textTheme.labelSmall,
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
        ],
      ),
    );
  }
}

class _ApiKeyTile extends StatelessWidget {
  const _ApiKeyTile({
    required this.provider,
    required this.configured,
    required this.onConfigure,
    required this.onDelete,
  });

  final AiProvider provider;
  final bool configured;
  final VoidCallback onConfigure;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        configured ? Icons.verified_user_rounded : Icons.key_outlined,
        color: configured ? AppColors.success : null,
      ),
      title: Text('${provider.label} API Key'),
      subtitle: Text(configured ? 'Saved in secure storage' : 'Not configured'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextButton(
            onPressed: onConfigure,
            child: Text(configured ? 'Update' : 'Add'),
          ),
          if (configured)
            IconButton(
              tooltip: 'Remove key',
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              color: AppColors.danger,
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}

class _ApiKeyDialog extends StatefulWidget {
  const _ApiKeyDialog({required this.provider});

  final AiProvider provider;

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.provider.label} API key'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Stored encrypted on this device inside iOS Keychain / Android Keystore.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              hintText: widget.provider == AiProvider.gemini
                  ? 'AIza...'
                  : 'sk-...',
              prefixIcon: const Icon(Icons.key_rounded),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save securely'),
        ),
      ],
    );
  }
}
