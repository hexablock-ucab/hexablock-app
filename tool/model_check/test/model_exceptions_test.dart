import 'package:hexablock_model_check/model_check.dart';
import 'package:test/test.dart';

void main() {
  test('should_refuse_the_exception_when_it_gives_no_reason', () {
    ModelExceptions read() => ModelExceptions(const {'Board': ' '});

    expect(read, throwsFormatException);
  });
}
