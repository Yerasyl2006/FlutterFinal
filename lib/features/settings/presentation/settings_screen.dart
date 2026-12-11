import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/storage/photo_service.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../about/presentation/about_screen.dart';
import '../../auth/presentation/auth_notifier.dart';
import 'settings_notifier.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final settings = context.watch<SettingsNotifier>();
    final auth = context.watch<AuthNotifier>();
    return Scaffold(
      appBar: AppBar(title: const Text('Make yourself at home')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text('Your account', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Edit profile'),
            subtitle: Text(auth.user?.name ?? ''),
            onTap: () => _edit(context),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Change profile photo'),
            subtitle: const Text('Choose from gallery or take a photo'),
            onTap: auth.busy ? null : () => _photo(context),
          ),
          const Divider(height: 32),
          Text(
            'Your preferences',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark mode'),
            value: settings.dark,
            onChanged: (v) => context.read<SettingsNotifier>().setDark(v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            // Keep Flutter 3.29 compatibility (initialValue added in 3.33).
            // ignore: deprecated_member_use
            value: settings.category,
            decoration: const InputDecoration(
              labelText: 'Default Explore category',
            ),
            items: [
              for (final value in [
                '',
                'Hackathon',
                'Conference',
                'Workshop',
                'Meetup',
                'Lecture',
                'Other',
              ])
                DropdownMenuItem(
                  value: value,
                  child: Text(value.isEmpty ? 'All categories' : value),
                ),
            ],
            onChanged:
                (v) => context.read<SettingsNotifier>().setCategory(v ?? ''),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Event updates preference'),
            subtitle: const Text(
              'Saved on this device. Push delivery requires backend setup.',
            ),
            value: settings.notifications,
            onChanged:
                (v) => context.read<SettingsNotifier>().setNotifications(v),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Your privacy'),
            trailing: const Icon(Icons.north_east_rounded),
            onTap:
                () => showDialog<void>(
                  context: context,
                  builder:
                      (dialog) => AlertDialog(
                        title: const Text('Your privacy matters'),
                        content: const SingleChildScrollView(
                          child: Text(
                            'Qadam stores your session token in secure device storage. Preferences and demo community data stay on your device. Live mode sends only the fields needed by the configured HTTPS service.\n\nQR tickets contain random registration identifiers, never names or email addresses. Do not share your personal ticket.\n\nYou can remove a profile photo, delete your own events and sign out. The live service operator must provide their retention and account-deletion policy before deployment.',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialog),
                            child: const Text('Got it'),
                          ),
                        ],
                      ),
                ),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About Qadam Events'),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    settings: const RouteSettings(name: Routes.about),
                    builder: (_) => const AboutScreen(),
                  ),
                ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed:
                auth.busy
                    ? null
                    : () async {
                      if (!await confirm(
                            context,
                            'Sign out?',
                            'Your saved device preferences will stay here.',
                            action: 'Sign out',
                          ) ||
                          !context.mounted) {
                        return;
                      }
                      final state = context.read<AuthNotifier>();
                      await state.logout();
                      if (context.mounted) showFailure(context, state.error);
                    },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final user = context.read<AuthNotifier>().user;
    if (user == null) return;
    final controller = TextEditingController(text: user.name);
    final result = await showDialog<String>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            title: const Text('Your profile'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Full name'),
              maxLength: 80,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (controller.text.trim().isNotEmpty) {
                    Navigator.pop(dialog, controller.text.trim());
                  }
                },
                child: const Text('Save'),
              ),
            ],
          ),
    );
    controller.dispose();
    if (result == null || !context.mounted) return;
    final state = context.read<AuthNotifier>();
    await state.update(user.copyWith(name: result));
    if (context.mounted) showFailure(context, state.error);
  }

  Future<void> _photo(BuildContext context) async {
    final camera = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder:
          (sheet) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () => Navigator.pop(sheet, false),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take a photo'),
                  onTap: () => Navigator.pop(sheet, true),
                ),
              ],
            ),
          ),
    );
    if (camera == null || !context.mounted) return;
    try {
      final path = await PhotoService().pick(context, camera: camera);
      if (path == null || !context.mounted) return;
      final state = context.read<AuthNotifier>();
      final user = state.user;
      if (user != null) {
        await state.update(user.copyWith(photo: path));
        if (context.mounted) showFailure(context, state.error);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save photo: $error')));
      }
    }
  }
}
