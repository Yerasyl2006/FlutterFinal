import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../catalogue/domain/event.dart';
import '../../chat/presentation/chat_screen.dart';
import '../domain/registration.dart';
import '../domain/registered_event.dart';

class TicketScreen extends StatelessWidget {
  const TicketScreen({
    super.key,
    required this.event,
    required this.registration,
  });
  final Event event;
  final Registration registration;
  RegisteredEvent get ticket => RegisteredEvent.join(registration, [event]);
  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your next experience')),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF6840E8),
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'You’re on the list.',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(ticket.title, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(16),
                    child: QrImageView(data: registration.payload, size: 220),
                  ),
                  const SizedBox(height: 20),
                  Text('${eventDate(event)} · ${event.venue.city}'),
                  const SizedBox(height: 12),
                  const Text(
                    'Show this QR code at the entrance.\nKeep your ticket private.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF7B8AA0)),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            settings: const RouteSettings(name: Routes.chat),
                            builder: (_) => ChatScreen(event: event),
                          ),
                        ),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('Meet the group'),
                  ),
                  TextButton.icon(
                    onPressed:
                        () => shareText(
                          context,
                          'I’m joining ${event.title} on ${eventDate(event)}. ${event.url ?? ''}',
                        ),
                    icon: const Icon(Icons.ios_share),
                    label: const Text('Invite a friend'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
