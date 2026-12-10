import 'catalogue_query.dart';
import 'event.dart';
import 'event_page.dart';

abstract interface class CatalogueRepository {
  Future<EventPage> search(CatalogueQuery query);
  Future<Event> getById(String id);
}
