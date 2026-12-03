import 'dart:convert';
import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import 'auth_service.dart';

/// Client for the separately installable Yana Used Bike Marketplace plugin.
/// Authentication uses the app's existing WordPress JWT session.
class UsedBikeMarketplaceApi {
  static final UsedBikeMarketplaceApi instance = UsedBikeMarketplaceApi._();
  UsedBikeMarketplaceApi._();

  final _auth = AuthService();
  Uri _uri(String route, [Map<String, String>? query]) {
    final base = Uri.parse(Config.baseUrl);
    final root = '${base.scheme}://${base.host}';
    return Uri.parse(
      '$root/wp-json/yana-bikes/v1/$route',
    ).replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers({bool json = true}) async {
    final token = await _auth.getToken();
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  dynamic _decode(http.Response response) {
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map ? (data['message'] ?? data['code']) : null;
      throw UsedBikeApiException(
        (message ?? 'Marketplace request failed (${response.statusCode}).')
            .toString(),
      );
    }
    return data;
  }

  Future<List<Map<String, dynamic>>> browse({
    Map<String, String> filters = const {},
  }) async {
    final data = _decode(
      await http
          .get(_uri('listings', filters), headers: await _headers(json: false))
          .timeout(const Duration(seconds: 20)),
    );
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> details(int id) async =>
      Map<String, dynamic>.from(
        _decode(
          await http.get(
            _uri('listings/$id'),
            headers: await _headers(json: false),
          ),
        ),
      );
  Future<List<Map<String, dynamic>>> myListings() async {
    final data = _decode(
      await http.get(_uri('me/listings'), headers: await _headers(json: false)),
    );
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> requestOtp(String phone) async => _decode(
    await http.post(
      _uri('otp/request'),
      headers: await _headers(),
      body: jsonEncode({'phone': phone}),
    ),
  );
  Future<void> verifyOtp(String phone, String code) async => _decode(
    await http.post(
      _uri('otp/verify'),
      headers: await _headers(),
      body: jsonEncode({'phone': phone, 'code': code}),
    ),
  );

  Future<String> uploadPhoto(File file) async {
    final webp = await FlutterImageCompress.compressWithFile(
      file.path,
      minWidth: 1200,
      minHeight: 1200,
      quality: 65,
      format: CompressFormat.webp,
      keepExif: false,
    );
    if (webp == null || webp.isEmpty) {
      throw const UsedBikeApiException('Could not compress bike photo.');
    }
    final originalName = file.uri.pathSegments.last;
    final safeName = originalName.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final request = http.MultipartRequest('POST', _uri('media'));
    request.headers.addAll(await _headers(json: false));
    request.files.add(
      http.MultipartFile.fromBytes('file', webp, filename: '$safeName.webp'),
    );
    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = http.Response(
      await streamed.stream.bytesToString(),
      streamed.statusCode,
    );
    final data = _decode(response);
    if (data is! Map || data['url'] == null)
      throw const UsedBikeApiException('Photo upload returned no URL.');
    return data['url'].toString();
  }

  Future<Map<String, dynamic>> submitListing(
    Map<String, dynamic> listing,
  ) async => Map<String, dynamic>.from(
    _decode(
      await http.post(
        _uri('listings'),
        headers: await _headers(),
        body: jsonEncode(listing),
      ),
    ),
  );
  Future<List<Map<String, dynamic>>> adminListings({
    String status = 'pending',
  }) async {
    final data = _decode(
      await http.get(
        _uri('admin/listings', {'status': status}),
        headers: await _headers(json: false),
      ),
    );
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> setListingStatus(int id, String status) async => _decode(
    await http.post(
      _uri('admin/listings/$id/status'),
      headers: await _headers(),
      body: jsonEncode({'status': status}),
    ),
  );
}

class UsedBikeApiException implements Exception {
  final String message;
  const UsedBikeApiException(this.message);
  @override
  String toString() => message;
}
