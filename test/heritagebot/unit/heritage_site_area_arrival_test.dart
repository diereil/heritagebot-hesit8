import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/services/heritage_arrival_policy.dart';

void main() {
  double eastOfPin(double meters, double latitude) =>
      meters / (111195 * 0.9838); // Good approximation around Cebu, 10 N.

  double edgeDistance(String siteId, double meters) =>
      HeritageArrivalPolicy.distanceToSiteAreaMeters(
        siteId: siteId,
        visitorLatitude: 10.32639,
        visitorLongitude: 123.95451 + eastOfPin(meters, 10.32639),
        centerLatitude: 10.32639,
        centerLongitude: 123.95451,
      );

  test('UCLM campus coverage includes tourist 260 m from map pin', () {
    final distance = edgeDistance('uclm', 260);
    expect(distance, lessThanOrEqualTo(30));
    expect(HeritageArrivalPolicy.isArrived(
      distanceMeters: distance, accuracyMeters: 8), isTrue);
  });

  test('UCLM is approaching outside coverage, not already arrived', () {
    final distance = edgeDistance('uclm', 350);
    expect(HeritageArrivalPolicy.isApproaching(distance), isTrue);
    expect(HeritageArrivalPolicy.isArrived(
      distanceMeters: distance, accuracyMeters: 6), isFalse);
  });

  test('three active historic sites recognize their visitor areas', () {
    for (final pair in <(String, double)>[
      ('casa_gorordo', 50),
      ('cebu_heritage_monument', 50),
      ('fort_san_pedro', 85),
    ]) {
      final distance = edgeDistance(pair.$1, pair.$2);
      expect(HeritageArrivalPolicy.isArrived(
        distanceMeters: distance, accuracyMeters: 8), isTrue,
        reason: pair.$1);
    }
  });

  test('20 km discovery does not count as arrival to any site', () {
    for (final id in <String>[
      'uclm', 'casa_gorordo',
      'cebu_heritage_monument', 'fort_san_pedro',
    ]) {
      final distance = edgeDistance(id, 6130);
      expect(HeritageArrivalPolicy.isNearby(distance), isTrue);
      expect(HeritageArrivalPolicy.isArrived(
        distanceMeters: distance, accuracyMeters: 5), isFalse);
    }
  });

  test('inaccurate GPS cannot trigger arrival and two fixes are required', () {
    final gate = HeritageVisitTracker();
    final distance = edgeDistance('uclm', 260);
    expect(gate.observe(siteId: 'uclm', distanceMeters: distance,
      accuracyMeters: 55), isFalse);
    expect(gate.observe(siteId: 'uclm', distanceMeters: distance,
      accuracyMeters: 8), isFalse);
    expect(gate.observe(siteId: 'uclm', distanceMeters: distance,
      accuracyMeters: 8), isTrue);
    expect(gate.observe(siteId: 'uclm', distanceMeters: distance,
      accuracyMeters: 8), isFalse);
  });

  test('rearming requires leaving >100 m beyond the campus area', () {
    final gate = HeritageVisitTracker();
    final inside = edgeDistance('uclm', 260);
    final beyond = edgeDistance('uclm', 350);
    expect(gate.observe(siteId: 'uclm', distanceMeters: inside,
      accuracyMeters: 6), isFalse);
    expect(gate.observe(siteId: 'uclm', distanceMeters: inside,
      accuracyMeters: 6), isTrue);
    expect(gate.observe(siteId: 'uclm', distanceMeters: beyond,
      accuracyMeters: 6), isFalse);
    expect(gate.observe(siteId: 'uclm', distanceMeters: inside,
      accuracyMeters: 6), isFalse);
    expect(gate.observe(siteId: 'uclm', distanceMeters: inside,
      accuracyMeters: 6), isTrue);
  });
}
