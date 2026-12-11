import 'api_exception.dart';

String errorMessage(ApiException error) => switch (error) {
  NoConnectionException() => error.message,
  UnauthorizedException() => error.message,
  NotFoundException() => error.message,
  RateLimitException() => error.message,
  ClientException() => error.message,
  ServerException() => error.message,
  BadResponseException() =>
    'We could not read the server response. Please retry.',
  ConfigurationException() => error.message,
};
