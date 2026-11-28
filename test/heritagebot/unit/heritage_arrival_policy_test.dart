import 'package:flutter_test/flutter_test.dart';
import 'package:heritagebot/services/heritage_arrival_policy.dart';

void main() {
  group('Nearby, approaching and verified arrival policy', () {
    test('20 km discovery is not the arrival threshold', () {
      expect(HeritageArrivalPolicy.isNearby(20000), isTrue);
      expect(HeritageArrivalPolicy.isNearby(20001), isFalse);
      expect(HeritageArrivalPolicy.isArrived(
        distanceMeters: 6130, accuracyMeters: 5), isFalse);
      expect(HeritageArrivalPolicy.isArrived(
        distanceMeters: 19999, accuracyMeters: 5), isFalse);
    });

    test('approaching starts at 300 m, never at 6 km', () {
      expect(HeritageArrivalPolicy.isApproaching(301), isFalse);
      expect(HeritageArrivalPolicy.isApproaching(200), isTrue);
      expect(HeritageArrivalPolicy.isApproaching(25), isFalse);
    });

    test('arrival demands an accurate position within 30 m', () {
      expect(HeritageArrivalPolicy.isArrived(
        distanceMeters: 30, accuracyMeters: 20), isTrue);
      expect(HeritageArrivalPolicy.isArrived(
        distanceMeters: 31, accuracyMeters: 3), isFalse);
      expect(HeritageArrivalPolicy.isArrived(
        distanceMeters: 1, accuracyMeters: 90), isFalse);
    });

    test('two consecutive GPS readings; only one popup per visit', () {
      final gate = HeritageVisitTracker();
      expect(gate.observe(siteId: 'monument', distanceMeters: 25,
          accuracyMeters: 8), isFalse);
      expect(gate.observe(siteId: 'monument', distanceMeters: 19,
          accuracyMeters: 7), isTrue);
      expect(gate.observe(siteId: 'monument', distanceMeters: 18,
          accuracyMeters: 6), isFalse);
      expect(gate.hasAnnounced('monument'), isTrue);
      expect(gate.observe(siteId: 'monument', distanceMeters: 130,
          accuracyMeters: 5), isFalse);
      expect(gate.observe(siteId: 'monument', distanceMeters: 22,
          accuracyMeters: 6), isFalse);
      expect(gate.observe(siteId: 'monument', distanceMeters: 18,
          accuracyMeters: 6), isTrue);
    });

    test('inaccurate fixes interrupt arrival confirmation', () {
      final gate = HeritageVisitTracker();
      expect(gate.observe(siteId: 'uclm', distanceMeters: 15,
          accuracyMeters: 3), isFalse);
      expect(gate.observe(siteId: 'uclm', distanceMeters: 9,
          accuracyMeters: 50), isFalse);
      expect(gate.observe(siteId: 'uclm', distanceMeters: 9,
          accuracyMeters: 3), isFalse);
      expect(gate.observe(siteId: 'uclm', distanceMeters: 9,
          accuracyMeters: 3), isTrue);
    });
  });
}
