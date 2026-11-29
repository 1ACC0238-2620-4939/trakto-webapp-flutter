import 'package:latlong2/latlong.dart';

class PolylineDecoder {
  static List<LatLng> decode(String? encoded) {
    if (encoded == null || encoded.trim().isEmpty) {
      return const [];
    }
    final points = <LatLng>[];
    var index = 0;
    final len = encoded.length;
    var lat = 0;
    var lng = 0;

    try {
      while (index < len) {
        var b = 0;
        var shift = 0;
        var result = 0;
        do {
          if (index >= len) return points;
          b = encoded.codeUnitAt(index++) - 63;
          result |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20);
        final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
        lat += dlat;

        shift = 0;
        result = 0;
        do {
          if (index >= len) return points;
          b = encoded.codeUnitAt(index++) - 63;
          result |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20);
        final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
        lng += dlng;

        final latDeg = lat / 1e5;
        final lonDeg = lng / 1e5;
        if (latDeg >= -90 && latDeg <= 90 && lonDeg >= -180 && lonDeg <= 180) {
          points.add(LatLng(latDeg, lonDeg));
        }
      }
    } catch (_) {
      return const [];
    }
    return points;
  }
}
