import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/env.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});
  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String _version = 'Loading…';
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() => _version = '${info.version} (${info.buildNumber})');
      }
    } catch (error) {
      if (mounted) setState(() => _version = 'Version unavailable: $error');
    }
  }

  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About Qadam')),
    body: ListView(
      padding: const EdgeInsets.all(28),
      children: [
        const Icon(
          Icons.north_east_rounded,
          size: 80,
          color: Color(0xFF6840E8),
        ),
        const SizedBox(height: 20),
        Text(
          'Qadam Events',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        const Text(
          'Find your people. Take your next step.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        ListTile(
          title: const Text('Version / build'),
          subtitle: Text(_version),
        ),
        ListTile(
          title: const Text('Build mode'),
          subtitle: Text(
            kReleaseMode
                ? 'Release'
                : kProfileMode
                ? 'Profile'
                : 'Debug',
          ),
        ),
        ListTile(
          title: const Text('Environment'),
          subtitle: Text(
            '${Env.name} · ${Env.useFakes ? 'offline demo repositories' : 'live HTTPS repositories'}',
          ),
        ),
        const ListTile(
          title: Text('Catalogue source'),
          subtitle: Text('Kindred Events (via Qadam backend)'),
        ),
        ListTile(
          title: const Text('Weather API host'),
          subtitle: Text(Env.weatherHost),
        ),
        ListTile(
          title: const Text('Collection API host'),
          subtitle: Text(
            Env.backendHost.isEmpty ? 'Not configured' : Env.backendHost,
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed:
              () => showLicensePage(
                context: context,
                applicationName: 'Qadam Events',
                applicationVersion: _version,
              ),
          child: const Text('Open-source licences'),
        ),
      ],
    ),
  );
}
