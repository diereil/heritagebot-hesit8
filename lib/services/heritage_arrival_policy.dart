import 'dart:math' as math;

/// Independent discovery, approaching, and verified arrival thresholds.
/// The 20 km discovery radius is NEVER evidence that a tourist has arrived.
enum HeritageNarrativePhase { nearby, approaching, arrived }

class HeritageArrivalPolicy {
  const HeritageArrivalPolicy._();

  static const double discoveryRadiusMeters = 20000.0;
  static const double approachRadiusMeters = 300.0;
  static const double arrivalRadiusMeters = 30.0;
  static const double maximumAccuracyMeters = 20.0;
  static const double rearmDistanceMeters = 100.0;
  static const int requiredStableFixes = 2;

  /// Provisional *site-area* coverage, NOT the administrative discovery radius.
  /// These recognize substantial parts of the UCLM grounds and the three
  /// currently registered historic sites, rather than just their map pins.
  /// Each is a circular approximation pending a surveyed site polygon; the
  /// effective arrival zone includes the 30 m GPS arrival tolerance above.
  /// Never infer an actual property boundary from these approximate values.
  static double siteCoreRadiusMeters({
    required String siteId,
    String siteName = '',
  }) {
    final id = siteId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final name = siteName.toLowerCase();
    if (id == 'uclm' ||
        name.contains('lapu-lapu and mandaue') ||
        name.contains('lapulapu and mandaue')) {
      return 240.0;
    }
    if (id == 'casagorordo' || name.contains('casa gorordo')) {
      return 35.0;
    }
    if (id == 'cebuheritagemonument' ||
        name.contains('heritage of cebu monument') ||
        name.contains('cebu heritage monument')) {
      return 35.0;
    }
    if (id == 'fortsanpedro' || name.contains('fort san pedro')) {
      return 70.0;
    }
    // Small, conservative coverage for future registered places. Expand only
    // after validating the actual site's public visitor area.
    return 20.0;
  }

  /// Distance to a site's approximate AREA, not distance to its map marker.
  /// Inside the configured area this is 0; outside it measures separation
  /// from the area edge.  A site 200 m from its pin can still be "arrived".
  static double distanceToSiteAreaMeters({
    required String siteId,
    String siteName = '',
    required double visitorLatitude,
    required double visitorLongitude,
    required double centerLatitude,
    required double centerLongitude,
  }) {
    if (![
      visitorLatitude,
      visitorLongitude,
      centerLatitude,
      centerLongitude,
    ].every((value) => value.isFinite)) {
      return double.infinity;
    }
    final pinDistance = _earthDistanceMeters(
      visitorLatitude,
      visitorLongitude,
      centerLatitude,
      centerLongitude,
    );
    return math.max(
      0.0,
      pinDistance - siteCoreRadiusMeters(siteId: siteId, siteName: siteName),
    );
  }

  static double _earthDistanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const radius = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final rLat1 = lat1 * math.pi / 180;
    final rLat2 = lat2 * math.pi / 180;
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rLat1) * math.cos(rLat2) * math.pow(math.sin(dLng / 2), 2);
    return radius *
        2 *
        math.atan2(
          math.sqrt(a.clamp(0.0, 1.0)),
          math.sqrt((1 - a).clamp(0.0, 1.0)),
        );
  }

  static bool isNearby(double distanceMeters) =>
      distanceMeters.isFinite &&
      distanceMeters >= 0 &&
      distanceMeters <= discoveryRadiusMeters;

  static bool isApproaching(double distanceMeters) =>
      isNearby(distanceMeters) &&
      distanceMeters <= approachRadiusMeters &&
      distanceMeters > arrivalRadiusMeters;

  static bool isArrived({
    required double distanceMeters,
    required double accuracyMeters,
  }) =>
      distanceMeters.isFinite &&
      distanceMeters >= 0 &&
      distanceMeters <= arrivalRadiusMeters &&
      accuracyMeters.isFinite &&
      accuracyMeters >= 0 &&
      accuracyMeters <= maximumAccuracyMeters;
}

/// One arrival announcement per physical visit, shared by Navigation and
/// Geolocation. Re-armed only after leaving 100 m beyond the site's area.
class HeritageVisitTracker {
  final Map<String, int> _consecutiveFixes = <String, int>{};
  final Set<String> _arrivalsShown = <String>{};

  bool observe({
    required String siteId,
    required double distanceMeters,
    required double accuracyMeters,
  }) {
    if (distanceMeters.isFinite &&
        distanceMeters > HeritageArrivalPolicy.rearmDistanceMeters) {
      _arrivalsShown.remove(siteId);
      _consecutiveFixes.remove(siteId);
      return false;
    }
    if (!HeritageArrivalPolicy.isArrived(
      distanceMeters: distanceMeters,
      accuracyMeters: accuracyMeters,
    )) {
      _consecutiveFixes.remove(siteId);
      return false;
    }
    if (_arrivalsShown.contains(siteId)) return false;
    final count = (_consecutiveFixes[siteId] ?? 0) + 1;
    _consecutiveFixes[siteId] = count;
    if (count < HeritageArrivalPolicy.requiredStableFixes) return false;
    _arrivalsShown.add(siteId);
    return true;
  }

  bool hasAnnounced(String siteId) => _arrivalsShown.contains(siteId);
}
