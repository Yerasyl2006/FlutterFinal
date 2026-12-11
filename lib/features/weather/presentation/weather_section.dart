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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ListenableBuilder(
          listenable: _vm,
          builder:
              (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.wb_sunny_outlined, size: 20),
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
      ),
    );
  }

  Widget _forecastBody(BuildContext context) {
    final forecast = _vm.forecast;
    if (forecast == null) return const SizedBox.shrink();
    final scope = forecast.scopeFor(widget.event.startAt);
    final day = forecast.dayFor(widget.event.startAt);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (forecast.stale)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Showing cached weather while offline.',
              style: TextStyle(fontSize: 12, color: Color(0xFF7B8AA0)),
            ),
          ),
        Text(
          'Timezone: ${forecast.timezone}',
          style: const TextStyle(fontSize: 12, color: Color(0xFF7B8AA0)),
        ),
        const SizedBox(height: 12),
        switch (scope) {
          EventWeatherScope.today => _todayView(forecast, day),
          EventWeatherScope.forecastDay when day != null => _futureDayView(day),
          EventWeatherScope.beyondHorizon ||
          EventWeatherScope.forecastDay => const Text(
            'Forecast is only available within 16 days of today. Check back closer to the event date.',
          ),
          EventWeatherScope.past => const Text(
            'This event date is in the past; live forecast is unavailable.',
          ),
        },
        const SizedBox(height: 10),
        InkWell(
          onTap: () => openLink(context, 'https://open-meteo.com/'),
          child: Text(
            'Weather data by Open-Meteo',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.primary,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  Widget _todayView(WeatherForecast forecast, DailyWeather? day) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '${forecast.currentTemperature.toStringAsFixed(1)}°C · ${WeatherForecast.conditionLabel(forecast.weatherCode)}',
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          Text(
            'Feels like ${forecast.apparentTemperature.toStringAsFixed(1)}°C',
          ),
          Text('Humidity ${forecast.humidity}%'),
          Text('Wind ${forecast.windSpeed.toStringAsFixed(1)} km/h'),
          if (day != null) ...[
            Text(
              'High ${day.tempMax.toStringAsFixed(1)}° / Low ${day.tempMin.toStringAsFixed(1)}°',
            ),
            if (day.precipitationProbabilityMax != null)
              Text('Precip ${day.precipitationProbabilityMax}%'),
          ],
        ],
      ),
    ],
  );

  Widget _futureDayView(DailyWeather day) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Forecast for ${day.dateKey} · ${WeatherForecast.conditionLabel(day.weatherCode)}',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          Text('High ${day.tempMax.toStringAsFixed(1)}°C'),
          Text('Low ${day.tempMin.toStringAsFixed(1)}°C'),
          if (day.precipitationProbabilityMax != null)
            Text(
              'Precipitation probability ${day.precipitationProbabilityMax}%',
            ),
        ],
      ),
    ],
  );
}
