import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/storage/photo_service.dart';
import '../../../core/widgets/event_artwork.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../catalogue/domain/event.dart';
import '../../catalogue/domain/venue.dart';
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
    'email',
  ];

  static const _categories = [
    'Hackathon',
    'Conference',
    'Workshop',
    'Meetup',
    'Lecture',
    'Other',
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
        'price': event.price > 0 ? '${event.price}' : '',
        'capacity': '${event.capacity ?? ''}',
        'url': event.url ?? '',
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
    final venueName =
        _text('location').isEmpty && _format == 'Online'
            ? 'Online'
            : _text('location');
    final event = Event(
      id: original?.id ?? '',
      title: _text('title'),
      description: _text('description'),
      category: _category,
      startAt: _start,
      endAt: _end,
      venue: Venue(name: venueName, city: _text('city')),
      format: _format,
      price: double.tryParse(_text('price')) ?? 0,
      capacity: int.tryParse(_text('capacity')),
      url: _text('url').isEmpty ? null : _text('url'),
      cover: _cover,
      tags: original?.tags ?? const [],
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
    String? hint,
    bool required = false,
    int lines = 1,
    TextInputType? keyboard,
    TextInputAction? textInputAction,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: _fields[key],
    maxLines: lines,
    keyboardType: keyboard,
    textInputAction:
        textInputAction ??
        (lines > 1 ? TextInputAction.newline : TextInputAction.next),
    onTapOutside: (_) => FocusScope.of(context).unfocus(),
    decoration: InputDecoration(labelText: label, hintText: hint),
    validator:
        validator ??
        (s) =>
            required && (s?.trim().isEmpty ?? true)
                ? 'This field is required.'
                : null,
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EventsNotifier>();
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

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
          title: Text(widget.event == null ? 'New event' : 'Edit event'),
        ),
        body: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 108),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _coverField(scheme),
                    const SizedBox(height: 20),
                    _sectionTitle('Basics'),
                    _field(
                      'title',
                      'Event title',
                      hint: 'e.g. Mobile Craft Workshop',
                      required: true,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      'description',
                      'Description',
                      hint: 'What should attendees expect?',
                      required: true,
                      lines: 4,
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle('Category & format'),
                    DropdownButtonFormField<String>(
                      // Keep Flutter 3.29 compatibility (initialValue added in 3.33).
                      // ignore: deprecated_member_use
                      value:
                          _categories.contains(_category) ? _category : 'Other',
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [
                        for (final v in _categories)
                          DropdownMenuItem(value: v, child: Text(v)),
                      ],
                      onChanged:
                          (v) => setState(() {
                            _category = v ?? 'Other';
                            _dirty = true;
                          }),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Offline', label: Text('Offline')),
                        ButtonSegment(value: 'Online', label: Text('Online')),
                        ButtonSegment(value: 'Hybrid', label: Text('Hybrid')),
                      ],
                      selected: {_format},
                      onSelectionChanged:
                          (selection) => setState(() {
                            _format = selection.first;
                            _dirty = true;
                          }),
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle('Schedule'),
                    _schedule(scheme),
                    const SizedBox(height: 20),
                    _sectionTitle('Location'),
                    _field(
                      'location',
                      _format == 'Online'
                          ? 'Platform or host (optional)'
                          : 'Venue name',
                      hint:
                          _format == 'Online'
                              ? 'Zoom, Google Meet…'
                              : 'Smart.Point, Hub Hall…',
                      validator:
                          (s) =>
                              _format != 'Online' && (s?.trim().isEmpty ?? true)
                                  ? 'Enter a venue for offline or hybrid events.'
                                  : null,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      'city',
                      _format == 'Online' ? 'City (optional)' : 'City',
                      hint: 'Almaty, London…',
                      required: _format != 'Online',
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle('Details & contact'),
                    _field(
                      'url',
                      'Registration / meeting URL',
                      hint: 'https://…',
                      keyboard: TextInputType.url,
                      validator:
                          (s) =>
                              EventRules.url(s, required: _format != 'Offline'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            'price',
                            'Price (KZT)',
                            hint: '0 = free',
                            keyboard: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator:
                                (s) =>
                                    s == null ||
                                            s.isEmpty ||
                                            (double.tryParse(s) ?? -1) >= 0
                                        ? null
                                        : 'Non-negative only.',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _field(
                            'capacity',
                            'Capacity',
                            hint: 'Optional',
                            keyboard: TextInputType.number,
                            validator: (s) => EventRules.capacity(s ?? ''),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _field(
                      'email',
                      'Contact email (optional)',
                      hint: 'you@example.com',
                      keyboard: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      validator:
                          (s) =>
                              s == null ||
                                      s.isEmpty ||
                                      RegExp(
                                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                      ).hasMatch(s)
                                  ? null
                                  : 'Enter a valid email address.',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Submitted events start as pending and go live after review.',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: vm.busy ? null : _save,
                      child:
                          vm.busy
                              ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Text('Saving…'),
                                ],
                              )
                              : Text(
                                widget.event == null
                                    ? 'Submit for review'
                                    : 'Save changes',
                              ),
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

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10, left: 2),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _coverField(ColorScheme scheme) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: EventArtwork(
          seed: 'create',
          cover: _cover,
          height: 156,
          label: widget.event?.title ?? 'Event Cover',
        ),
      ),
      const SizedBox(height: 8),
      Row(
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
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
            label: Text(_cover == null ? 'Add cover' : 'Change cover'),
          ),
          if (_cover != null)
            TextButton(
              onPressed:
                  () => setState(() {
                    _cover = null;
                    _dirty = true;
                  }),
              child: Text('Remove', style: TextStyle(color: scheme.error)),
            ),
        ],
      ),
    ],
  );

  Widget _schedule(ColorScheme scheme) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextFormField(
        key: ValueKey('date-$_start'),
        initialValue: _start.toString().substring(0, 10),
        readOnly: true,
        onTap: _date,
        decoration: const InputDecoration(
          labelText: 'Date',
          suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _time(false),
              icon: const Icon(Icons.schedule_rounded, size: 17),
              label: Text(
                'Start ${TimeOfDay.fromDateTime(_start).format(context)}',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _time(true),
              icon: const Icon(Icons.schedule_rounded, size: 17),
              label: Text(
                'End ${TimeOfDay.fromDateTime(_end).format(context)}',
              ),
            ),
          ),
        ],
      ),
      FormField<void>(
        validator: (_) => EventRules.endTime(_start, _end),
        builder:
            (state) =>
                state.hasError
                    ? Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text(
                        state.errorText ?? '',
                        style: TextStyle(fontSize: 12, color: scheme.error),
                      ),
                    )
                    : const SizedBox.shrink(),
      ),
    ],
  );
}
