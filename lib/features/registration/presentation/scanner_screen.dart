import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import '../../../core/api/error_message.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../catalogue/domain/event.dart';
import 'registration_notifier.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, required this.event});
  final Event event;
  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  final _controller = MobileScannerController(autoStart: false);
  final _manual = TextEditingController();
  bool _ready = false, _processing = false, _starting = false;
  bool _visible = true, _foreground = true;
  bool _startAfterResume = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Keep Flutter 3.29 compatibility (valuesOf added in 3.35).
    // ignore: deprecated_member_use
    _visible = TickerMode.of(context);
    if (!_visible && _ready) unawaited(_stopCamera());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground && _visible && _startAfterResume && !_starting) {
      _startAfterResume = false;
      unawaited(_start());
    }

    if (!_foreground && _ready) unawaited(_stopCamera());
  }

  Future<void> _stopCamera() async {
    try {
      await _controller.stop();
    } catch (error, stack) {
      if (kDebugMode) {
        developer.log(
          'Camera stop failed',
          error: error,
          stackTrace: stack,
          name: 'camera',
        );
      }
    }
    if (mounted && _ready) setState(() => _ready = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(
      _controller.dispose().catchError((Object error, StackTrace stack) {
        if (kDebugMode) {
          developer.log(
            'Camera cleanup failed',
            error: error,
            stackTrace: stack,
            name: 'camera',
          );
        }
      }),
    );
    _manual.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_starting) return;
    _startAfterResume = false;
    setState(() => _starting = true);
    try {
      final permission = await Permission.camera.request();
      if (!mounted) return;
      if (permission.isGranted) {
        if (!_visible) return;
        if (!_foreground) {
          _startAfterResume = true;
          return;
        }
        setState(() {
          _ready = true;
          _feedback = null;
        });
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        await _controller.start();
        if (!_visible || !_foreground) {
          await _stopCamera();
          return;
        }
        if (mounted && _controller.value.error != null) {
          setState(() {
            _ready = false;
            _feedback =
                'Camera could not start. Try again or enter a QR payload below.';
          });
        }
      } else if (permission.isPermanentlyDenied || permission.isRestricted) {
        await showDialog<void>(
          context: context,
          builder:
              (dialog) => AlertDialog(
                title: const Text('Camera access needed'),
                content: const Text(
                  'Enable camera access in settings to scan tickets.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(dialog);
                      await openAppSettings();
                    },
                    child: const Text('Open settings'),
                  ),
                ],
              ),
        );
      } else {
        setState(
          () =>
              _feedback =
                  'Camera permission denied. You may enter a ticket payload below.',
        );
      }
    } catch (error, stack) {
      if (kDebugMode) {
        developer.log(
          'Camera startup failed',
          error: error,
          stackTrace: stack,
          name: 'camera',
        );
      }
      if (mounted) {
        setState(() {
          _ready = false;
          _feedback =
              'Camera could not start. Try again or enter a QR payload below.';
        });
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _check(String value) async {
    if (_processing) return;
    setState(() => _processing = true);
    final vm = context.read<RegistrationNotifier>();
    final ok = await vm.checkIn(value, widget.event);
    if (mounted) {
      setState(() {
        _processing = false;
        _feedback =
            ok
                ? 'Attendance confirmed. Welcome in!'
                : switch (vm.error) {
                  final failure? => errorMessage(failure),
                  null => 'Could not validate ticket.',
                };
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Attendee check-in')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(widget.event.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 20),
        if (_ready)
          SizedBox(
            height: 330,
            child: MobileScanner(
              controller: _controller,
              onDetect: (capture) {
                final raw = capture.barcodes.firstOrNull?.rawValue;
                if (raw != null &&
                    _feedback == null &&
                    _visible &&
                    _foreground) {
                  _check(raw);
                }
              },
            ),
          )
        else
          FilledButton.icon(
            onPressed: _starting ? null : _start,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(_starting ? 'Opening camera…' : 'Enable scanner'),
          ),
        const SizedBox(height: 20),
        TextField(
          controller: _manual,
          decoration: const InputDecoration(labelText: 'Or enter QR payload'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _processing ? null : () => _check(_manual.text.trim()),
          icon:
              _processing
                  ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.verified_outlined),
          label: Text(_processing ? 'Checking…' : 'Validate ticket'),
        ),
        if (_feedback != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_feedback ?? '', textAlign: TextAlign.center),
          ),
        if (_feedback != null)
          TextButton(
            onPressed: () => setState(() => _feedback = null),
            child: const Text('Scan next ticket'),
          ),
      ],
    ),
  );
}
