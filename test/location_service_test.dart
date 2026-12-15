import 'package:hader/core/services/location_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('inside radius only when distance is at most the radius', () {
    expect(LocationService.isInside(0, 150), isTrue);
    expect(LocationService.isInside(150, 150), isTrue);
    expect(LocationService.isInside(150.1, 150), isFalse);
  });
}
