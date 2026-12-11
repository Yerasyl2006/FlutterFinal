sealed class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

final class NoConnectionException extends ApiException {
  const NoConnectionException()
    : super('No connection. Check your network and try again.');
}

final class UnauthorizedException extends ApiException {
  const UnauthorizedException()
    : super('Your session has expired. Please sign in again.');
}

final class NotFoundException extends ApiException {
  const NotFoundException()
    : super('This item is no longer available. Go back to the list.');
}

final class RateLimitException extends ApiException {
  const RateLimitException(super.message, {this.retryAfterSeconds});
  final int? retryAfterSeconds;
}

final class ClientException extends ApiException {
  const ClientException(super.message, {this.status = 400});
  final int status;
}

final class ServerException extends ApiException {
  const ServerException(this.status, [String? detail])
    : super(
        detail != null && detail != ''
            ? '$detail ($status)'
            : 'The server is unavailable ($status). Please retry.',
      );
  final int status;
}

final class BadResponseException extends ApiException {
  const BadResponseException(super.message);
}

final class ConfigurationException extends ApiException {
  const ConfigurationException(super.message);
}
