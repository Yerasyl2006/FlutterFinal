import 'package:flutter/material.dart';
import '../../../core/storage/location_lookup_result.dart';
import '../../../core/storage/location_service.dart';
import '../domain/kindred_country.dart';

class ExploreLocationSelection {
  const ExploreLocationSelection({
    this.city = '',
    this.country = '',
    this.usingCurrentLocation = false,
  });

  final String city;
  final String country;
  final bool usingCurrentLocation;
}

Future<ExploreLocationSelection?> showExploreLocationSheet(
  BuildContext context, {
  required String currentCity,
  required String currentCountry,
  required List<KindredCountry> countries,
  LocationService locationService = const LocationService(),
}) => showModalBottomSheet<ExploreLocationSelection>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder:
      (sheet) => _LocationSheetContent(
        currentCity: currentCity,
        currentCountry: currentCountry,
        countries: countries,
        locationService: locationService,
      ),
);

class _LocationSheetContent extends StatefulWidget {
  const _LocationSheetContent({
    required this.currentCity,
    required this.currentCountry,
    required this.countries,
    required this.locationService,
  });

  final String currentCity;
  final String currentCountry;
  final List<KindredCountry> countries;
  final LocationService locationService;

  @override
  State<_LocationSheetContent> createState() => _LocationSheetContentState();
}

class _LocationSheetContentState extends State<_LocationSheetContent> {
  late final TextEditingController _cityController;
  String _selectedCountry = '';
  bool _locating = false;
  LocationLookupResult? _lookupError;

  static const _quickCities = [
    ('Almaty', 'KZ'),
    ('Astana', 'KZ'),
    ('London', 'GB'),
    ('Berlin', 'DE'),
    ('Lagos', 'NG'),
  ];

  @override
  void initState() {
    super.initState();
    _cityController = TextEditingController(text: widget.currentCity);
    _selectedCountry = widget.currentCountry;
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _lookupError = null;
    });
    final result = await widget.locationService.detectCurrentCity();
    if (!mounted) return;
    setState(() => _locating = false);
    if (result.hasLocation) {
      Navigator.pop(
        context,
        ExploreLocationSelection(
          city: result.city,
          country: result.country,
          usingCurrentLocation: true,
        ),
      );
    } else {
      setState(() => _lookupError = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Location', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: scheme.primary.withValues(alpha: 0.12),
                child:
                    _locating
                        ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.primary,
                          ),
                        )
                        : Icon(Icons.near_me_rounded, color: scheme.primary),
              ),
              title: const Text(
                'Use current location',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Uses your device location only if permission is granted',
                style: TextStyle(fontSize: 12),
              ),
              onTap: _locating ? null : _useCurrentLocation,
            ),
            if (_lookupError != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _lookupError?.message ??
                          'Location unavailable. Select a city manually.',
                      style: const TextStyle(fontSize: 13),
                    ),
                    if (_lookupError?.status ==
                            LocationStatus.permanentlyDenied ||
                        _lookupError?.status == LocationStatus.denied)
                      TextButton(
                        onPressed: widget.locationService.openSettings,
                        child: const Text('Open settings'),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _cityController,
              textInputAction: TextInputAction.done,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              decoration: const InputDecoration(
                labelText: 'Manual city',
                hintText: 'Almaty, London, Berlin…',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
            ),
            if (widget.countries.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                // Keep Flutter 3.29 compatibility (initialValue added in 3.33).
                // ignore: deprecated_member_use
                value:
                    widget.countries.any((c) => c.code == _selectedCountry)
                        ? _selectedCountry
                        : '',
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Country'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('All countries'),
                  ),
                  for (final country in widget.countries)
                    DropdownMenuItem(
                      value: country.code,
                      child: Text('${country.name} (${country.code})'),
                    ),
                ],
                onChanged:
                    (value) => setState(() => _selectedCountry = value ?? ''),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Everywhere'),
                  onPressed:
                      () => Navigator.pop(
                        context,
                        const ExploreLocationSelection(),
                      ),
                ),
                for (final (city, code) in _quickCities)
                  ActionChip(
                    label: Text('$city, $code'),
                    onPressed:
                        () => Navigator.pop(
                          context,
                          ExploreLocationSelection(city: city, country: code),
                        ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed:
                  () => Navigator.pop(
                    context,
                    ExploreLocationSelection(
                      city: _cityController.text.trim(),
                      country: _selectedCountry,
                    ),
                  ),
              child: const Text('Apply location'),
            ),
          ],
        ),
      ),
    );
  }
}
