class ClientSession {
  const ClientSession({
    required this.token,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.organizationId,
    required this.organizationName,
  });

  final String token;
  final String userId;
  final String email;
  final String fullName;
  final String role;
  final String organizationId;
  final String organizationName;

  factory ClientSession.fromJson(Map<String, dynamic> json) {
    return ClientSession(
      token: (json['token'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      role: (json['role'] ?? 'CLIENT').toString(),
      organizationId: (json['organizationId'] ?? '').toString(),
      organizationName: (json['organizationName'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'token': token,
        'userId': userId,
        'email': email,
        'fullName': fullName,
        'role': role,
        'organizationId': organizationId,
        'organizationName': organizationName,
      };
}

class ShipmentItem {
  const ShipmentItem({
    required this.tripId,
    required this.originAddress,
    required this.originLatitude,
    required this.originLongitude,
    required this.destinationAddress,
    required this.destinationLatitude,
    required this.destinationLongitude,
    required this.status,
    required this.scheduledAt,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    this.distanceKm,
    this.durationMinutes,
    this.clientOrganizationName,
    this.progressPercentage,
  });

  final String tripId;
  final String originAddress;
  final double originLatitude;
  final double originLongitude;
  final String destinationAddress;
  final double destinationLatitude;
  final double destinationLongitude;
  final String status;
  final String scheduledAt;
  final String? startedAt;
  final String? completedAt;
  final String? cancelledAt;
  final double? distanceKm;
  final int? durationMinutes;
  final String? clientOrganizationName;
  final int? progressPercentage;

  factory ShipmentItem.fromJson(Map<String, dynamic> json) {
    return ShipmentItem(
      tripId: (json['tripId'] ?? '').toString(),
      originAddress: (json['originAddress'] ?? '').toString(),
      originLatitude: _toDouble(json['originLatitude']),
      originLongitude: _toDouble(json['originLongitude']),
      destinationAddress: (json['destinationAddress'] ?? '').toString(),
      destinationLatitude: _toDouble(json['destinationLatitude']),
      destinationLongitude: _toDouble(json['destinationLongitude']),
      status: (json['status'] ?? 'UNKNOWN').toString(),
      scheduledAt: (json['scheduledAt'] ?? '').toString(),
      startedAt: json['startedAt']?.toString(),
      completedAt: json['completedAt']?.toString(),
      cancelledAt: json['cancelledAt']?.toString(),
      distanceKm: json['distanceKm'] == null ? null : _toDouble(json['distanceKm']),
      durationMinutes: json['durationMinutes'] is num ? (json['durationMinutes'] as num).toInt() : null,
      clientOrganizationName: json['clientOrganizationName']?.toString(),
      progressPercentage: json['progressPercentage'] is num ? (json['progressPercentage'] as num).toInt() : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'tripId': tripId,
        'originAddress': originAddress,
        'originLatitude': originLatitude,
        'originLongitude': originLongitude,
        'destinationAddress': destinationAddress,
        'destinationLatitude': destinationLatitude,
        'destinationLongitude': destinationLongitude,
        'status': status,
        'scheduledAt': scheduledAt,
        'startedAt': startedAt,
        'completedAt': completedAt,
        'cancelledAt': cancelledAt,
        'distanceKm': distanceKm,
        'durationMinutes': durationMinutes,
        'clientOrganizationName': clientOrganizationName,
        'progressPercentage': progressPercentage,
      };
}

class ShipmentProgress {
  const ShipmentProgress({
    required this.tripId,
    required this.status,
    required this.progressPercentage,
    required this.originAddress,
    required this.originLatitude,
    required this.originLongitude,
    required this.destinationAddress,
    required this.destinationLatitude,
    required this.destinationLongitude,
    this.trackingId,
    this.clientOrganizationName,
    this.distanceKm,
    this.durationMinutes,
    this.routeReference,
    this.lastLatitude,
    this.lastLongitude,
    this.lastReportedAt,
    required this.stopsCount,
    required this.incidentsCount,
  });

  final String tripId;
  final String? trackingId;
  final String status;
  final int progressPercentage;
  final String? clientOrganizationName;
  final String originAddress;
  final double originLatitude;
  final double originLongitude;
  final String destinationAddress;
  final double destinationLatitude;
  final double destinationLongitude;
  final double? distanceKm;
  final int? durationMinutes;
  final String? routeReference;
  final double? lastLatitude;
  final double? lastLongitude;
  final String? lastReportedAt;
  final int stopsCount;
  final int incidentsCount;

  factory ShipmentProgress.fromJson(Map<String, dynamic> json) {
    return ShipmentProgress(
      tripId: (json['tripId'] ?? '').toString(),
      trackingId: json['trackingId']?.toString(),
      status: (json['status'] ?? 'UNKNOWN').toString(),
      progressPercentage: json['progressPercentage'] is num ? (json['progressPercentage'] as num).toInt() : 0,
      clientOrganizationName: json['clientOrganizationName']?.toString(),
      originAddress: (json['originAddress'] ?? '').toString(),
      originLatitude: _toDouble(json['originLatitude']),
      originLongitude: _toDouble(json['originLongitude']),
      destinationAddress: (json['destinationAddress'] ?? '').toString(),
      destinationLatitude: _toDouble(json['destinationLatitude']),
      destinationLongitude: _toDouble(json['destinationLongitude']),
      distanceKm: json['distanceKm'] == null ? null : _toDouble(json['distanceKm']),
      durationMinutes: json['durationMinutes'] is num ? (json['durationMinutes'] as num).toInt() : null,
      routeReference: (json['encodedPolyline'] ?? json['routeReference'])?.toString(),
      lastLatitude: json['lastLatitude'] == null ? null : _toDouble(json['lastLatitude']),
      lastLongitude: json['lastLongitude'] == null ? null : _toDouble(json['lastLongitude']),
      lastReportedAt: json['lastReportedAt']?.toString(),
      stopsCount: json['stopsCount'] is num ? (json['stopsCount'] as num).toInt() : 0,
      incidentsCount: json['incidentsCount'] is num ? (json['incidentsCount'] as num).toInt() : 0,
    );
  }
}

class ShipmentEvent {
  const ShipmentEvent({
    required this.category,
    required this.code,
    required this.title,
    required this.detail,
    required this.occurredAt,
  });

  final String category;
  final String code;
  final String title;
  final String detail;
  final String occurredAt;

  factory ShipmentEvent.fromJson(Map<String, dynamic> json) {
    return ShipmentEvent(
      category: (json['category'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      detail: (json['detail'] ?? '').toString(),
      occurredAt: (json['occurredAt'] ?? '').toString(),
    );
  }
}

class ShipmentIncident {
  const ShipmentIncident({
    required this.incidentId,
    this.tripId = '',
    required this.type,
    required this.status,
    required this.title,
    required this.description,
    required this.reportedAt,
  });

  final String incidentId;
  final String tripId;
  final String type;
  final String status;
  final String title;
  final String description;
  final String reportedAt;

  factory ShipmentIncident.fromJson(Map<String, dynamic> json) {
    return ShipmentIncident(
      incidentId: (json['incidentId'] ?? '').toString(),
      tripId: (json['tripId'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      reportedAt: (json['reportedAt'] ?? '').toString(),
    );
  }
}

class ClientProfile {
  const ClientProfile({
    required this.profileId,
    required this.givenNames,
    required this.paternalSurname,
    required this.maternalSurname,
  });

  final String profileId;
  final String givenNames;
  final String paternalSurname;
  final String maternalSurname;

  factory ClientProfile.fromJson(Map<String, dynamic> json) {
    return ClientProfile(
      profileId: (json['profileId'] ?? '').toString(),
      givenNames: (json['givenNames'] ?? '').toString(),
      paternalSurname: (json['paternalSurname'] ?? '').toString(),
      maternalSurname: (json['maternalSurname'] ?? '').toString(),
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}
