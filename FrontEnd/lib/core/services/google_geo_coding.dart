import 'dart:convert';

import 'package:dbnus/core/services/value_handler.dart'
    deferred as value_handler;
import 'package:uuid/uuid.dart' deferred as uuid show Uuid;

import '../../shared/extensions/logger_extension.dart';
import '../models/location_model.dart';
import '../network/api_client/imp/api_repo_imp.dart' deferred as api_repo_imp;
import '../network/api_client/repo/api_repo.dart' deferred as api_repo;
import '../network/models/api_return_model.dart';
import '../storage/local_preferences.dart' deferred as local_preferences;

class GoogleGeoCoding {
  final String _key = "AIzaSyDz0x8H1ijyGAbQEtsznK3glcrUEEtNA4M";
  final String _geocodeApi =
      "https://maps.googleapis.com/maps/api/geocode/json";
  final String _placesApi = "https://places.googleapis.com/v1/places";

  String? _extractAddressName(List<dynamic> addressComponents) {
    // Priority 1: establishment or point_of_interest
    for (var component in addressComponents) {
      List<dynamic> types = component['types'] ?? [];
      if (types.any((t) =>
          ["establishment", "point_of_interest", "landmark"].contains(t))) {
        return component['longText'] ??
            component['long_name'] ??
            component['shortText'] ??
            component['short_name'];
      }
    }
    // Priority 2: premise (if not just numeric)
    for (var component in addressComponents) {
      List<dynamic> types = component['types'] ?? [];
      if (types.contains("premise")) {
        String val = (component['longText'] ??
                component['long_name'] ??
                component['shortText'] ??
                component['short_name'] ??
                "")
            .toString();
        if (!RegExp(r'^\d+$').hasMatch(val)) {
          return val;
        }
      }
    }
    // Priority 3: sublocality or neighborhood
    for (var component in addressComponents) {
      List<dynamic> types = component['types'] ?? [];
      if (types.any((t) =>
          ["sublocality", "sublocality_level_1", "neighborhood"].contains(t))) {
        return component['longText'] ??
            component['long_name'] ??
            component['shortText'] ??
            component['short_name'];
      }
    }
    return null;
  }

  String? _formatAddress(String? address, {String? addressName}) {
    if (address == null) return null;
    // // Remove plus code (e.g. VJ64+G9H)
    // address =
    //     address.replaceAll(RegExp(r'^[A-Z0-9]{4}\+[A-Z0-9]{2,3},?\s*'), '');
    // // Remove leading house/plot/range numbers (e.g. 16-315, or 32,)
    // address = address.replaceFirst(RegExp(r'^\d+[-\d/]*\b,?\s*'), '');
    if (value_handler.ValueHandler.isTextNotEmptyOrNull(addressName)) {
      List<String> parts = address.split(', ');
      parts.removeWhere((element) {
        String cleanElement = element.trim().toLowerCase();
        String cleanName = addressName!.trim().toLowerCase();
        List<String> cleanElementParts = cleanElement.split(' ');
        List<String> cleanNameParts = cleanName.split(' ');
        return cleanElement == cleanName ||
            cleanElementParts.any((part) => cleanNameParts.contains(part));
      });
      address = parts.join(', ');
    }
    // Clean up any double commas or leading/trailing separators resulting from removal
    address = address.replaceAll(RegExp(r',\s*,'), ',').trim();
    if (address.startsWith(',')) address = address.substring(1).trim();
    if (address.endsWith(',')) {
      address = address.substring(0, address.length - 1).trim();
    }
    return address;
  }

  String? _formatAddress2(String? address) {
    if (address == null) return null;
    // Remove plus code (e.g. VJ64+G9H or 52X4+6XM anywhere in the string)
    address = address.replaceAll(
        RegExp(r'\b[A-Z0-9]{4,8}\+[A-Z0-9]{2,4}\b,?\s*'), '');
    // Remove leading house/plot/range numbers (e.g. 16-315, or 32,)
    address = address.replaceFirst(RegExp(r'^\d+[-\d/]*\b,?\s*'), '');

    // Clean up any double commas or leading/trailing separators resulting from removal
    address = address.replaceAll(RegExp(r',\s*,'), ',').trim();
    if (address.startsWith(',')) address = address.substring(1).trim();
    if (address.endsWith(',')) {
      address = address.substring(0, address.length - 1).trim();
    }
    return address;
  }

  Future<List<LocationModel>?> searchNearby(
      {required double latitude, required double longitude}) async {
    try {
      await Future.wait([
        api_repo.loadLibrary(),
        api_repo_imp.loadLibrary(),
        value_handler.loadLibrary(),
      ]);
      ApiReturnModel? response = await api_repo.ApiEngine.instance.callApi(
        tag: "SearchNearby",
        uri: "$_placesApi:searchNearby",
        method: api_repo_imp.Method.post,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _key,
          'X-Goog-FieldMask':
              'places.id,places.displayName,places.location,places.types,places.postalAddress,places.formattedAddress,places.viewport',
        },
        bodyData: api_repo_imp.BodyData.raw(
          body: {
            "maxResultCount": 3,
            "locationRestriction": {
              "circle": {
                "center": {
                  "latitude": latitude,
                  "longitude": longitude,
                },
                "radius": 25
              }
            }
          },
        ),
      );

      if (response?.statusCode == 200 && response?.responseString != null) {
        Map<String, dynamic> data = jsonDecode(response!.responseString!);
        List<dynamic> places = data['places'] ?? [];
        List<LocationModel> resultsList = [];
        for (var place in places) {
          String? addressName = place['displayName']?['text'];
          String? address = _formatAddress(place['formattedAddress'],
              addressName: addressName);

          double? placeLat = place['location']?['latitude'];
          double? placeLng = place['location']?['longitude'];

          double? neLat;
          double? neLng;
          double? swLat;
          double? swLng;

          var viewport = place['viewport'];
          if (viewport != null) {
            var low = viewport['low'];
            var high = viewport['high'];
            if (low != null && high != null) {
              neLat = high['latitude'];
              neLng = high['longitude'];
              swLat = low['latitude'];
              swLng = low['longitude'];
            }
          }

          String? postalCode = place['postalAddress']?['postalCode'];

          resultsList.add(LocationModel(
            locationId: place['id'],
            addressName: addressName,
            address: address,
            lat: placeLat ?? latitude,
            lng: placeLng ?? longitude,
            neLat: neLat,
            neLng: neLng,
            swLat: swLat,
            swLng: swLng,
            pinCode: postalCode,
            types: place['types'] != null
                ? List<String>.from(place['types'])
                : null,
          ));
        }
        return resultsList;
      } else {
        AppLog.i(
            "searchNearby failed with status: ${response?.statusCode}, body: ${response?.responseString}");
      }
    } catch (e, s) {
      AppLog.e(e.toString(), stackTrace: s);
    }
    return null;
  }

  Future<List<LocationModel>?> reverseGeocoding(
      {required double latitude, required double longitude}) async {
    try {
      await Future.wait([
        api_repo.loadLibrary(),
        api_repo_imp.loadLibrary(),
        value_handler.loadLibrary(),
      ]);
      ApiReturnModel? v = await api_repo.ApiEngine.instance.callApi(
          tag: "ReverseGeocoding",
          uri: _geocodeApi,
          headers: {'Content-Type': 'application/json'},
          queryParameters: {"latlng": "$latitude,$longitude", "key": _key},
          method: api_repo_imp.Method.get);

      if (v?.statusCode == 200 && v?.responseString != null) {
        Map<String, dynamic> data = jsonDecode(v!.responseString!);
        List<dynamic> results = data['results'] ?? [];
        List<LocationModel> resultsList = [];
        for (var result in results) {
          String? addressName;
          String? formattedAddress;
          String? postalCode;
          double? neLat;
          double? neLng;
          double? swLat;
          double? swLng;

          formattedAddress = _formatAddress(result['formatted_address']);

          var addressComponents = result['address_components'] as List?;
          if (addressComponents != null) {
            addressName = _extractAddressName(addressComponents);

            // Find postal code
            for (var component in addressComponents) {
              List<dynamic> types = component['types'] ?? [];
              if (types.contains('postal_code')) {
                postalCode = component['short_name'] ?? component['long_name'];
                break;
              }
            }
          }
          addressName ??= formattedAddress?.split(',').first.trim();

          var geometry = result['geometry'];
          if (geometry != null) {
            var bounds = geometry['bounds'] ?? geometry['viewport'];
            if (bounds != null) {
              var ne = bounds['northeast'];
              var sw = bounds['southwest'];
              if (ne != null) {
                neLat = ne['lat'] != null
                    ? double.tryParse(ne['lat'].toString())
                    : null;
                neLng = ne['lng'] != null
                    ? double.tryParse(ne['lng'].toString())
                    : null;
              }
              if (sw != null) {
                swLat = sw['lat'] != null
                    ? double.tryParse(sw['lat'].toString())
                    : null;
                swLng = sw['lng'] != null
                    ? double.tryParse(sw['lng'].toString())
                    : null;
              }
            }
          }

          resultsList.add(LocationModel(
              pinCode: postalCode,
              address: formattedAddress,
              addressName: addressName,
              lat: latitude,
              lng: longitude,
              neLat: neLat,
              neLng: neLng,
              swLat: swLat,
              swLng: swLng,
              types: result['types'] != null
                  ? List<String>.from(result['types'])
                  : null));
        }
        return resultsList;
      } else {
        AppLog.i(v?.responseString ?? "");
      }
    } catch (e) {
      AppLog.e(e.toString());
    }
    return null;
  }

  Future<LocationModel?> reverseGeocodingV2(
      {required double latitude, required double longitude}) async {
    await value_handler.loadLibrary();
    List<LocationModel>? results =
        await searchNearby(latitude: latitude, longitude: longitude);
    if (!(results?.isNotEmpty == true)) {
      results =
          await reverseGeocoding(latitude: latitude, longitude: longitude);
    }
    LocationModel? v = results?.firstOrNull;

    if (v != null) {
      if (results!.length > 1) {
        List<LocationModel>? v1 =
            await placeAutocomplete(input: v.address ?? "");
        String? name = (v1?.isNotEmpty == true &&
                value_handler.ValueHandler.isTextNotEmptyOrNull(
                    v1?.firstOrNull?.addressName))
            ? _formatAddress2(v1?.firstOrNull?.addressName)
            : null;
        if (value_handler.ValueHandler.isTextNotEmptyOrNull(name)) {
          v.addressName = name;
          v.address = _formatAddress2(v.address);
          return v;
        }
      }
      v.addressName = _formatAddress2(v.addressName);
      v.address = _formatAddress2(v.address);
      return v;
    }
    return null;
  }

  Future<LocationModel?> geocoding({required String address}) async {
    try {
      await Future.wait([api_repo.loadLibrary(), api_repo_imp.loadLibrary()]);
      ApiReturnModel? v = await api_repo.ApiEngine.instance.callApi(
          tag: "Geocoding",
          uri: _geocodeApi,
          headers: {'Content-Type': 'application/json'},
          queryParameters: {"address": address, "key": _key},
          method: api_repo_imp.Method.get);

      if (v?.statusCode == 200 && v?.responseString != null) {
        Map<String, dynamic> data = jsonDecode(v!.responseString!);
        List<dynamic> results = data['results'] ?? [];
        if (results.isEmpty) return null;
        var result = results[0];

        String? formattedAddress = result['formatted_address'];
        String? postalCode;
        double? neLat;
        double? neLng;
        double? swLat;
        double? swLng;
        double? lat;
        double? lng;

        var addressComponents = result['address_components'] as List?;
        if (addressComponents != null) {
          for (var component in addressComponents) {
            List<dynamic> types = component['types'] ?? [];
            if (types.contains('postal_code')) {
              postalCode = component['short_name'] ?? component['long_name'];
              break;
            }
          }
        }

        var geometry = result['geometry'];
        if (geometry != null) {
          var location = geometry['location'];
          if (location != null) {
            lat = location['lat'] != null
                ? double.tryParse(location['lat'].toString())
                : null;
            lng = location['lng'] != null
                ? double.tryParse(location['lng'].toString())
                : null;
          }
          var bounds = geometry['bounds'] ?? geometry['viewport'];
          if (bounds != null) {
            var ne = bounds['northeast'];
            var sw = bounds['southwest'];
            if (ne != null) {
              neLat = ne['lat'] != null
                  ? double.tryParse(ne['lat'].toString())
                  : null;
              neLng = ne['lng'] != null
                  ? double.tryParse(ne['lng'].toString())
                  : null;
            }
            if (sw != null) {
              swLat = sw['lat'] != null
                  ? double.tryParse(sw['lat'].toString())
                  : null;
              swLng = sw['lng'] != null
                  ? double.tryParse(sw['lng'].toString())
                  : null;
            }
          }
        }

        return LocationModel(
            pinCode: postalCode,
            address: formattedAddress,
            lat: lat,
            lng: lng,
            neLat: neLat,
            neLng: neLng,
            swLat: swLat,
            swLng: swLng,
            types: result['types'] != null
                ? List<String>.from(result['types'])
                : null);
      } else {
        AppLog.i(v?.responseString ?? "");
      }
    } catch (e) {
      AppLog.e(e.toString());
    }
    return null;
  }

  Future<List<LocationModel>?> placeAutocomplete(
      {required String input}) async {
    try {
      await Future.wait([api_repo.loadLibrary(), api_repo_imp.loadLibrary()]);
      String sessionToken = await _getSessionToken();

      ApiReturnModel? response = await api_repo.ApiEngine.instance.callApi(
          tag: "PlaceAutocomplete",
          uri: "$_placesApi:autocomplete",
          method: api_repo_imp.Method.post,
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': _key,
          },
          bodyData: api_repo_imp.BodyData.raw(body: {
            "input": input,
            "sessionToken": sessionToken,
            "includedRegionCodes": ["IN"]
          }));

      if (response?.statusCode == 200 && response?.responseString != null) {
        Map<String, dynamic> data = jsonDecode(response!.responseString!);
        List<dynamic> suggestions = data['suggestions'] ?? [];
        List<LocationModel> locationModels = [];
        for (var element in suggestions) {
          var placePrediction = element['placePrediction'];
          if (placePrediction != null) {
            List<dynamic> types = placePrediction['types'] ?? [];
            bool hasAny = types.any((t) => [
                  "street_address",
                  "premise",
                  "establishment",
                  "postal_code"
                ].contains(t));
            if (hasAny) {
              locationModels.add(LocationModel(
                  locationId: placePrediction["placeId"],
                  address: placePrediction["text"]?["text"]?.toString().trim(),
                  addressName: placePrediction["structuredFormat"]?["mainText"]
                          ?["text"]
                      ?.toString(),
                  types: List<String>.from(types)));
            }
          }
        }
        return locationModels;
      } else {
        AppLog.i(response?.responseString ?? "No response");
      }
    } catch (e, s) {
      AppLog.e(e.toString(), stackTrace: s);
    }
    return null;
  }

  Future<LocationModel?> placeDetails({required String placeId}) async {
    try {
      await Future.wait([
        api_repo.loadLibrary(),
        api_repo_imp.loadLibrary(),
        value_handler.loadLibrary(),
      ]);
      String sessionToken = await _getSessionToken();

      ApiReturnModel? response = await api_repo.ApiEngine.instance.callApi(
        tag: "PlaceDetails",
        uri: "$_placesApi/$placeId",
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _key,
          'X-Goog-FieldMask':
              'id,displayName,formattedAddress,location,viewport,addressComponents,types',
        },
        queryParameters: {"sessionToken": sessionToken},
        method: api_repo_imp.Method.get,
      );

      if (response?.statusCode == 200 && response?.responseString != null) {
        Map<String, dynamic> data = jsonDecode(response!.responseString!);
        String? addressName = data['displayName']?['text'];
        String? address = _formatAddress(
            data['formattedAddress'] ?? data['formatted_address'],
            addressName: addressName);

        String? postalCode;
        double? neLat;
        double? neLng;
        double? swLat;
        double? swLng;
        double? lat;
        double? lng;

        var addressComponents =
            data['addressComponents'] ?? data['address_components'];
        if (addressComponents is List) {
          // Extract address name if not already found
          if (addressName == null) {
            // Check for establishment, POI, or premise
            for (var component in addressComponents) {
              List<dynamic> types = component['types'] ?? [];
              if (types.any((t) => [
                    "establishment",
                    "point_of_interest",
                    "landmark"
                  ].contains(t))) {
                addressName = component['longText'] ??
                    component['long_name'] ??
                    component['shortText'] ??
                    component['short_name'];
                break;
              }
            }
            if (addressName == null) {
              for (var component in addressComponents) {
                List<dynamic> types = component['types'] ?? [];
                if (types.contains("premise")) {
                  String val = (component['longText'] ??
                          component['long_name'] ??
                          component['shortText'] ??
                          component['short_name'] ??
                          "")
                      .toString();
                  if (!RegExp(r'^\d+$').hasMatch(val)) {
                    addressName = val;
                    break;
                  }
                }
              }
            }
          }

          // Extract postal code
          for (var component in addressComponents) {
            List<dynamic> types = component['types'] ?? [];
            if (types.contains('postal_code')) {
              postalCode = component['shortText'] ??
                  component['short_name'] ??
                  component['longText'] ??
                  component['long_name'];
              break;
            }
          }
        }
        addressName ??= address?.split(',').first.trim();

        // Parse coordinates
        var location = data['location'] ?? data['geometry']?['location'];
        if (location != null) {
          var latVal = location['latitude'] ?? location['lat'];
          var lngVal = location['longitude'] ?? location['lng'];
          lat = latVal != null ? double.tryParse(latVal.toString()) : null;
          lng = lngVal != null ? double.tryParse(lngVal.toString()) : null;
        }

        // Parse viewport / bounds
        var viewport = data['viewport'] ??
            data['geometry']?['viewport'] ??
            data['geometry']?['bounds'];
        if (viewport != null) {
          var low = viewport['low'] ?? viewport['southwest'];
          var high = viewport['high'] ?? viewport['northeast'];
          if (low != null && high != null) {
            var lowLat = low['latitude'] ?? low['lat'];
            var lowLng = low['longitude'] ?? low['lng'];
            var highLat = high['latitude'] ?? high['lat'];
            var highLng = high['longitude'] ?? high['lng'];

            swLat = lowLat != null ? double.tryParse(lowLat.toString()) : null;
            swLng = lowLng != null ? double.tryParse(lowLng.toString()) : null;
            neLat =
                highLat != null ? double.tryParse(highLat.toString()) : null;
            neLng =
                highLng != null ? double.tryParse(highLng.toString()) : null;
          }
        }

        return LocationModel(
            locationId: placeId,
            pinCode: postalCode,
            address: address,
            addressName: addressName,
            lat: lat,
            lng: lng,
            neLat: neLat,
            neLng: neLng,
            swLat: swLat,
            swLng: swLng,
            types: data['types'] != null
                ? List<String>.from(data['types'])
                : null);
      } else {
        AppLog.i(response?.responseString ?? "No response");
      }
    } catch (e, s) {
      AppLog.e(e.toString(), stackTrace: s);
    }
    return null;
  }

  Future<String> _getSessionToken() async {
    await Future.wait([
      local_preferences.loadLibrary(),
      value_handler.loadLibrary(),
      uuid.loadLibrary(),
    ]);
    String? sessionToken = await local_preferences.LocalPreferences()
        .getString(
            key: local_preferences.LocalPreferences.googleGeoCodingSessionToken);
    String? googleGeoCodingSessionTokenTime = await local_preferences
            .LocalPreferences()
        .getString(
            key: local_preferences
                .LocalPreferences.googleGeoCodingSessionTokenTime);
    Duration? duration;
    if (value_handler.ValueHandler.isTextNotEmptyOrNull(
        googleGeoCodingSessionTokenTime)) {
      duration = value_handler.ValueHandler.dateTimeCompare(
          dateTime: googleGeoCodingSessionTokenTime,
          compareWithDate: DateTime.now());
    }
    if (duration != null &&
        duration.inMinutes.abs() < 5 &&
        value_handler.ValueHandler.isTextNotEmptyOrNull(sessionToken)) {
      return sessionToken!;
    } else {
      sessionToken = uuid.Uuid().v4();
      await local_preferences.LocalPreferences().setString(
          key: local_preferences.LocalPreferences.googleGeoCodingSessionToken,
          value: sessionToken);
      await local_preferences.LocalPreferences().setString(
          key: local_preferences
              .LocalPreferences.googleGeoCodingSessionTokenTime,
          value: DateTime.now().toString());
      return sessionToken;
    }
  }
}
