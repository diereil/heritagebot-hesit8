import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:heritagebot/services/navigation_service.dart';

void main() {
  test('known Valhalla UI direction languages use supported locale tags', () {
    expect(valhallaRouteLanguage('ja'), 'ja-JP');
    expect(valhallaRouteLanguage('es'), 'es-ES');
    expect(valhallaRouteLanguage('fil'), 'en-US');
    expect(valhallaRouteLanguage('nl'), 'nl-NL');
    expect(valhallaRouteLanguage('zh'), 'zh-CN');
  });
  test('valid dense nearby ground route shape is accepted', () {
    validateGroundRouteGeometry(
      start: const LatLng(10.31000, 123.92000),
      destination: const LatLng(10.31004, 123.92004),
      points: const [
        LatLng(10.31000, 123.92000),
        LatLng(10.31002, 123.92002),
        LatLng(10.31004, 123.92004),
      ],
    );
  });
  test('sparse long sea-like shortcut is blocked', () {
    expect(
      () => validateGroundRouteGeometry(
        start: const LatLng(10.30, 123.91),
        destination: const LatLng(10.33, 123.91),
        points: const [LatLng(10.30, 123.91), LatLng(10.33, 123.91)],
      ),
      throwsStateError,
    );
  });
  test('incorrectly snapped route far from origin is blocked', () {
    expect(
      () => validateGroundRouteGeometry(
        start: const LatLng(10.30, 123.91),
        destination: const LatLng(10.31, 123.92),
        points: const [LatLng(10.40, 123.91), LatLng(10.31, 123.92)],
      ),
      throwsStateError,
    );
  });
}
