/// Enum representing venue types
enum VenueType {
  restaurant,
  cafe,
  retail,
  office,
  hotel,
  airport,
  transit,
  park,
  gym,
  hospital,
  school,
  library,
  entertainment,
  residential,
  outdoor,
  other,
}

/// Represents a location/venue where a test was performed
class LocationResult {
  /// Unique identifier for the venue
  final String venueId;

  /// Name of the venue
  final String venueName;

  /// Type of venue
  final VenueType venueType;

  /// Street address
  final String? address;

  /// City
  final String city;

  /// State/Province
  final String? state;

  /// Country
  final String country;

  /// Postal/ZIP code
  final String? postalCode;

  /// Latitude coordinate
  final double latitude;

  /// Longitude coordinate
  final double longitude;

  const LocationResult({
    required this.venueId,
    required this.venueName,
    required this.venueType,
    this.address,
    required this.city,
    this.state,
    required this.country,
    this.postalCode,
    required this.latitude,
    required this.longitude,
  });

  /// Create a LocationResult from JSON
  factory LocationResult.fromJson(Map<String, dynamic> json) {
    return LocationResult(
      venueId: json['venueId'] as String,
      venueName: json['venueName'] as String,
      venueType: VenueType.values.firstWhere(
        (e) => e.name == json['venueType'],
        orElse: () => VenueType.other,
      ),
      address: json['address'] as String?,
      city: json['city'] as String,
      state: json['state'] as String?,
      country: json['country'] as String,
      postalCode: json['postalCode'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  /// Convert LocationResult to JSON
  Map<String, dynamic> toJson() {
    return {
      'venueId': venueId,
      'venueName': venueName,
      'venueType': venueType.name,
      'address': address,
      'city': city,
      'state': state,
      'country': country,
      'postalCode': postalCode,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  /// Create a copy with updated fields
  LocationResult copyWith({
    String? venueId,
    String? venueName,
    VenueType? venueType,
    String? address,
    String? city,
    String? state,
    String? country,
    String? postalCode,
    double? latitude,
    double? longitude,
  }) {
    return LocationResult(
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      venueType: venueType ?? this.venueType,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      postalCode: postalCode ?? this.postalCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  /// Get formatted full address
  String get fullAddress {
    final parts = <String>[];
    if (address != null) parts.add(address!);
    parts.add(city);
    if (state != null) parts.add(state!);
    if (postalCode != null) parts.add(postalCode!);
    parts.add(country);
    return parts.join(', ');
  }

  /// Get short location string (city, state/country)
  String get shortLocation {
    if (state != null) {
      return '$city, $state';
    }
    return '$city, $country';
  }

  /// Get venue type display name
  String get venueTypeDisplayName {
    switch (venueType) {
      case VenueType.restaurant:
        return 'Restaurant';
      case VenueType.cafe:
        return 'Café';
      case VenueType.retail:
        return 'Retail Store';
      case VenueType.office:
        return 'Office';
      case VenueType.hotel:
        return 'Hotel';
      case VenueType.airport:
        return 'Airport';
      case VenueType.transit:
        return 'Transit Station';
      case VenueType.park:
        return 'Park';
      case VenueType.gym:
        return 'Gym';
      case VenueType.hospital:
        return 'Hospital';
      case VenueType.school:
        return 'School';
      case VenueType.library:
        return 'Library';
      case VenueType.entertainment:
        return 'Entertainment';
      case VenueType.residential:
        return 'Residential';
      case VenueType.outdoor:
        return 'Outdoor';
      case VenueType.other:
        return 'Other';
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationResult &&
          runtimeType == other.runtimeType &&
          venueId == other.venueId;

  @override
  int get hashCode => venueId.hashCode;

  @override
  String toString() {
    return 'LocationResult(venueId: $venueId, venueName: $venueName, city: $city)';
  }
}
