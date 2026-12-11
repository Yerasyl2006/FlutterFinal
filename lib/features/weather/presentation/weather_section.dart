import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/ui_actions.dart';
import '../../catalogue/domain/event.dart';
import '../domain/daily_weather.dart';
import '../domain/weather_forecast.dart';
import '../domain/weather_repository.dart';
import 'weather_notifier.dart';

class WeatherSection extends StatefulWidget {
  const WeatherSection({super.key, required this.event});
  final Event event;

  @override
  State<WeatherSection> createState() => _WeatherSectionState();
}

class _WeatherSectionState extends State<WeatherSection> {
  late final WeatherNotifier _vm;

  @override
  void initState() {
    super.initState();
    _vm = WeatherNotifier(context.read<WeatherRepository>());
    unawaited(_load());
  }

  Future<void> _load() => _vm.loadForEvent(
    city: widget.event.venue.city,
    country: widget.event.venue.country ?? widget.event.venue.countryName,
    timezone: widget.event.timezone,
  );

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.event.venue.city.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: ListenableBuilder(
        listenable: _vm,
        builder:
            (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _weatherIcon(_vm.forecast?.weatherCode ?? 0),
                      size: 20,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Weather in ${widget.event.venue.city}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AsyncView(
                  busy: _vm.busy,
                  error: _vm.error,
                  empty: _vm.forecast == null,
                  retry: _load,
                  emptyTitle: 'Weather unavailable',
                  emptyText: 'No forecast data was returned for this venue.',
                  emptyLabel: 'Reload weather',
                  child: _forecastBody(context),
                ),
              ],
            ),
      ),
    );
  }

  Widget _forecastBody(BuildContext context) {
    final forecast = _vm.forecast;
    if (forecast == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final scope = forecast.scopeFor(widget.event.startAt);
    final day = forecast.dayFor(widget.event.startAt);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (forecast.stale)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Showing cached weather while offline.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ),
        Text(
          'Timezone: ${forecast.timezone}',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        switch (scope) {
          EventWeatherScope.today => _todayView(context, forecast, day),
          EventWeatherScope.forecastDay when day != null => _futureDayView(
            context,
            day,
          ),
          EventWeatherScope.beyondHorizon ||
          EventWeatherScope.forecastDay => const Text(
            'Forecast is only available within 16 days of today. Check back closer to the event date.',
          ),
          EventWeatherScope.past => const Text(
            'This event date is in the past; live forecast is unavailable.',
          ),
        },
        if ((scope == EventWeatherScope.today ||
                scope == EventWeatherScope.forecastDay) &&
            forecast.days.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'Daily outlook',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: forecast.days.take(7).length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = forecast.days[index];
                final highlighted = day?.dateKey == item.dateKey;
                return _dailyTile(context, item, highlighted);
              },
            ),
          ),
        ],
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => openLink(context, 'https://open-meteo.com/'),
          child: Text(
            'Weather data by Open-Meteo',
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurfaceVariant,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  Widget _todayView(
    BuildContext context,
    WeatherForecast forecast,
    DailyWeather? day,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              _weatherIcon(forecast.weatherCode),
              size: 28,
              color: scheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${forecast.currentTemperature.toStringAsFixed(1)}°C · ${WeatherForecast.conditionLabel(forecast.weatherCode)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _metricPill(
              context,
              Icons.thermostat_outlined,
              'Feels like ${forecast.apparentTemperature.toStringAsFixed(1)}°C',
            ),
            _metricPill(
              context,
              Icons.water_drop_outlined,
              'Humidity ${forecast.humidity}%',
            ),
            _metricPill(
              context,
              Icons.air_rounded,
              'Wind ${forecast.windSpeed.toStringAsFixed(1)} km/h',
            ),
            if (day != null) ...[
              _metricPill(
                context,
                Icons.swap_vert_rounded,
                'High ${day.tempMax.toStringAsFixed(1)}° / Low ${day.tempMin.toStringAsFixed(1)}°',
              ),
              if (day.precipitationProbabilityMax != null)
                _metricPill(
                  context,
                  Icons.umbrella_outlined,
                  'Precip ${day.precipitationProbabilityMax}%',
                ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _futureDayView(BuildContext context, DailyWeather day) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              _weatherIcon(day.weatherCode),
              size: 24,
              color: scheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Forecast for ${day.dateKey} · ${WeatherForecast.conditionLabel(day.weatherCode)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _metricPill(
              context,
              Icons.arrow_upward_rounded,
              'High ${day.tempMax.toStringAsFixed(1)}°C',
            ),
            _metricPill(
              context,
              Icons.arrow_downward_rounded,
              'Low ${day.tempMin.toStringAsFixed(1)}°C',
            ),
            if (day.precipitationProbabilityMax != null)
              _metricPill(
                context,
                Icons.umbrella_outlined,
                'Precipitation probability ${day.precipitationProbabilityMax}%',
              ),
          ],
        ),
      ],
    );
  }

  Widget _metricPill(BuildContext context, IconData icon, String label) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(child: Text(label, style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  Widget _dailyTile(BuildContext context, DailyWeather item, bool highlighted) {
    final scheme = Theme.of(context).colorScheme;
    final shortDay =
        item.dateKey.length >= 10 ? item.dateKey.substring(5) : item.dateKey;
    return Container(
      width: 82,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color:
            highlighted
                ? scheme.primary.withValues(alpha: 0.12)
                : scheme.surfaceContainerHighest.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            shortDay,
            style: TextStyle(
              fontSize: 11,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              color: highlighted ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          Icon(
            _weatherIcon(item.weatherCode),
            size: 18,
            color: highlighted ? scheme.primary : scheme.onSurface,
          ),
          Text(
            '${item.tempMax.round()}° / ${item.tempMin.round()}°',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  static IconData _weatherIcon(int code) {
    if (code == 0 || code == 1) return Icons.wb_sunny_rounded;
    if (code == 2) return Icons.wb_cloudy_rounded;
    if (code == 3) return Icons.cloud_outlined;
    if (code == 45 || code == 48) return Icons.foggy;
    if (code >= 51 && code <= 67) return Icons.grain_rounded;
    if (code >= 71 && code <= 77) return Icons.ac_unit_rounded;
    if (code >= 80 && code <= 86) return Icons.umbrella_rounded;
    if (code >= 95) return Icons.thunderstorm_rounded;
    return Icons.wb_sunny_outlined;
  }
}
