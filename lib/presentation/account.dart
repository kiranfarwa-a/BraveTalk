import 'package:flutter/material.dart';

import '../logic/store.dart';
import 'viva_screens.dart';

/// Login, cloud backup and account deletion.
class AccountSection extends StatefulWidget {
  const AccountSection({super.key, required this.store});
  final Store store;

  @override
  State<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<AccountSection> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String> Function() work) async {
    setState(() => _busy = true);
    try {
      final message = await work();
      _password.clear();
      if (mounted) showMessage(context, message);
    } catch (e) {
      if (mounted) showMessage(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String question) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(content: Text(question), actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ]),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final cloud = widget.store.cloud!;
    final email = cloud.email;
    final text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Account and backup', style: text.titleMedium),
      const SizedBox(height: 8),
      if (email == null) ...[
        TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
        const SizedBox(height: 8),
        TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Password (6 or more characters)')),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _busy
              ? null
              : () => _run(() async {
                    await cloud.signIn(_email.text.trim(), _password.text);
                    return 'Signed in';
                  }),
          child: const Text('Sign in'),
        ),
        OutlinedButton(
          onPressed: _busy
              ? null
              : () => _run(() async {
                    await cloud.signUp(_email.text.trim(), _password.text);
                    return 'Account created';
                  }),
          child: const Text('Create account'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => _run(() async {
                    await cloud.resetPassword(_email.text.trim());
                    return 'If this email has an account, a reset link was sent.';
                  }),
          child: const Text('Forgot password'),
        ),
      ] else ...[
        ListTile(leading: const Icon(Icons.account_circle), title: Text(email)),
        FilledButton.icon(
          icon: const Icon(Icons.cloud_upload),
          label: const Text('Back up now'),
          onPressed: _busy
              ? null
              : () => _run(() async {
                    await widget.store.backUp();
                    return 'Backup saved';
                  }),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.cloud_download),
          label: const Text('Restore from cloud'),
          onPressed: _busy
              ? null
              : () async {
                  if (!await _confirm('Cloud copies will replace the same vivas on this phone. Continue?')) return;
                  await _run(() async => 'Restored ${await widget.store.restore()} vivas');
                },
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => _run(() async {
                    await cloud.signOut();
                    return 'Signed out';
                  }),
          child: const Text('Sign out'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () async {
                  if (!await _confirm('Delete your account and cloud backup? Vivas on this phone stay.')) return;
                  await _run(() async {
                    await cloud.deleteAccount();
                    return 'Account deleted';
                  });
                },
          child: const Text('Delete account', style: TextStyle(color: Colors.red)),
        ),
      ],
      if (_busy) const LinearProgressIndicator(),
    ]);
  }
}
