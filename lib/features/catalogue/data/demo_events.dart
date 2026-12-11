import '../domain/event.dart';
import '../domain/kindred_category.dart';
import '../domain/kindred_country.dart';
import '../domain/venue.dart';

abstract final class DemoEvents {
  static final all = List<Event>.unmodifiable(
    List.generate(10, (i) {
      final categories = [
        ('hackathon', 'Hackathon'),
        ('conference', 'Conference'),
        ('workshop', 'Workshop'),
        ('meetup', 'Meetup'),
        ('festival', 'Festivals'),
      ];
      final places = [
        ('Almaty', 'KZ', 'Kazakhstan', 'Asia/Almaty', 'Smart.Point'),
        ('Astana', 'KZ', 'Kazakhstan', 'Asia/Almaty', 'Astana Hub'),
        ('Lagos', 'NG', 'Nigeria', 'Africa/Lagos', 'Eko Atlantic'),
        ('Berlin', 'DE', 'Germany', 'Europe/Berlin', 'Factory Berlin'),
        ('London', 'GB', 'United Kingdom', 'Europe/London', 'TechSpace'),
      ];
      final (slug, catLabel) = categories[i % categories.length];
      final (city, country, countryName, tz, hall) = places[i % places.length];
      final start = DateTime.now().toUtc().add(
        Duration(days: i + 1, hours: 10),
      );
      return Event(
        id: 'demo-$i',
        title:
            [
              'Build the next big thing',
              'Design systems that scale',
              'Open source, together',
              'AI on campus',
              'Founders coffee morning',
              'Data visualization lab',
              'Mobile craft workshop',
              'Product stories live',
              'Cloud architecture meetup',
              'Community demo night',
            ][i],
        description:
            'A student-friendly session bringing makers, designers and builders together around real work.',
        category: catLabel,
        categorySlug: slug,
        startAt: start,
        endAt: start.add(const Duration(hours: 3)),
        timezone: tz,
        venue: Venue(
          name: hall,
          city: city,
          country: country,
          countryName: countryName,
          address: 'Main Campus Avenue',
        ),
        format: i % 4 == 0 ? 'Hybrid' : 'Offline',
        price: i.isEven ? 0 : 2500,
        priceText: i.isEven ? 'Free entry' : '2500 KZT',
        capacity: 40 + i * 10,
        ownerId: i < 2 ? 'organizer-1' : 'community-$i',
        organizer: i < 2 ? 'Alex Morgan' : 'Qadam Chapter',
        contactEmail: 'hello@qadam.demo',
        url: 'https://www.kindredoo.com/events/demo-$i',
        ticketUrl: 'https://www.kindredoo.com/events/demo-$i',
        kindredUrl: 'https://www.kindredoo.com/events/demo-$i',
        tags: [catLabel, countryName, if (i.isEven) 'Free'],
      );
    }),
  );

  static const demoCategories = [
    KindredCategory(slug: 'hackathon', label: 'Hackathon'),
    KindredCategory(slug: 'conference', label: 'Conference'),
    KindredCategory(slug: 'workshop', label: 'Workshop'),
    KindredCategory(slug: 'meetup', label: 'Meetup'),
    KindredCategory(slug: 'festival', label: 'Festivals'),
  ];

  static const demoCountries = [
    KindredCountry(code: 'KZ', name: 'Kazakhstan'),
    KindredCountry(code: 'NG', name: 'Nigeria'),
    KindredCountry(code: 'DE', name: 'Germany'),
    KindredCountry(code: 'GB', name: 'United Kingdom'),
  ];
}
