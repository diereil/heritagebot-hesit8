import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/services/navigation_service.dart';

void main() {
  test('walking uses pedestrian routing profile', () {
    expect(HeritageTravelMode.walking.costing, 'pedestrian');
  });
  test('motorcycle uses motorcycle routing profile', () {
    expect(HeritageTravelMode.motorcycle.costing, 'motorcycle');
  });
  test('car uses driving auto routing profile', () {
    expect(HeritageTravelMode.driving.costing, 'auto');
  });
}
