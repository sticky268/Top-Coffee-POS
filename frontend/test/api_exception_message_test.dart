import 'package:flutter_test/flutter_test.dart';
import 'package:top_coffee_pos/core/network/api_exceptions.dart';
void main() {
  test('API failures display their message', () {
    expect(const NetworkException().toString(), 'No internet connection');
    expect(const ServerException().toString(), 'Server error, please try again');
    expect(const AuthException('Session expired').toString(), 'Session expired');
  });
}
