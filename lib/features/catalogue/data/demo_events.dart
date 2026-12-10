import '../domain/event.dart';
import '../domain/venue.dart';

abstract final class DemoEvents {
  static final all = List<Event>.unmodifiable(
    List.generate(18, (index) {
      const titles = [
        'Build the next big thing',
        'Design beyond the screen',
        'AI & the future of work',
        'Founders, coffee & ideas',
        'Flutter community night',
        'Creative code workshop',
      ];
      const categories = [
        'Hackathon',
        'Conference',
        'Lecture',
        'Meetup',
        'Meetup',
        'Workshop',
      ];
      const topics = [
        'Programming',
        'Design',
        'Technology',
        'Business',
        'Programming',
        'Art',
      ];
      final start = DateTime.utc(2027, 2, 12 + index, 10);
      return Event(
        id: 'demo-$index',
        title: titles[index % 6],
        description:
            'Meet curious people, exchange ideas and take your next step. Join a hands-on community experience with inspiring speakers, practical sessions and time to connect. Bring your questions and leave with something you have built.',
        category: categories[index % 6],
        startAt: start,
        endAt: start.add(const Duration(hours: 4)),
        venue: Venue(
          name: index.isEven ? 'Smart.Point' : 'Community hub',
          city: index.isEven ? 'Almaty' : 'Astana',
          address: index.isEven ? 'Baizakov 280' : 'Mangilik El 55',
        ),
        tags: [topics[index % 6], 'Community'],
        capacity: 120,
        price: index % 3 == 0 ? 0 : 3000,
        ownerId: index < 2 ? 'organizer-1' : 'community-$index',
        organizer: index < 2 ? 'Alex Morgan' : 'Qadam Community',
        url: 'https://flutter.dev/events',
        source: 'catalogue',
      );
    }),
  );
}
