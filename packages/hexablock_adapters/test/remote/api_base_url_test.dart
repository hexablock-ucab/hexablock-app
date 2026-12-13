import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:test/test.dart';

void main() {
  test('should_point_at_the_deployed_api_when_no_address_is_given', () {
    expect(
      Uri.parse(defaultApiBaseUrl),
      Uri.parse('https://hexablock-api-200z.onrender.com/api/v1'),
    );
  });
}
