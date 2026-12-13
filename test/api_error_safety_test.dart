import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/network/api_exception.dart';

DioException _http(int code, Object? body) {
  final ro = RequestOptions(path: '/api/x');
  return DioException(
    requestOptions: ro,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: ro,
      statusCode: code,
      data: body,
    ),
  );
}

void main() {
  group('looksTechnical', () {
    test('flags exception names, stack frames and framework packages', () {
      expect(looksTechnical('java.lang.NullPointerException: x is null'), true);
      expect(looksTechnical('NullPointerException'), true);
      expect(
        looksTechnical(
          'at com.ft.forma.service.CoachService.chat(CoachService.java:88)',
        ),
        true,
      );
      expect(
        looksTechnical(
          'org.springframework.web.HttpMediaTypeNotSupportedException',
        ),
        true,
      );
      expect(
        looksTechnical(
          'could not execute statement; SQL [n/a]; constraint [uk_email]',
        ),
        true,
      );
      expect(looksTechnical('Traceback (most recent call last)'), true);
    });
    test('flags HTML pages, JSON dumps and very long text', () {
      expect(looksTechnical('<html><body>502 Bad Gateway</body></html>'), true);
      expect(looksTechnical('{"timestamp":"2026-12-12","status":500}'), true);
      expect(looksTechnical('x' * 300), true);
      expect(looksTechnical('Internal Server Error'), true);
    });
    test('keeps the clear sentences the backend really sends', () {
      for (final m in const [
        'Photo calorie estimates are a Premium feature.',
        'Email already registered.',
        'That code is wrong or has expired.',
        "You've used today's AI allowance. It resets at 02:00.",
        'AI coach is not configured on the server.',
        'Please check the information and try again.',
      ]) {
        expect(looksTechnical(m), false);
      }
    });
  });

  group('ApiException.fromDio', () {
    test('shows a normal server message as it is', () {
      final e = ApiException.fromDio(
        _http(402, {
          'message': 'Photo calorie estimates are a Premium feature.',
        }),
      );
      expect(e.message, 'Photo calorie estimates are a Premium feature.');
      expect(e.isPaymentRequired, true);
    });
    test('replaces a raw exception with a friendly sentence', () {
      final e = ApiException.fromDio(
        _http(500, {
          'message': 'java.lang.IllegalStateException: boom at com.ft.forma.X.y(X.java:1)',
        }),
      );
      expect(e.message, 'The server had a problem. Please try again.');
      expect(e.statusCode, 500);
    });
    test('replaces an HTML error page', () {
      final e = ApiException.fromDio(_http(502, '<html>Bad Gateway</html>'));
      expect(e.message, 'The server had a problem. Please try again.');
    });
    test('keeps field errors for forms', () {
      final e = ApiException.fromDio(
        _http(400, {
          'message': 'Invalid',
          'errors': {'email': 'Enter a valid email'},
        }),
      );
      expect(e.fieldErrors['email'], 'Enter a valid email');
    });
  });

  group('friendlyError', () {
    test('passes a safe ApiException message through', () {
      expect(
        friendlyError(
          const ApiException('Too many attempts.', statusCode: 429),
        ),
        'Too many attempts.',
      );
    });
    test('words an expired session clearly', () {
      expect(
        friendlyError(const ApiException('x', statusCode: 401)),
        'Your session has expired. Please log in again.',
      );
    });
    test('never leaks a non-API error', () {
      expect(
        friendlyError(StateError('secret internals')),
        'Something went wrong. Please try again.',
      );
      expect(
        friendlyError(
          const FormatException('bad json'),
          fallback: 'Could not read that.',
        ),
        'Could not read that.',
      );
    });
    test('a missing endpoint reads as "not available yet"', () {
      expect(
        friendlyError(const FeatureUnavailableException('Support chat')),
        'Support chat is not available yet.',
      );
    });
  });
}
