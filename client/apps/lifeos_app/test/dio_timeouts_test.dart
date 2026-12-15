import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/dio_client.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';

void main() {
  test('the authenticated Dio carries connect/send/receive timeouts', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final dio = container.read(dioProvider);

    expect(dio.options.connectTimeout, lifeosRequestTimeout);
    expect(dio.options.receiveTimeout, lifeosRequestTimeout);
    expect(dio.options.sendTimeout, lifeosRequestTimeout);
    // Matches the pre-auth pairing gateway budget.
    expect(lifeosRequestTimeout, const Duration(seconds: 10));
  });

  test('the shared request options never leave a timeout unset', () {
    final options = lifeosRequestOptions(baseUrl: 'https://api.example.test');

    expect(options.baseUrl, 'https://api.example.test');
    expect(options.connectTimeout, isNotNull);
    expect(options.receiveTimeout, isNotNull);
    expect(options.sendTimeout, isNotNull);
  });
}
