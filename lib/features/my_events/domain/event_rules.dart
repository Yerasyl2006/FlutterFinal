import '../../../core/api/api_exception.dart';
import '../../auth/domain/app_user.dart';
import '../../catalogue/domain/event.dart';

abstract final class EventRules {
  static void authorize(Event event, AppUser user) {
    if (!user.verified) {
      throw const ClientException(
        'Only verified organizers can publish or manage events.',
      );
    }
    if (event.ownerId != user.id) {
      throw const ClientException(
        'You cannot manage another organizer’s event.',
      );
    }
  }

  static String? endTime(DateTime start, DateTime end) =>
      end.isAfter(start) ? null : 'End time must be after start time.';
  static String? url(String? value, {bool required = false}) {
    if (value == null || value.trim().isEmpty) {
      return required ? 'A meeting or registration URL is required.' : null;
    }
    final uri = Uri.tryParse(value.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? null
        : 'Enter a valid HTTPS URL.';
  }

  static String? capacity(String value) =>
      value.isEmpty || (int.tryParse(value) ?? 0) > 0
          ? null
          : 'Enter a positive whole number.';
}
