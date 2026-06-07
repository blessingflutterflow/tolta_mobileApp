import 'package:dio/dio.dart';

class PlacePrediction {
  final String placeId;
  final String description;
  final String mainText;
  final String secondaryText;

  const PlacePrediction({
    required this.placeId,
    required this.description,
    required this.mainText,
    required this.secondaryText,
  });

  factory PlacePrediction.fromMap(Map<String, dynamic> map) {
    final structured = map['structured_formatting'] as Map<String, dynamic>? ?? {};
    return PlacePrediction(
      placeId: map['place_id'] as String,
      description: map['description'] as String,
      mainText: structured['main_text'] as String? ?? map['description'] as String,
      secondaryText: structured['secondary_text'] as String? ?? '',
    );
  }
}

class PlaceDetails {
  final String formattedAddress;
  final double lat;
  final double lng;

  const PlaceDetails({
    required this.formattedAddress,
    required this.lat,
    required this.lng,
  });

  factory PlaceDetails.fromMap(Map<String, dynamic> map) {
    final loc = map['geometry']['location'];
    return PlaceDetails(
      formattedAddress: map['formatted_address'] as String,
      lat: (loc['lat'] as num).toDouble(),
      lng: (loc['lng'] as num).toDouble(),
    );
  }
}

class PlacesService {
  static const _apiKey = 'AIzaSyACvTcggQR4fzsfRFtzIKyhfQVQVGKRiMo';
  static const _baseUrl = 'https://maps.googleapis.com/maps/api';

  static final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  /// Returns address suggestions for [input] restricted to South Africa.
  static Future<List<PlacePrediction>> autocomplete(String input) async {
    if (input.trim().isEmpty) return [];
    try {
      final res = await _dio.get(
        '$_baseUrl/place/autocomplete/json',
        queryParameters: {
          'input': input,
          'components': 'country:za',
          'types': 'address',
          'key': _apiKey,
        },
      );
      if (res.data['status'] == 'OK') {
        return (res.data['predictions'] as List)
            .map((p) => PlacePrediction.fromMap(p as Map<String, dynamic>))
            .toList();
      }
    } on DioException {
      return [];
    }
    return [];
  }

  /// Returns lat/lng and formatted address for a given [placeId].
  static Future<PlaceDetails?> getDetails(String placeId) async {
    try {
      final res = await _dio.get(
        '$_baseUrl/place/details/json',
        queryParameters: {
          'place_id': placeId,
          'fields': 'geometry,formatted_address',
          'key': _apiKey,
        },
      );
      if (res.data['status'] == 'OK') {
        return PlaceDetails.fromMap(res.data['result'] as Map<String, dynamic>);
      }
    } on DioException {
      return null;
    }
    return null;
  }
}
