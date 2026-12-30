import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/theme/app_colors.dart';
import 'package:leo_ai_assistant/features/sync/presentation/controllers/sync_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Opt-in zero-knowledge encrypted backup & Firebase cloud sync controls.
class EncryptedSyncCard extends ConsumerWidget {
  const EncryptedSyncCard({super.key});

  Future<void> _setPassphrase(BuildContext context, WidgetRef ref) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => const _TextEntryDialog(
        title: 'Encryption passphrase',
        description: 'Used to encrypt your tasks, notes, and chats with AES-256-GCM before backup or upload. Stored securely on this device.',
        hintText: 'At least 6 characters',
        obscureText: true,
        confirmLabel: 'Save passphrase',
      ),
    );
    if (value == null || value.isEmpty) return;
    final result = await ref
        .read(syncControllerProvider.notifier)
        .savePassphrase(value);
    if (!context.mounted) return;
    final message = result.fold(
      onSuccess: (_) => 'Encryption passphrase saved.',
      onFailure: (failure) => failure.message,
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    final result = await ref
        .read(syncControllerProvider.notifier)
        .exportEncryptedBackup();
    if (!context.mounted) return;
    await result.fold<Future<void>>(
      onSuccess: (payload) async {
        await Clipboard.setData(ClipboardData(text: payload));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Encrypted backup copied to clipboard.'),
          ),
        );
      },
      onFailure: (failure) async {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  Future<void> _importBackup(BuildContext context, WidgetRef ref) async {
    final raw = await showDialog<String>(
      context: context,
      builder: (_) => const _TextEntryDialog(
        title: 'Restore encrypted backup',
        description: 'Paste the encrypted JSON backup. It will be decrypted locally using your saved passphrase.',
        hintText: '{"version":1,...}',
        maxLines: 5,
        confirmLabel: 'Restore',
      ),
    );
    if (raw == null || raw.isEmpty) return;
    final result = await ref
        .read(syncControllerProvider.notifier)
        .importEncryptedBackup(raw);
    if (!context.mounted) return;
    final message = result.fold(
      onSuccess: (_) => 'Encrypted backup restored.',
      onFailure: (failure) => failure.message,
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signInDialog(BuildContext context, WidgetRef ref) async {
    final credentials = await showDialog<_AuthCredentials>(
      context: context,
      builder: (_) => const _FirebaseAuthDialog(),
    );
    if (credentials == null) return;
    final result = await ref
        .read(syncControllerProvider.notifier)
        .signIn(
          email: credentials.email,
          password: credentials.password,
          createAccount: credentials.createAccount,
        );
    if (!context.mounted) return;
    final message = result.fold(
      onSuccess: (_) => credentials.createAccount
          ? 'Firebase account created.'
          : 'Signed in to Firebase.',
      onFailure: (failure) => failure.message,
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncControllerProvider);
    final notifier = ref.read(syncControllerProvider.notifier);

    return Card(
      child: Column(
        children: <Widget>[
          ListTile(
            leading: Icon(
              syncState.hasPassphrase
                  ? Icons.enhanced_encryption_rounded
                  : Icons.lock_outline_rounded,
              color: syncState.hasPassphrase ? AppColors.success : null,
            ),
            title: const Text('Encryption passphrase'),
            subtitle: Text(
              syncState.hasPassphrase
                  ? 'AES-256-GCM passphrase configured'
                  : 'Required for encrypted backup & sync',
            ),
            trailing: TextButton(
              onPressed: syncState.isBusy
                  ? null
                  : () => _setPassphrase(context, ref),
              child: Text(syncState.hasPassphrase ? 'Change' : 'Set'),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Export encrypted backup'),
            subtitle: const Text('Copies encrypted snapshot to clipboard'),
            trailing: TextButton(
              onPressed: syncState.isBusy
                  ? null
                  : () => _exportBackup(context, ref),
              child: const Text('Export'),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Restore encrypted backup'),
            subtitle: const Text('Decrypts and replaces local data'),
            trailing: TextButton(
              onPressed: syncState.isBusy
                  ? null
                  : () => _importBackup(context, ref),
              child: const Text('Restore'),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              syncState.isSignedIn
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined,
              color: syncState.isSignedIn ? AppColors.success : null,
            ),
            title: const Text('Firebase cloud sync'),
            subtitle: Text(
              !syncState.firebaseConfigured
                  ? 'Supply FIREBASE_PROJECT_ID & FIREBASE_API_KEY at build time to enable.'
                  : syncState.isSignedIn
                  ? 'Signed in as ${syncState.signedInEmail}'
                  : 'Optional — only encrypted data is uploaded.',
            ),
            trailing: !syncState.firebaseConfigured
                ? null
                : syncState.isSignedIn
                ? TextButton(
                    onPressed: syncState.isBusy ? null : notifier.signOut,
                    child: const Text('Sign out'),
                  )
                : TextButton(
                    onPressed: syncState.isBusy
                        ? null
                        : () => _signInDialog(context, ref),
                    child: const Text('Sign in'),
                  ),
          ),
          if (syncState.firebaseConfigured && syncState.isSignedIn) ...<Widget>[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: syncState.isBusy
                          ? null
                          : () async {
                              final result = await notifier.syncNow(
                                pullFirst: true,
                              );
                              if (!context.mounted) return;
                              final msg = result.fold(
                                onSuccess: (_) => 'Cloud sync complete.',
                                onFailure: (f) => f.message,
                              );
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(msg)));
                            },
                      icon: const Icon(Icons.sync_rounded, size: 18),
                      label: const Text('Sync now'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Delete cloud copy',
                    color: AppColors.danger,
                    onPressed: syncState.isBusy
                        ? null
                        : () async {
                            final result = await notifier.deleteCloudCopy();
                            if (!context.mounted) return;
                            final msg = result.fold(
                              onSuccess: (_) => 'Cloud copy deleted.',
                              onFailure: (f) => f.message,
                            );
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(msg)));
                          },
                    icon: const Icon(Icons.delete_forever_outlined),
                  ),
                ],
              ),
            ),
          ],
          if (syncState.statusMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  syncState.statusMessage!,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TextEntryDialog extends StatefulWidget {
  const _TextEntryDialog({
    required this.title,
    required this.description,
    required this.hintText,
    required this.confirmLabel,
    this.obscureText = false,
    this.maxLines = 1,
  });

  final String title;
  final String description;
  final String hintText;
  final String confirmLabel;
  final bool obscureText;
  final int maxLines;

  @override
  State<_TextEntryDialog> createState() => _TextEntryDialogState();
}

class _TextEntryDialogState extends State<_TextEntryDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.description,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            obscureText: widget.obscureText,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(hintText: widget.hintText),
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
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _AuthCredentials {
  const _AuthCredentials({
    required this.email,
    required this.password,
    required this.createAccount,
  });

  final String email;
  final String password;
  final bool createAccount;
}

class _FirebaseAuthDialog extends StatefulWidget {
  const _FirebaseAuthDialog();

  @override
  State<_FirebaseAuthDialog> createState() => _FirebaseAuthDialogState();
}

class _FirebaseAuthDialogState extends State<_FirebaseAuthDialog> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _createAccount = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_createAccount ? 'Create sync account' : 'Firebase sign in'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Create new account'),
            value: _createAccount,
            onChanged: (value) =>
                setState(() => _createAccount = value ?? false),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            _AuthCredentials(
              email: _email.text.trim(),
              password: _password.text,
              createAccount: _createAccount,
            ),
          ),
          child: Text(_createAccount ? 'Sign up' : 'Sign in'),
        ),
      ],
    );
  }
}
