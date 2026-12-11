import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/storage/photo_service.dart';
import '../../../core/widgets/event_artwork.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../catalogue/domain/event.dart';
import '../../catalogue/domain/venue.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../my_events/domain/event_rules.dart';
import '../../my_events/presentation/events_notifier.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key, this.event, this.onSaved});
  final Event? event;
  final ValueChanged<Event>? onSaved;
  @override
  State<CreateEventScreen> createState() => CreateEventState();
}

class CreateEventState extends State<CreateEventScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  String _category = 'Hackathon', _format = 'Offline';
  String? _cover;
  DateTime _start = DateTime.now().add(const Duration(days: 7)),
      _end = DateTime.now().add(const Duration(days: 7, hours: 2));
  bool _dirty = false, _leaving = false;
  static const _names = [
    'title',
    'description',
    'location',
    'city',
    'price',
    'capacity',
    'url',
    'tags',
    'email',
  ];
  @override
  void initState() {
    super.initState();
    for (final key in _names) {
      _fields[key] =
          TextEditingController()..addListener(() {
            if (!_dirty) setState(() => _dirty = true);
          });
    }
    final event = widget.event;
    if (event != null) {
      final values = {
        'title': event.title,
        'description': event.description,
        'location': event.venue.name,
        'city': event.venue.city,
        'price': '${event.price}',
        'capacity': '${event.capacity ?? ''}',
        'url': event.url ?? '',
        'tags': event.tags.join(', '),
        'email': event.contactEmail,
      };
      for (final key in values.keys) {
        _fields[key]?.text = values[key] ?? '';
      }
      _category = event.category;
      _format = event.format;
      _start = event.startAt.toLocal();
      _end = event.endAt.toLocal();
      _cover = event.cover;
    }
    _dirty = false;
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void discardDraft() {
    for (final c in _fields.values) {
      c.clear();
    }
    setState(() {
      _dirty = false;
      _cover = null;
    });
  }

  Future<bool> canLeave() async =>
      !_dirty ||
      await confirm(
        context,
        'Discard your changes?',
        'Your unsaved event changes will be lost.',
        action: 'Discard',
      );
  Future<void> _date() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    setState(() {
      _start = DateTime(
        date.year,
        date.month,
        date.day,
        _start.hour,
        _start.minute,
      );
      _end = DateTime(date.year, date.month, date.day, _end.hour, _end.minute);
      _dirty = true;
    });
  }

  Future<void> _time(bool end) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(end ? _end : _start),
    );
    if (time == null || !mounted) return;
    setState(() {
      final value = DateTime(
        _start.year,
        _start.month,
        _start.day,
        time.hour,
        time.minute,
      );
      if (end) {
        _end = value;
      } else {
        _start = value;
      }
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final vm = context.read<EventsNotifier>();
    final user = vm.user;
    final original = widget.event;
    final event = Event(
      id: original?.id ?? '',
      title: _text('title'),
      description: _text('description'),
      category: _category,
      startAt: _start,
      endAt: _end,
      venue: Venue(name: _text('location'), city: _text('city')),
      format: _format,
      price: double.tryParse(_text('price')) ?? 0,
      capacity: int.tryParse(_text('capacity')),
      url: _text('url').isEmpty ? null : _text('url'),
      cover: _cover,
      tags: List.unmodifiable(
        _text(
          'tags',
        ).split(',').map((s) => s.trim()).where((s) => s.isNotEmpty),
      ),
      ownerId: original?.ownerId ?? user.id,
      organizer: original?.organizer ?? user.name,
      contactEmail: _text('email'),
      status: original?.status ?? 'pending',
      archived: original?.archived ?? false,
    );
    final saved = await vm.save(event, creating: original == null);
    if (!mounted) return;
    if (saved == null) {
      showFailure(context, vm.error);
      return;
    }
    setState(() {
      _dirty = false;
      _leaving = true;
    });
    if (widget.onSaved != null) {
      for (final c in _fields.values) {
        c.clear();
      }
      setState(() {
        _dirty = false;
        _cover = null;
      });
      widget.onSaved?.call(saved);
    } else {
      Navigator.of(context).pop(saved);
    }
  }

  String _text(String key) => _fields[key]?.text.trim() ?? '';
  Widget _field(
    String key,
    String label, {
    bool required = false,
    int lines = 1,
    TextInputType? keyboard,
    TextInputAction? textInputAction,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: _fields[key],
      maxLines: lines,
      keyboardType: keyboard,
      textInputAction:
          textInputAction ??
          (lines > 1 ? TextInputAction.newline : TextInputAction.next),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(labelText: label),
      validator:
          validator ??
          (s) =>
              required && (s?.trim().isEmpty ?? true)
                  ? 'This field is required.'
                  : null,
    ),
  );
  @override
  Widget build(BuildContext context) => _screen(context);

  Widget _screen(BuildContext context) {
    final user = context.watch<AuthNotifier>().user;
    final vm = context.watch<EventsNotifier>();
    if (!(user?.verified ?? false)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create something great')),
        body: _verification(),
      );
    }
    return PopScope(
      canPop: !_dirty || _leaving,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop && await canLeave() && mounted) {
          setState(() => _leaving = true);
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.event == null ? 'Create an experience' : 'Edit your event',
          ),
        ),
        body: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _intro(),
                    const SizedBox(height: 24),
                    _coverField(),
                    const SizedBox(height: 28),
                    _information(),
                    _schedule(),
                    _registration(vm),
                    const SizedBox(height: 16),
                    const Text(
                      'New events are submitted for moderation. Your organizer identity and existing moderation status are preserved when editing.',
                      style: TextStyle(color: Color(0xFF7B8AA0), height: 1.5),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: vm.busy ? null : _save,
                      icon:
                          vm.busy
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : const Icon(Icons.north_east_rounded),
                      label: Text(
                        vm.busy
                            ? 'Saving…'
                            : widget.event == null
                            ? 'Submit for review'
                            : 'Save changes',
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Big ideas deserve\na full room.',
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      const SizedBox(height: 12),
      const Text(
        'Make your next event the one people talk about.',
        style: TextStyle(color: Color(0xFF7B8AA0)),
      ),
    ],
  );
  Widget _coverField() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: EventArtwork(
          seed: 'create',
          cover: _cover,
          label: 'Your idea.\nYour community.',
        ),
      ),
      Wrap(
        spacing: 8,
        children: [
          TextButton.icon(
            onPressed: () async {
              try {
                final image = await PhotoService().pick(context);
                if (image != null && mounted) {
                  setState(() {
                    _cover = image;
                    _dirty = true;
                  });
                }
              } catch (error) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not import image: $error')),
                  );
                }
              }
            },
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(_cover == null ? 'Choose cover' : 'Change cover'),
          ),
          if (_cover != null)
            TextButton(
              onPressed:
                  () => setState(() {
                    _cover = null;
                    _dirty = true;
                  }),
              child: const Text('Remove'),
            ),
        ],
      ),
    ],
  );
  Widget _information() => Column(
    children: [
      _field('title', 'Event title', required: true),
      _field('description', 'Tell the story', required: true, lines: 4),
      DropdownButtonFormField<String>(
        // Keep Flutter 3.29 compatibility (initialValue added in 3.33).
        // ignore: deprecated_member_use
        value:
            [
                  'Hackathon',
                  'Conference',
                  'Workshop',
                  'Meetup',
                  'Lecture',
                  'Other',
                ].contains(_category)
                ? _category
                : 'Other',
        decoration: const InputDecoration(labelText: 'Category'),
        items: [
          for (final v in [
            'Hackathon',
            'Conference',
            'Workshop',
            'Meetup',
            'Lecture',
            'Other',
          ])
            DropdownMenuItem(value: v, child: Text(v)),
        ],
        onChanged:
            (v) => setState(() {
              _category = v ?? 'Other';
              _dirty = true;
            }),
      ),
      const SizedBox(height: 16),
      _field('tags', 'Topics, separated by commas'),
      DropdownButtonFormField<String>(
        // Keep Flutter 3.29 compatibility (initialValue added in 3.33).
        // ignore: deprecated_member_use
        value: _format,
        decoration: const InputDecoration(labelText: 'Event format'),
        items: [
          for (final v in ['Offline', 'Online', 'Hybrid'])
            DropdownMenuItem(value: v, child: Text(v)),
        ],
        onChanged:
            (v) => setState(() {
              _format = v ?? 'Offline';
              _dirty = true;
            }),
      ),
      const SizedBox(height: 16),
      _field(
        'location',
        'Venue / location',
        validator:
            (s) =>
                _format != 'Online' && (s?.trim().isEmpty ?? true)
                    ? 'Enter a venue for offline or hybrid events.'
                    : null,
      ),
      _field('city', 'City', required: _format != 'Online'),
    ],
  );
  Widget _schedule() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('When it happens', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 16),
      TextFormField(
        key: ValueKey('date-$_start'),
        initialValue: _start.toString().substring(0, 10),
        readOnly: true,
        onTap: _date,
        decoration: const InputDecoration(
          labelText: 'Event date',
          suffixIcon: Icon(Icons.calendar_month_outlined),
        ),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          OutlinedButton.icon(
            onPressed: () => _time(false),
            icon: const Icon(Icons.schedule_rounded),
            label: Text(
              'Starts ${TimeOfDay.fromDateTime(_start).format(context)}',
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => _time(true),
            icon: const Icon(Icons.schedule_rounded),
            label: Text('Ends ${TimeOfDay.fromDateTime(_end).format(context)}'),
          ),
        ],
      ),
      FormField<void>(
        validator: (_) => EventRules.endTime(_start, _end),
        builder:
            (state) =>
                state.hasError
                    ? Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        state.errorText ?? '',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    )
                    : const SizedBox(height: 16),
      ),
    ],
  );
  Widget _registration(EventsNotifier vm) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _field(
        'url',
        'Registration / meeting URL',
        keyboard: TextInputType.url,
        validator: (s) => EventRules.url(s, required: _format != 'Offline'),
      ),
      _field(
        'capacity',
        'Maximum participants (optional)',
        keyboard: TextInputType.number,
        validator: (s) => EventRules.capacity(s ?? ''),
      ),
      _field(
        'price',
        'Price in KZT (empty = free)',
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        validator:
            (s) =>
                s == null || s.isEmpty || (double.tryParse(s) ?? -1) >= 0
                    ? null
                    : 'Enter a non-negative price.',
      ),
      _field(
        'email',
        'Organizer contact email',
        keyboard: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        validator:
            (s) =>
                s == null ||
                        s.isEmpty ||
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)
                    ? null
                    : 'Enter a valid email address.',
      ),
      Text(
        'Organizer: ${vm.user.name}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ],
  );
  Widget _verification() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 64,
            color: Color(0xFF6840E8),
          ),
          const SizedBox(height: 24),
          Text(
            'Great events start\nwith trusted people.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 16),
          const Text(
            'Organizer verification is required before you can submit an event. Your request will be reviewed; this does not automatically grant publishing access.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed:
                context.watch<AuthNotifier>().busy
                    ? null
                    : () async {
                      final auth = context.read<AuthNotifier>();
                      final ok = await auth.verify();
                      if (mounted) {
                        if (ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Verification request submitted.'),
                            ),
                          );
                        } else {
                          showFailure(context, auth.error);
                        }
                      }
                    },
            icon:
                context.watch<AuthNotifier>().busy
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.verified_outlined),
            label: Text(
              context.watch<AuthNotifier>().busy
                  ? 'Submitting…'
                  : 'Request organizer verification',
            ),
          ),
        ],
      ),
    ),
  );
}
