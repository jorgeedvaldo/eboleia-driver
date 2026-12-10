import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:get/get_connect/http/src/request/request.dart';
import 'package:ride_sharing_user_app/data/error_response.dart';
import 'package:ride_sharing_user_app/helper/app_state_helper.dart';
import 'package:ride_sharing_user_app/helper/trip_data_freshness.dart';

import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;


import 'package:path/path.dart';

class ApiClient extends GetxService {
  final String appBaseUrl;
  final SharedPreferences sharedPreferences;
  static final String noInternetMessage = 'connection_to_api_server_failed'.tr;
  final int timeoutInSeconds = 30;
  final int multipartTimeoutInSeconds = 60;
  /// Shared client so connections (and TLS sessions) are kept alive across requests.
  final http.Client _client = http.Client();

  late String token;
  late Map<String, String> _mainHeaders;

  ApiClient({required this.appBaseUrl, required this.sharedPreferences}) {
    token = sharedPreferences.getString(AppConstants.token) ?? '';
    if(kDebugMode) {
      print('Token: $token');
    }
    updateHeader(
      token, sharedPreferences.getString(AppConstants.languageCode) ?? '', '',
    );
  }

  void updateHeader(String token, String? languageCode, String zoneId) {
    Map<String, String> header = {
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept' : 'application/json',
      AppConstants.localization: languageCode ?? AppConstants.languages[0].languageCode,
      'zoneId' : zoneId,
      'Authorization': 'Bearer $token',

    };
    _mainHeaders = header;
  }

  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers}) async {
    try {
      if(kDebugMode) {
        log('====> API Call: $uri\nHeader: $_mainHeaders');
      }
      http.Response response = await _client.get(
        Uri.parse(appBaseUrl+uri),
        headers: _withAppState(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  /// [headers] (or the main headers) plus `X-App-State`, so the server knows whether the app is in
  /// front (socket first, push as fallback). Servers without the feature ignore the header.
  Map<String, String> _withAppState(Map<String, String>? headers) => {
    ...(headers ?? _mainHeaders),
    AppConstants.appStateHeader: AppStateHelper.headerValue,
  };

  /// The main headers plus [extra] (extra wins), for calls that need one more header.
  Map<String, String> headersWith(Map<String, String> extra) => {..._mainHeaders, ...extra};

  static const String _etagKeyPrefix = 'etag_';
  static const String _etagBodyKeyPrefix = 'etag_body_';

  /// GET for rarely changing data (zones, configuration, reason lists): sends the ETag of the copy
  /// saved last time and, when the server answers 304, returns that copy as a 200 response.
  Future<Response> getDataWithEtag(String uri) async {
    final String? cachedEtag = sharedPreferences.getString('$_etagKeyPrefix$uri');
    final String? cachedBody = sharedPreferences.getString('$_etagBodyKeyPrefix$uri');
    final bool hasCache = cachedEtag != null && cachedBody != null;

    final Response response = await getData(uri, headers: hasCache ? headersWith({'If-None-Match': cachedEtag}) : null);

    if(response.statusCode == 304 && hasCache) {
      try {
        return Response(statusCode: 200, body: await _decodeJsonBody(cachedBody, cachedBody.length), bodyString: cachedBody, headers: response.headers);
      } catch (_) {
        // Saved copy is unreadable: drop it and fetch the full response once.
        await clearEtagCache(uri);
        return getData(uri);
      }
    }

    final String? etag = response.headers?['etag'];
    if(response.statusCode == 200 && etag != null && etag.isNotEmpty && response.bodyString != null) {
      await sharedPreferences.setString('$_etagKeyPrefix$uri', etag);
      await sharedPreferences.setString('$_etagBodyKeyPrefix$uri', response.bodyString!);
    }
    return response;
  }

  Future<void> clearEtagCache(String uri) async {
    await sharedPreferences.remove('$_etagKeyPrefix$uri');
    await sharedPreferences.remove('$_etagBodyKeyPrefix$uri');
  }

  Future<Response> postData(String uri, dynamic body, {Map<String, String>? headers}) async {
    TripDataFreshness.invalidateForRequest(uri);
    try {
      if(kDebugMode) {
        log('====> API Call: $uri\nHeader: $_mainHeaders');
        log('====> API Body: $body');
      }
      http.Response response = await _client.post(
        Uri.parse(appBaseUrl+uri),
        body: jsonEncode(body),
        headers: _withAppState(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    } finally {
      // Again after the call (also done before it): a write may change a trip Home shows.
      TripDataFreshness.invalidateForRequest(uri);
    }
  }

  Future<Response> postMultipartData(
      String uri, Map<String, String> body,
      List<MultipartBody> multipartBody,
      MultipartBody? logo, List<MultipartDocument> otherFile,
      {Map<String, String>? headers, Map<String, String>? additionalData}
      ) async {
    TripDataFreshness.invalidateForRequest(uri);
    try {
      if(kDebugMode) {
        log('====> API Call: $uri\nHeader: $_mainHeaders');
        log('====> API Body: $body with ${multipartBody.length} picture  with ${otherFile.length} documents');
        print('====> additional Data: $additionalData');
      }
      http.MultipartRequest request = http.MultipartRequest('POST', Uri.parse(appBaseUrl+uri));
      request.headers.addAll(_withAppState(headers));

      if(logo != null){
        if(logo.file != null) {
          Uint8List list = await logo.file!.readAsBytes();
          final bool isJpeg = list.length > 2 && list[0] == 0xFF && list[1] == 0xD8;
          request.files.add(http.MultipartFile.fromBytes(
            logo.key, list,
            filename: '${DateTime.now().toString()}.${isJpeg ? 'jpg' : 'png'}',
          ));
        }
      }

      if(multipartBody.isNotEmpty){
        for(MultipartBody multipart in multipartBody) {
          if(multipart.file != null) {
            Uint8List list = await multipart.file!.readAsBytes();
            request.files.add(http.MultipartFile.fromBytes(
              multipart.key, list,
              filename: multipart.file?.path.split('/').last,
            ));
          }
        }
      }

      if(additionalData != null){
        request.fields.addAll(additionalData);
      }

      if(otherFile.isNotEmpty){
        for(MultipartDocument file in otherFile){
          File aaa = File(file.file!.path);
          Uint8List list0 = await aaa.readAsBytes();
          var part = http.MultipartFile.fromBytes('other_documents[]', list0, filename: basename(aaa.path));
          request.files.add(part);
        }
      }



      request.fields.addAll(body);
      http.Response response = await _sendMultipart(request);
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    } finally {
      // Again after the call (also done before it): a write may change a trip Home shows.
      TripDataFreshness.invalidateForRequest(uri);
    }
  }


  Future<Response> postMultipartDataConversation(
      String? uri,
      Map<String, String> body,
      List<MultipartBody>? multipartBody,
      {Map<String, String>? headers,XFile? otherFile}) async {
    TripDataFreshness.invalidateForRequest(uri);
    try {
      http.MultipartRequest request = http.MultipartRequest('POST', Uri.parse(appBaseUrl+uri!));
      request.headers.addAll(_withAppState(headers));

      if(otherFile != null) {
        String fileExtension = extension(otherFile.name).replaceFirst('.', '').toLowerCase();
        bool isAudio = AppConstants.audioFileExtensions.contains(fileExtension);
        Uint8List otherFileBytes = await otherFile.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(isAudio ? 'voice_message' : 'files[${multipartBody!.length}]', otherFileBytes, filename: basename(otherFile.name)));

      }
      if(multipartBody!=null){
        for(MultipartBody multipart in multipartBody) {
          Uint8List list = await multipart.file!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes(
            multipart.key, list, filename:'${DateTime.now().toString()}.png',
          ));
        }
      }
      request.fields.addAll(body);
      http.Response response = await _sendMultipart(request);
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    } finally {
      // Again after the call (also done before it): a write may change a trip Home shows.
      TripDataFreshness.invalidateForRequest(uri);
    }
  }

  Future<Response> postMultipartMergeWithImageAndDocument(
      String? uri,
      Map<String, String> body,
      List<MultipartBody>? multipartBody,
      {Map<String, String>? headers,List<MultipartDocument>? documents}) async {
    TripDataFreshness.invalidateForRequest(uri);

      if(kDebugMode){
        print('====> API Call: $uri\nHeader: $_mainHeaders');
        print('====> API Body: $body with ${multipartBody?.length} picture with ${documents?.length} Document');
      }

    try {
      int i = 0;
      http.MultipartRequest request = http.MultipartRequest('POST', Uri.parse(appBaseUrl+uri!));
      request.headers.addAll(_withAppState(headers));

      if(multipartBody!=null){
        for(MultipartBody multipart in multipartBody) {
          Uint8List list = await multipart.file!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes(
            'files[$i]', list, filename:'${DateTime.now().toString()}.png',
          ));
          i++;
        }
      }

      if(documents != null) {
        for(MultipartDocument document in documents){
          Uint8List documentBytes = await document.file!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('files[$i]', documentBytes, filename: basename(document.file!.name)));
          i++;
        }
      }

      request.fields.addAll(body);
      http.Response response = await _sendMultipart(request);
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    } finally {
      // Again after the call (also done before it): a write may change a trip Home shows.
      TripDataFreshness.invalidateForRequest(uri);
    }
  }

  /// Sends a multipart request over the shared client with a timeout so
  /// uploads cannot hang their spinners indefinitely.
  Future<http.Response> _sendMultipart(http.MultipartRequest request) async {
    return http.Response.fromStream(
      await _client.send(request).timeout(Duration(seconds: multipartTimeoutInSeconds)),
    ).timeout(Duration(seconds: multipartTimeoutInSeconds));
  }



  Future<Response> putData(String uri, dynamic body, {Map<String, String>? headers}) async {
    TripDataFreshness.invalidateForRequest(uri);
    try {
      if(kDebugMode) {
        log('====> API Call: $uri\nHeader: $_mainHeaders');
        log('====> API Body: $body');
      }
      http.Response response = await _client.put(
        Uri.parse(appBaseUrl+uri),
        body: jsonEncode(body),
        headers: _withAppState(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    } finally {
      // Again after the call (also done before it): a write may change a trip Home shows.
      TripDataFreshness.invalidateForRequest(uri);
    }
  }

  Future<Response> deleteData(String uri, {Map<String, String>? headers}) async {
    TripDataFreshness.invalidateForRequest(uri);
    try {
      if(kDebugMode) {
        log('====> API Call: $uri\nHeader: $_mainHeaders');
      }
      http.Response response = await _client.delete(
        Uri.parse(appBaseUrl+uri),
        headers: _withAppState(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    } finally {
      // Again after the call (also done before it): a write may change a trip Home shows.
      TripDataFreshness.invalidateForRequest(uri);
    }
  }

  /// Bodies above this size are decoded on a background isolate to avoid UI jank.
  static const int _isolateDecodeThresholdBytes = 50 * 1024;

  /// JSON-decodes [source]; on a background isolate when it is larger than the threshold.
  static Future<dynamic> _decodeJsonBody(String source, int sizeInBytes) async {
    return sizeInBytes > _isolateDecodeThresholdBytes ? await compute(_decodeJson, source) : jsonDecode(source);
  }

  Future<Response> handleResponse(http.Response response, String uri) async {
    // http decodes the bytes (with the response charset) on every `body` read, so read it once.
    final String bodyString = response.body;
    dynamic body;
    try {
      body = await _decodeJsonBody(bodyString, response.bodyBytes.length);
    // ignore: empty_catches
    }catch(e) {}
    Response localResponse = Response(
      body: body ?? bodyString, bodyString: bodyString,
      request: Request(headers: response.request!.headers, method: response.request!.method, url: response.request!.url),
      headers: response.headers, statusCode: response.statusCode, statusText: response.reasonPhrase,
    );
    if(localResponse.statusCode != 200 && localResponse.body != null && localResponse.body is !String) {
      if(localResponse.body.toString().startsWith('{errors: [{code:')) {
        ErrorResponse errorResponse = ErrorResponse.fromJson(localResponse.body);
        localResponse = Response(statusCode: localResponse.statusCode, body: localResponse.body, statusText: errorResponse.errors![0].message);
      }else if(localResponse.body.toString().startsWith('{message')) {
        localResponse = Response(statusCode: localResponse.statusCode, body: localResponse.body, statusText: localResponse.body['message']);
      }
    }else if(localResponse.statusCode != 200 && localResponse.body == null) {
      localResponse = Response(statusCode: 0, statusText: noInternetMessage);
    }
    if(kDebugMode) {
      log('====> API Response: [${localResponse.statusCode}] $uri\n${localResponse.body}');
    }
    return localResponse;
  }
}

dynamic _decodeJson(String source) => jsonDecode(source);

class MultipartBody {
  String key;
  XFile? file;
  MultipartBody(this.key, this.file);
}

class MultipartDocument {
  String key;
  XFile? file;
  MultipartDocument(this.key, this.file);
}
