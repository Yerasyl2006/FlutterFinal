import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/widgets/event_artwork.dart';
import '../../../core/widgets/event_card.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../catalogue/domain/event.dart';
import '../../community/domain/community_item.dart';
import '../../registration/presentation/registration_notifier.dart';
import '../../registration/presentation/ticket_screen.dart';

Future<void> showReelInfoSheet(
  BuildContext context, {
  required CommunityItem reel,
  Event? event,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (sheet) => _ReelInfoSheet(reel: reel, event: event),
);

class _ReelInfoSheet extends StatelessWidget {
  const _ReelInfoSheet({required this.reel, required this.event});

  final CommunityItem reel;
  final Event? event;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = event;
    return DraggableScrollableSheet(
      initialChildSize: item == null ? 0.42 : 0.56,
      minChildSize: 0.34,
      maxChildSize: 0.88,
      expand: false,
      builder:
          (context, scrollController) => Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      MediaQuery.paddingOf(context).bottom + 24,
                    ),
                    children:
                        item == null
                            ? _localSummary(context, scheme)
                            : _eventSummary(context, scheme, item),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  List<Widget> _localSummary(BuildContext context, ColorScheme scheme) => [
    Text(reel.author, style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 8),
    Text(
      reel.text,
      style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5),
    ),
    const SizedBox(height: 16),
    Text(
      reel.media ?? '',
      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
    ),
  ];

  List<Widget> _eventSummary(
    BuildContext context,
    ColorScheme scheme,
    Event item,
  ) {
    final reg = context.watch<RegistrationNotifier>();
    final ticket = reg.forEvent(item.id);
    final location = [
      item.venue.name,
      if (item.venue.locationLabel.isNotEmpty)
        item.venue.locationLabel
      else
        item.venue.city,
    ].where((s) => s.trim().isNotEmpty).join(' · ');

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 84,
              height: 84,
              child: EventArtwork(seed: item.id, cover: item.cover, height: 84),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.category.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'By ${item.organizer}',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _metaRow(
        context,
        Icons.calendar_today_outlined,
        item.tags.contains('Date TBA')
            ? 'Date to be announced'
            : '${eventDate(item)} ${item.startAt.toLocal().year}',
      ),
      if (location.isNotEmpty) ...[
        const SizedBox(height: 8),
        _metaRow(context, Icons.location_on_outlined, location),
      ],
      const SizedBox(height: 14),
      Text(
        item.description,
        style: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: scheme.onSurface.withValues(alpha: 0.88),
        ),
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                openEvent(context, item);
              },
              child: const Text('View event'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed:
                  reg.busy || !item.published
                      ? null
                      : () async {
                        final vm = context.read<RegistrationNotifier>();
                        final value = ticket ?? await vm.register(item);
                        if (!context.mounted) return;
                        if (value != null) {
                          Navigator.pop(context);
                          await Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              settings: const RouteSettings(
                                name: Routes.ticket,
                              ),
                              builder:
                                  (_) => TicketScreen(
                                    event: item,
                                    registration: value,
                                  ),
                            ),
                          );
                        } else {
                          showFailure(context, vm.error);
                        }
                      },
              icon:
                  reg.busy
                      ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : Icon(
                        ticket != null
                            ? Icons.qr_code_2_rounded
                            : Icons.confirmation_number_outlined,
                        size: 18,
                      ),
              label: Text(
                ticket != null
                    ? 'Ticket'
                    : item.published
                    ? 'Register'
                    : 'Pending',
              ),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _metaRow(BuildContext context, IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
