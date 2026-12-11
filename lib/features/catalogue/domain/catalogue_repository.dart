import 'catalogue_query.dart';
import 'event.dart';
import 'event_page.dart';
import 'kindred_category.dart';
import 'kindred_country.dart';

abstract interface class CatalogueRepository {
  Future<EventPage> search(CatalogueQuery query);
  Future<Event> getById(String id);
  Future<List<KindredCategory>> categories();
  Future<List<KindredCountry>> countries();
}
