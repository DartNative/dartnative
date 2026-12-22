// A check of the client's interceptors, run on the device.
//
//   dn run --dart-define=HTTP_INTERCEPTOR_CHECK=true
//
// prints one line per check, each starting with [HttpInterceptorCheck].
//
// The requests go to a small server this file starts inside the app, on the
// device's own address, so nothing leaves the device. It answers with what
// it received, asks for a token on one path, and writes a large body at a
// set pace on another.
//
// What an interceptor's handlers do to a request is checked on a computer
// (test/interceptor_test.dart). This file checks the client's part: that
// every way to send a request goes through the interceptors, what each
// returns when an interceptor answers in its place, and what they cost.
//
// On Android a debug build may talk plain HTTP to that address:
// android/app/src/debug/res/xml/network_security_config.xml.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dartnative_http/http.dart';
import 'package:http/http.dart' as http;

/// Whether this run was asked for the check.
const bool interceptorCheckRequested = bool.fromEnvironment('HTTP_INTERCEPTOR_CHECK');

const _mb = 1024 * 1024;

/// A request the server received.
class _Seen {
  _Seen(this.method, this.path, this.check, this.authorization, this.body);
  final String method;
  final String path;

  /// Its `x-check` and `authorization` headers, and its body.
  final String? check;
  final String? authorization;
  final List<int> body;

  /// For `/big`: the bytes of the answer written so far, and whether the
  /// client dropped the connection before the last one.
  int written = 0;
  bool cut = false;
}

/// The server inside the app. The path chooses the answer:
///
/// - `/redirect`: 302 to `/echo`
/// - `/auth`: 401 without `authorization: Bearer good`
/// - `/auth-empty`: the same, and its 401 has no body
/// - `/closed`: 401 whatever it is sent
/// - `/html`: 404 with a page of HTML
/// - `/gateway/…`: 502 with a page of HTML the first time a path is asked
///   for, then as any other path
/// - `/busy/…`: 503 the first time a path is asked for, then as any other;
///   `/busy/slow` answers after two seconds from the second time on
/// - `/token`: the text `good`, after a moment
/// - `/slow`: its answer after two seconds
/// - `/big`: 8 MB at 4 MB a second, on the connection's bare socket, which
///   tells when the client drops it
/// - any other: 200 and, as JSON, what it received: the method, the path,
///   the `x-check` header and the body as text
class _Server {
  late final HttpServer _server;
  final requests = <_Seen>[];
  int tokens = 0;

  Uri url(String path) => Uri.parse('http://127.0.0.1:${_server.port}$path');

  Iterable<_Seen> at(String path) => requests.where((seen) => seen.path == path);

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) => unawaited(_answer(request)));
  }

  Future<void> stop() => _server.close(force: true);

  static const bigSize = 8 * _mb;

  Future<void> _answer(HttpRequest request) async {
    try {
      final body = await request.fold<List<int>>(<int>[], (all, piece) => all..addAll(piece));
      final seen = _Seen(request.method, request.uri.path, request.headers.value('x-check'),
          request.headers.value(HttpHeaders.authorizationHeader), body);
      requests.add(seen);
      final response = request.response;
      switch (seen.path) {
        case '/redirect':
          response.statusCode = HttpStatus.found;
          response.headers.set(HttpHeaders.locationHeader, '/echo');
          await response.close();
          return;
        case '/token':
          tokens++;
          await Future<void>.delayed(const Duration(milliseconds: 40));
          response.write('good');
          await response.close();
          return;
        case '/big':
          response.headers.contentType = ContentType.binary;
          response.contentLength = bigSize;
          final socket = await response.detachSocket();
          var whole = false;
          void gone([Object? _]) {
            if (!whole) seen.cut = true;
          }

          socket.listen((_) {}, onDone: gone, onError: gone);
          final piece = Uint8List(32 * 1024);
          while (seen.written < bigSize && !seen.cut) {
            socket.add(piece);
            await socket.flush();
            seen.written += piece.length;
            await Future<void>.delayed(const Duration(milliseconds: 8));
          }
          if (!seen.cut) whole = true;
          await socket.close();
          return;
        case '/slow':
          await Future<void>.delayed(const Duration(seconds: 2));
        case '/auth':
          if (seen.authorization != 'Bearer good') {
            response.statusCode = HttpStatus.unauthorized;
          }
        case '/auth-empty':
          if (seen.authorization != 'Bearer good') {
            response.statusCode = HttpStatus.unauthorized;
            await response.close();
            return;
          }
        case '/closed':
          response.statusCode = HttpStatus.unauthorized;
        case '/html':
          response.statusCode = HttpStatus.notFound;
          response.headers.contentType = ContentType.html;
          response.write('<html><body>Not here.</body></html>');
          await response.close();
          return;
      }
      final first = at(seen.path).length == 1;
      if (seen.path.startsWith('/gateway/') && first) {
        response.statusCode = HttpStatus.badGateway;
        response.headers.contentType = ContentType.html;
        response.write('<html><body>Bad gateway.</body></html>');
        await response.close();
        return;
      }
      if (seen.path.startsWith('/busy/')) {
        if (first) {
          response.statusCode = HttpStatus.serviceUnavailable;
        } else if (seen.path == '/busy/slow') {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
      response.headers.contentType = ContentType.json;
      if (request.method != 'HEAD') {
        response.write(jsonEncode({
          'method': seen.method,
          'path': seen.path,
          'check': seen.check,
          'body': utf8.decode(body, allowMalformed: true),
        }));
      }
      await response.close();
    } catch (_) {
      // The app cancelled, and the connection went away with it.
    }
  }
}

/// An interceptor that marks every request with `x-check`, and counts what
/// it was called with.
class _Marking extends Interceptor {
  int requests = 0;
  int errors = 0;

  /// The kinds of the responses it received, in order.
  final kinds = <String>[];

  @override
  void onRequest(http.BaseRequest request, RequestInterceptorHandler handler) {
    requests++;
    request.headers['x-check'] = '1';
    handler.next(request);
  }

  @override
  void onResponse(http.BaseResponse response, ResponseInterceptorHandler handler) {
    kinds.add(switch (response) {
      http.Response() => 'Response',
      http.StreamedResponse() => 'StreamedResponse',
      JsonResponse() => 'JsonResponse',
      _ => '${response.runtimeType}',
    });
    handler.next(response);
  }

  @override
  void onError(http.ClientException error, ErrorInterceptorHandler handler) {
    errors++;
    handler.next(error);
  }
}

dynamic _json(http.Response response) => jsonDecode(response.body);

/// On an isolate of its own: a client with an interceptor there, and what
/// the server saw of its `get` and its `getJson`.
Future<List<Object?>> _onIsolate(String url) async {
  final client = NativeHttpClient(cache: false)
    ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      request.headers['x-check'] = 'isolate';
      handler.next(request);
    }));
  try {
    final whole = await client.get(Uri.parse(url));
    final json = await client.getJson(Uri.parse(url));
    return [_json(whole)['check'], json.json['check']];
  } finally {
    client.close();
  }
}

/// A function of its own, so that what is sent to the isolate holds this one
/// value and nothing of the check's.
Future<List<Object?>> _inIsolate(String url) => Isolate.run(() => _onIsolate(url));

/// Runs every check and returns its lines: `PASS …`, `FAIL …`, `NOTE …`,
/// and a last line with the counts.
Future<List<String>> runInterceptorCheck() async {
  final lines = <String>[];
  Future<void> check(String what, Future<bool> Function() holds) async {
    try {
      lines.add('${await holds() ? 'PASS' : 'FAIL'} $what');
    } on Object catch (e) {
      lines.add('FAIL $what (threw $e)');
    }
  }

  final server = _Server();
  await server.start();
  final echo = server.url('/echo');
  final folder = Directory.systemTemp.createTempSync('interceptor_check');
  final file = File('${folder.path}/body.txt')..writeAsStringSync('from a file');

  try {
    // ── What they cost ─────────────────────────────────────────────────────
    // First, while the app starts: later in the app's life the same requests
    // take longer on the simulator, so only timings from the same moment
    // compare.
    await _cost(lines, server);

    // ── Every way to send a request goes through the interceptors ──────────
    {
      final client = NativeHttpClient(cache: false);
      await check('a new client has no interceptors, and sends as before', () async {
        final response = await client.get(echo);
        return client.interceptors.isEmpty && response.statusCode == 200 && _json(response)['check'] == null;
      });

      final marking = _Marking();
      client.interceptors.add(marking);
      server.requests.clear();

      Future<bool> marked(String method, Future<http.BaseResponse> Function() send, String kind,
          {String path = '/echo'}) async {
        final requests = marking.requests;
        final kinds = marking.kinds.length;
        final response = await send();
        if (response is http.StreamedResponse) await response.stream.drain<void>();
        final seen = server.at(path).last;
        return response.statusCode == 200 &&
            seen.method == method &&
            seen.check == '1' &&
            marking.requests == requests + 1 &&
            marking.kinds.length == kinds + 1 &&
            marking.kinds.last == kind;
      }

      await check('get', () => marked('GET', () => client.get(echo), 'Response'));
      await check('post', () => marked('POST', () => client.post(echo, body: 'a'), 'Response'));
      await check('put', () => marked('PUT', () => client.put(echo, body: 'a'), 'Response'));
      await check('patch', () => marked('PATCH', () => client.patch(echo, body: 'a'), 'Response'));
      await check('delete', () => marked('DELETE', () => client.delete(echo), 'Response'));
      await check('head', () => marked('HEAD', () => client.head(echo), 'Response'));
      await check('putFile', () async {
        final ok = await marked('PUT', () => client.putFile(echo, file.path), 'Response');
        return ok && utf8.decode(server.at('/echo').last.body) == 'from a file';
      });
      await check('send', () => marked('GET', () => client.send(http.Request('GET', echo)), 'StreamedResponse'));
      await check('send, a FileRequest',
          () => marked('POST', () => client.send(FileRequest('POST', echo, file.path)), 'StreamedResponse'));
      await check('getJson', () => marked('GET', () => client.getJson(echo), 'JsonResponse'));
      await check('read, which package:http builds on get', () async {
        final requests = marking.requests;
        final text = await client.read(echo);
        return marking.requests == requests + 1 && jsonDecode(text)['check'] == '1';
      });

      await check('a redirect the platform follows calls the interceptors once', () async {
        final requests = marking.requests;
        final kinds = marking.kinds.length;
        final response = await client.get(server.url('/redirect'));
        return marking.requests == requests + 1 &&
            marking.kinds.length == kinds + 1 &&
            (response as http.BaseResponseWithUrl).url.path == '/echo' &&
            _json(response)['check'] == '1';
      });

      await check('getJson: the JSON, the status, the final URL and the request it answers', () async {
        final response = await client.getJson(server.url('/redirect'), headers: {'x-other': 'kept'});
        final json = response.json as Map<String, dynamic>;
        return response.statusCode == 200 &&
            json['path'] == '/echo' &&
            json['check'] == '1' &&
            response.url.path == '/echo' &&
            response.headers['content-type']!.startsWith('application/json') &&
            response.request!.url.path == '/redirect' &&
            response.request!.headers['x-other'] == 'kept';
      });

      await check('the callbacks of an upload and a download are still called', () async {
        var up = 0;
        var down = 0;
        final response = await client.post(echo,
            body: Uint8List(300 * 1024), onUploadProgress: (s, t) => up++, onDownloadProgress: (r, t) => down++);
        return response.statusCode == 200 && up > 0 && down > 0 && server.at('/echo').last.body.length == 300 * 1024;
      });

      await check('a failure of the network reaches onError, and the caller', () async {
        // A port nobody listens on.
        final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        final nowhere = Uri.parse('http://127.0.0.1:${socket.port}/');
        await socket.close();
        final errors = marking.errors;
        var failed = 0;
        try {
          await client.get(nowhere);
        } on http.ClientException {
          failed++;
        }
        try {
          await client.getJson(nowhere);
        } on http.ClientException {
          failed++;
        }
        try {
          await client.send(http.Request('GET', nowhere));
        } on http.ClientException {
          failed++;
        }
        return failed == 3 && marking.errors == errors + 3;
      });

      await check('an abort reaches onError, and the caller gets RequestAbortedException', () async {
        final errors = marking.errors;
        final abort = Completer<void>();
        final pending = client.send(http.AbortableRequest('GET', server.url('/slow'), abortTrigger: abort.future));
        Timer(const Duration(milliseconds: 150), abort.complete);
        try {
          await pending;
          return false;
        } on http.RequestAbortedException {
          return marking.errors == errors + 1 && server.at('/slow').last.check == '1';
        }
      });

      await check('a closed client fails a request before the interceptors', () async {
        final closed = NativeHttpClient(cache: false);
        final seen = _Marking();
        closed.interceptors.add(seen);
        closed.close();
        try {
          await closed.get(echo);
          return false;
        } on http.ClientException {
          return seen.requests == 0;
        }
      });
      client.close();
    }

    // ── An interceptor answers in the request's place ───────────────────────
    {
      final client = NativeHttpClient(cache: false);
      // The kind of answer each request asks for, in its `x-answer` header.
      client.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) async {
        switch (request.headers['x-answer']) {
          case 'whole':
            handler.resolve(http.Response('{"from":"whole"}', 200, request: request));
          case 'streamed':
            handler.resolve(http.StreamedResponse(
                Stream.value(utf8.encode('{"from":"streamed"}')), 203,
                request: request, headers: {'x-kept': 'yes'}));
          case 'json':
            handler.resolve(JsonResponse({'from': 'json'}, 200, url: request.url, request: request));
          case 'sent':
            // What `send` answers to another request.
            handler.resolve(await client.send(http.Request('GET', server.url('/echo'))));
          case 'reject':
            handler.reject(http.ClientException('Rejected.', request.url));
          case 'post':
            // Another request in its place.
            handler.next(http.Request('POST', request.url)..body = 'posted');
          default:
            handler.next(request);
        }
      }));
      Map<String, String> answer(String kind) => {'x-answer': kind};
      server.requests.clear();

      await check('get: each kind of answer becomes a Response', () async {
        final whole = await client.get(echo, headers: answer('whole'));
        final streamed = await client.get(echo, headers: answer('streamed'));
        final json = await client.get(echo, headers: answer('json'));
        return _json(whole)['from'] == 'whole' &&
            _json(streamed)['from'] == 'streamed' &&
            streamed.statusCode == 203 &&
            streamed.headers['x-kept'] == 'yes' &&
            (streamed as http.BaseResponseWithUrl).url == echo &&
            _json(json)['from'] == 'json' &&
            server.requests.isEmpty;
      });

      await check('send: each kind of answer becomes a StreamedResponse', () async {
        Future<dynamic> body(String kind) async {
          final response = await client.send(http.Request('GET', echo)..headers.addAll(answer(kind)));
          return jsonDecode(await response.stream.bytesToString());
        }

        return (await body('whole'))['from'] == 'whole' &&
            (await body('streamed'))['from'] == 'streamed' &&
            (await body('json'))['from'] == 'json' &&
            server.requests.isEmpty;
      });

      await check('getJson: each kind of answer becomes a JsonResponse', () async {
        final whole = await client.getJson(echo, headers: answer('whole'));
        final streamed = await client.getJson(echo, headers: answer('streamed'));
        final json = await client.getJson(echo, headers: answer('json'));
        return whole.json['from'] == 'whole' &&
            whole.url == echo &&
            streamed.json['from'] == 'streamed' &&
            streamed.statusCode == 203 &&
            json.json['from'] == 'json' &&
            server.requests.isEmpty;
      });

      await check('what send answered to another request ends a get and a getJson', () async {
        final whole = await client.get(server.url('/other'), headers: answer('sent'));
        final json = await client.getJson(server.url('/other'), headers: answer('sent'));
        return _json(whole)['path'] == '/echo' && json.json['path'] == '/echo' && server.at('/other').isEmpty;
      });

      await check('a rejected request fails with the interceptor\'s error and is not sent', () async {
        final before = server.requests.length;
        var failed = 0;
        for (final send in <Future<Object> Function()>[
          () => client.get(echo, headers: answer('reject')),
          () => client.getJson(echo, headers: answer('reject')),
          () => client.send(http.Request('GET', echo)..headers.addAll(answer('reject'))),
        ]) {
          try {
            await send();
          } on http.ClientException catch (e) {
            if (e.message == 'Rejected.' && e.uri == echo) failed++;
          }
        }
        return failed == 3 && server.requests.length == before;
      });

      await check('another request in a getJson\'s place is sent as it is, and its answer decoded', () async {
        final response = await client.getJson(echo, headers: answer('post'));
        final seen = server.at('/echo').last;
        return seen.method == 'POST' && utf8.decode(seen.body) == 'posted' && response.json['body'] == 'posted';
      });

      await check('a getJson answered with text that is not JSON fails with a FormatException', () async {
        final other = NativeHttpClient(cache: false)
          ..interceptors.add(InterceptorsWrapper(
              onRequest: (request, handler) => handler.resolve(http.Response('not json', 200, request: request))));
        try {
          await other.getJson(echo);
          return false;
        } on FormatException {
          return true;
        } finally {
          other.close();
        }
      });
      client.close();
    }

    // ── A response the interceptors turn down ───────────────────────────────
    {
      final client = NativeHttpClient(cache: false)
        ..interceptors.add(InterceptorsWrapper(onResponse: (response, handler) {
          if (handler.request.url.path == '/big') {
            return handler.reject(http.ClientException('Too big.', handler.request.url));
          }
          handler.next(response);
        }));
      server.requests.clear();
      await check('a streamed response an interceptor rejects has its download ended', () async {
        try {
          await client.send(http.Request('GET', server.url('/big')));
          return false;
        } on http.ClientException catch (e) {
          if (e.message != 'Too big.') return false;
        }
        final seen = server.at('/big').single;
        for (var i = 0; i < 40 && !seen.cut; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        lines.add('NOTE the rejected download: the server had written ${seen.written ~/ 1024} KB of '
            '${_Server.bigSize ~/ 1024}, and saw its connection go away: ${seen.cut}');
        return seen.cut && seen.written < _Server.bigSize;
      });
      client.close();
    }

    // ── A token renewed once, and the requests sent again ───────────────────
    {
      final client = NativeHttpClient(cache: false);
      // A client of its own for the renewal: sent through [client], a 401 to
      // the renewal itself would wait for the renewal to end.
      final tokenClient = NativeHttpClient(cache: false);
      String? token;
      Future<String>? renewing;
      String? authorization() => token == null ? null : 'Bearer $token';
      Future<String> renew() async => (await tokenClient.get(server.url('/token'))).body;
      // The README's interceptor.
      client.interceptors.add(InterceptorsWrapper(
        onRequest: (request, handler) {
          if (token != null) request.headers['authorization'] = authorization()!;
          handler.next(request);
        },
        onResponse: (response, handler) async {
          // A 401 for a request that was already sent again is passed on:
          // the new token did not help, and trying once more would never end.
          if (response.statusCode != 401 || handler.timesSentAgain > 0) {
            return handler.next(response);
          }
          // Renew the token, unless another request has renewed it since
          // this one was sent; the ones answered at the same time share one
          // renewal.
          if (renewing != null || handler.request.headers['authorization'] == authorization()) {
            token = await (renewing ??= renew().whenComplete(() => renewing = null));
          }
          handler.resolve(await handler.sendAgain());
        },
      ));
      server
        ..requests.clear()
        ..tokens = 0;
      final auth = server.url('/auth');

      await check('three requests answered with 401 renew the token once and get their answers', () async {
        final whole = client.get(auth);
        final json = client.getJson(auth);
        final streamed = client.send(http.Request('GET', auth));
        final responses = [await whole, await json, await streamed];
        await (responses[2] as http.StreamedResponse).stream.drain<void>();
        return server.tokens == 1 &&
            responses.every((response) => response.statusCode == 200) &&
            (responses[1] as JsonResponse).json['path'] == '/auth' &&
            server.at('/auth').where((seen) => seen.authorization == 'Bearer good').length == 3;
      });

      await check('a request the new token gets a 401 for too is sent twice, not more', () async {
        final tokens = server.tokens;
        final response = await client.get(server.url('/closed')).timeout(const Duration(seconds: 5));
        final json = await client.getJson(server.url('/closed')).timeout(const Duration(seconds: 5));
        return response.statusCode == 401 &&
            json.statusCode == 401 &&
            server.at('/closed').length == 4 &&
            server.tokens == tokens + 2;
      });
      client.close();
      tokenClient.close();
    }

    // ── getJson and an answer that is not JSON ──────────────────────────────
    {
      final seen = <String>[];
      String? token;
      final client = NativeHttpClient(cache: false)
        ..interceptors.add(InterceptorsWrapper(
          onRequest: (request, handler) {
            if (token != null) request.headers['authorization'] = 'Bearer $token';
            handler.next(request);
          },
          onResponse: (response, handler) async {
            final text = response is http.Response ? response.body : '';
            seen.add('${response.runtimeType.toString().replaceFirst('_', '')} ${response.statusCode} '
                '${text.contains('<html>') ? 'html' : text.isEmpty ? 'empty' : 'other'}');
            final again = const {401, 502}.contains(response.statusCode) && handler.timesSentAgain == 0;
            if (!again) return handler.next(response);
            token = 'good';
            handler.resolve(await handler.sendAgain());
          },
        ));
      server.requests.clear();

      await check('getJson: a 502 with a page of HTML reaches onResponse, and the request sent again is decoded',
          () async {
        final response = await client.getJson(server.url('/gateway/json'));
        lines.add('NOTE getJson, what onResponse got for a 502 with HTML, then for the answer: ${seen.join(' | ')}');
        return response.statusCode == 200 &&
            response.json['path'] == '/gateway/json' &&
            server.at('/gateway/json').length == 2 &&
            seen.length == 2 &&
            seen[0].endsWith('Response 502 html') &&
            !seen[0].startsWith('Json') &&
            seen[1].startsWith('JsonResponse 200');
      });

      await check('getJson: a 401 without a body reaches onResponse too', () async {
        seen.clear();
        token = null;
        final response = await client.getJson(server.url('/auth-empty'));
        return response.statusCode == 200 &&
            response.json['path'] == '/auth-empty' &&
            seen.length == 2 &&
            seen[0].endsWith('401 empty') &&
            server.at('/auth-empty').last.authorization == 'Bearer good';
      });

      await check('getJson: an answer that is not JSON still fails with the FormatException it has without interceptors',
          () async {
        seen.clear();
        final plain = NativeHttpClient(cache: false);
        FormatException? without;
        FormatException? with_;
        try {
          await plain.getJson(server.url('/html'));
        } on FormatException catch (e) {
          without = e;
        } finally {
          plain.close();
        }
        try {
          await client.getJson(server.url('/html'));
        } on FormatException catch (e) {
          with_ = e;
        }
        return without != null &&
            with_ != null &&
            with_.message == without.message &&
            with_.offset == without.offset &&
            seen.single.endsWith('Response 404 html');
      });
      client.close();
    }

    // ── A request sent again ────────────────────────────────────────────────
    {
      final attempts = <int>[];
      final client = NativeHttpClient(cache: false)
        ..interceptors.add(InterceptorsWrapper(onResponse: (response, handler) async {
          attempts.add(handler.timesSentAgain);
          if (response.statusCode != 503 || handler.timesSentAgain > 0) return handler.next(response);
          handler.resolve(await handler.sendAgain());
        }));
      server.requests.clear();

      await check('sendAgain: a get, a post with its body, and a getJson', () async {
        final whole = await client.get(server.url('/busy/get'));
        final posted = await client.post(server.url('/busy/post'), body: 'the body');
        final json = await client.getJson(server.url('/busy/json'));
        return whole.statusCode == 200 &&
            posted.statusCode == 200 &&
            _json(posted)['body'] == 'the body' &&
            utf8.decode(server.at('/busy/post').first.body) == 'the body' &&
            json.statusCode == 200 &&
            json.json['path'] == '/busy/json' &&
            server.at('/busy/get').length == 2 &&
            server.at('/busy/post').length == 2 &&
            server.at('/busy/json').length == 2 &&
            attempts.join() == '010101';
      });

      await check('sendAgain: a file is sent again from its path, and its progress is told for both attempts',
          () async {
        final big = File('${folder.path}/big.bin')..writeAsBytesSync(Uint8List(400 * 1024)..fillRange(0, 400 * 1024, 7));
        var whole = 0;
        final response = await client.putFile(server.url('/busy/file'), big.path, onUploadProgress: (sent, total) {
          if (sent == total) whole++;
        });
        final both = server.at('/busy/file').toList();
        return response.statusCode == 200 &&
            both.length == 2 &&
            both.every((seen) => seen.method == 'PUT' && seen.body.length == 400 * 1024 && seen.body.last == 7) &&
            whole == 2;
      });

      await check('sendAgain: a multipart form is sent again with the same body', () async {
        final request = http.MultipartRequest('POST', server.url('/busy/form'))
          ..fields['name'] = 'value'
          ..files.add(http.MultipartFile.fromString('file', 'the text of the file', filename: 'a.txt'));
        final response = await client.send(request);
        final text = await response.stream.bytesToString();
        final both = server.at('/busy/form').toList();
        return response.statusCode == 200 &&
            both.length == 2 &&
            both[0].body.isNotEmpty &&
            utf8.decode(both[0].body) == utf8.decode(both[1].body) &&
            utf8.decode(both[1].body).contains('the text of the file') &&
            (jsonDecode(text)['body'] as String).contains('the text of the file');
      });

      await check('sendAgain: the caller\'s abort ends the request sent again', () async {
        final abort = Completer<void>();
        final started = Stopwatch()..start();
        final response = client.send(http.AbortableRequest('GET', server.url('/busy/slow'), abortTrigger: abort.future));
        Timer(const Duration(milliseconds: 400), abort.complete);
        try {
          await response;
          return false;
        } on http.RequestAbortedException {
          return server.at('/busy/slow').length == 2 && started.elapsedMilliseconds < 1500;
        }
      });
      client.close();
    }

    // ── One request at a time ───────────────────────────────────────────────
    {
      final client = NativeHttpClient(cache: false);
      // A client of its own for the token: sent through [client], it would
      // wait in the queue behind the request that asked for it.
      final tokenClient = NativeHttpClient(cache: false);
      String? token;
      client.interceptors.add(QueuedInterceptorsWrapper(onRequest: (request, handler) async {
        token ??= (await tokenClient.get(server.url('/token'))).body;
        request.headers['authorization'] = 'Bearer $token';
        handler.next(request);
      }));
      server
        ..requests.clear()
        ..tokens = 0;
      final auth = server.url('/auth');

      await check('a QueuedInterceptor holds the requests back while the first one fetches the token', () async {
        final responses = await Future.wait<http.BaseResponse>([client.get(auth), client.getJson(auth), client.get(auth)]);
        return server.tokens == 1 &&
            responses.every((response) => response.statusCode == 200) &&
            server.at('/auth').every((seen) => seen.authorization == 'Bearer good');
      });

      await check('an abort ends a request that waits in a QueuedInterceptor, and frees its queue', () async {
        final stuck = NativeHttpClient(cache: false)
          ..interceptors.add(QueuedInterceptorsWrapper(onRequest: (request, handler) {
            // The first request waits for something that never comes.
            if (request.url.path != '/stuck') handler.next(request);
          }));
        final abort = Completer<void>();
        try {
          final first = stuck.putFile(server.url('/stuck'), file.path, abortTrigger: abort.future);
          final behind = stuck.get(echo);
          Timer(const Duration(milliseconds: 100), abort.complete);
          var aborted = false;
          try {
            await first;
          } on http.RequestAbortedException {
            aborted = true;
          }
          final response = await behind.timeout(const Duration(seconds: 5));
          return aborted && response.statusCode == 200 && server.at('/stuck').isEmpty;
        } finally {
          stuck.close();
        }
      });
      client.close();
      tokenClient.close();
    }

    // ── The log, and an isolate of its own ─────────────────────────────────
    {
      final log = <String>[];
      final client = NativeHttpClient(cache: false)
        ..interceptors.add(LogInterceptor(requestBody: true, responseBody: true, logPrint: (line) => log.add('$line')));
      await check('LogInterceptor prints a post and its answer', () async {
        await client.post(echo, body: 'logged');
        return log.contains('*** Request ***') &&
            log.contains('uri: $echo') &&
            log.contains('method: POST') &&
            log.contains('logged') &&
            log.contains('*** Response ***') &&
            log.contains('statusCode: 200') &&
            log.any((line) => line.contains('"body":"logged"'));
      });
      await check('LogInterceptor prints the JSON of a getJson', () async {
        log.clear();
        await client.getJson(echo);
        return log.contains('*** Response ***') && log.any((line) => line.contains('"path":"/echo"'));
      });
      client.close();

      await check('a client on an isolate of its own runs its interceptors there', () async {
        final checks = await _inIsolate('$echo');
        return checks.length == 2 && checks.every((check) => check == 'isolate');
      });
    }
  } finally {
    await server.stop();
    folder.deleteSync(recursive: true);
  }

  final passed = lines.where((line) => line.startsWith('PASS')).length;
  final failed = lines.where((line) => line.startsWith('FAIL')).length;
  lines.add('DONE $passed passed, $failed failed');
  return lines;
}

/// The time of a small request without interceptors and with them. Notes
/// only: the numbers are for a reader to compare.
///
/// The same client sends every request, so they share its connection, and
/// the kinds take turns, so that none has the better moment.
Future<void> _cost(List<String> lines, _Server server) async {
  final url = server.url('/echo');
  final client = NativeHttpClient(cache: false);
  final none = <Interceptor>[];
  final one = <Interceptor>[InterceptorsWrapper()];
  final three = <Interceptor>[InterceptorsWrapper(), const Interceptor(), QueuedInterceptorsWrapper()];
  final kinds = [none, one, three];
  const count = 100;
  const rounds = 5;

  Future<List<int>> best(Future<void> Function() send) async {
    final best = List.filled(kinds.length, 1 << 62);
    for (var round = 0; round < rounds; round++) {
      for (var kind = 0; kind < kinds.length; kind++) {
        client.interceptors
          ..clear()
          ..addAll(kinds[kind]);
        final watch = Stopwatch()..start();
        for (var i = 0; i < count; i++) {
          await send();
        }
        watch.stop();
        final each = watch.elapsedMicroseconds ~/ count;
        if (each < best[kind]) best[kind] = each;
      }
    }
    return best;
  }

  try {
    for (var i = 0; i < 30; i++) {
      await client.get(url);
      await client.getJson(url);
    }
    final whole = await best(() => client.get(url));
    final json = await best(() => client.getJson(url));
    lines.add('NOTE get, microseconds a request ($count in a row, best of $rounds rounds): '
        'no interceptor ${whole[0]}, one ${whole[1]}, three ${whole[2]}');
    lines.add('NOTE getJson, microseconds a request ($count in a row, best of $rounds rounds): '
        'no interceptor ${json[0]}, one ${json[1]}, three ${json[2]}');

    // The interceptors alone: a request that one of three answers itself
    // never reaches the platform.
    final answer = http.Response('{}', 200);
    client.interceptors
      ..clear()
      ..addAll([
        InterceptorsWrapper(),
        const Interceptor(),
        InterceptorsWrapper(onRequest: (request, handler) => handler.resolve(answer, true)),
      ]);
    const alone = 2000;
    var least = 1 << 62;
    for (var round = 0; round < rounds; round++) {
      final watch = Stopwatch()..start();
      for (var i = 0; i < alone; i++) {
        await client.get(url);
      }
      watch.stop();
      if (watch.elapsedMicroseconds < least) least = watch.elapsedMicroseconds;
    }
    lines.add('NOTE three interceptors alone, a get one of them answers: '
        '${(least / alone).toStringAsFixed(1)} microseconds a request');
  } finally {
    client.close();
    server.requests.clear();
  }
}
