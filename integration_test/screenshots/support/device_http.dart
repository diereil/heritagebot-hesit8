// HERITAGEBOT - PHONE SCREENSHOT RUNS: keep Gemini/Cloudinary calls on the
// test's fake server.
//
// On the host, `http.runWithClient(body, fakeClient)` covers every request a
// test triggers. On a phone, frames are driven by the device, so requests
// started while the app builds its screens run outside that zone and would
// reach the real internet. This HttpOverrides routes every request to
// Gemini (googleapis.com) or Cloudinary to the fake client of the test that
// is currently running; all other traffic (e.g. map tiles) is unchanged.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Fake client of the running test (null: the test uses no fake server).
http.Client? deviceFakeClient;

/// Called inside a test body: remembers the fake client when the test runs
/// inside `http.runWithClient(..., fakeClient)`.
void rememberZoneFakeClient() {
  final client = http.Client();
  if (client is MockClient) {
    deviceFakeClient = client;
  } else {
    client.close();
  }
}

bool _isFakedHost(Uri url) =>
    url.host.endsWith('googleapis.com') || url.host.endsWith('cloudinary.com');

class DeviceHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _RoutingHttpClient(super.createHttpClient(context));
}

class _RoutingHttpClient implements HttpClient {
  _RoutingHttpClient(this._real);
  final HttpClient _real;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    final fake = deviceFakeClient;
    if (fake != null && _isFakedHost(url)) {
      return Future.value(_FakeRequest(method, url, fake));
    }
    return _real.openUrl(method, url);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);
  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);
  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);

  @override
  void close({bool force = false}) => _real.close(force: force);

  @override
  bool get autoUncompress => _real.autoUncompress;
  @override
  set autoUncompress(bool value) => _real.autoUncompress = value;
  @override
  Duration? get connectionTimeout => _real.connectionTimeout;
  @override
  set connectionTimeout(Duration? value) => _real.connectionTimeout = value;
  @override
  Duration get idleTimeout => _real.idleTimeout;
  @override
  set idleTimeout(Duration value) => _real.idleTimeout = value;
  @override
  int? get maxConnectionsPerHost => _real.maxConnectionsPerHost;
  @override
  set maxConnectionsPerHost(int? value) => _real.maxConnectionsPerHost = value;
  @override
  String? get userAgent => _real.userAgent;
  @override
  set userAgent(String? value) => _real.userAgent = value;
  @override
  set badCertificateCallback(
          bool Function(X509Certificate cert, String host, int port)? callback) =>
      _real.badCertificateCallback = callback;
  @override
  set findProxy(String Function(Uri url)? f) => _real.findProxy = f;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest implements HttpClientRequest {
  _FakeRequest(this.method, this.uri, this._client);

  @override
  final String method;
  @override
  final Uri uri;
  final http.Client _client;
  final BytesBuilder _body = BytesBuilder();
  final Completer<HttpClientResponse> _done = Completer<HttpClientResponse>();

  @override
  final HttpHeaders headers = _Headers();
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  int contentLength = -1;
  @override
  bool persistentConnection = true;
  @override
  bool bufferOutput = true;
  @override
  Encoding encoding = utf8;

  @override
  void add(List<int> data) => _body.add(data);
  @override
  void write(Object? object) => _body.add(encoding.encode('$object'));
  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.forEach(_body.add);
  @override
  Future<void> flush() async {}

  @override
  Future<HttpClientResponse> close() async {
    if (_done.isCompleted) return _done.future;
    final request = http.Request(method, uri)..bodyBytes = _body.takeBytes();
    (headers as _Headers).values.forEach((k, v) => request.headers[k] = v.join(','));
    final response = await _client.send(request);
    _done.complete(_FakeResponse(response));
    return _done.future;
  }

  @override
  Future<HttpClientResponse> get done => _done.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this._response) {
    _response.headers.forEach((k, v) => headers.set(k, v));
  }
  final http.StreamedResponse _response;

  @override
  final HttpHeaders headers = _Headers();
  @override
  int get statusCode => _response.statusCode;
  @override
  String get reasonPhrase => _response.reasonPhrase ?? '';
  @override
  int get contentLength => _response.contentLength ?? -1;
  @override
  bool get isRedirect => false;
  @override
  bool get persistentConnection => false;
  @override
  List<RedirectInfo> get redirects => const <RedirectInfo>[];
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      _response.stream.listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Headers implements HttpHeaders {
  final Map<String, List<String>> values = <String, List<String>>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) =>
      values[name.toLowerCase()] = <String>['$value'];
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) =>
      (values[name.toLowerCase()] ??= <String>[]).add('$value');
  @override
  List<String>? operator [](String name) => values[name.toLowerCase()];
  @override
  String? value(String name) => values[name.toLowerCase()]?.join(',');
  @override
  void remove(String name, Object value) =>
      values[name.toLowerCase()]?.remove('$value');
  @override
  void removeAll(String name) => values.remove(name.toLowerCase());
  @override
  void forEach(void Function(String name, List<String> values) action) =>
      values.forEach(action);
  @override
  ContentType? get contentType {
    final v = value(HttpHeaders.contentTypeHeader);
    return v == null ? null : ContentType.parse(v);
  }

  @override
  set contentType(ContentType? type) {
    if (type != null) set(HttpHeaders.contentTypeHeader, type.toString());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
