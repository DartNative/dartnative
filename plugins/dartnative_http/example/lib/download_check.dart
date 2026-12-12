// A check of download progress, run on the device.
//
//   dn run --dart-define=HTTP_DOWNLOAD_CHECK=true
//
// prints one line per check, each starting with [HttpDownloadCheck].
//
// The requests go to a small server this file starts inside the app, on the
// device's own address, so nothing leaves the device. It answers with a
// body of the size the request asks for, written at the pace it asks for:
// with its size announced, without it, compressed, behind a redirect, with
// an error status, or cut off half way.
//
// On Android a debug build may talk plain HTTP to that address:
// android/app/src/debug/res/xml/network_security_config.xml.

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dartnative_http/http.dart';
import 'package:http/http.dart' as http;

/// Whether this run was asked for the check.
const bool downloadCheckRequested = bool.fromEnvironment('HTTP_DOWNLOAD_CHECK');

const _kb = 1024;
const _mb = 1024 * 1024;

/// The calls a callback got: bytes received, and the size (null: unknown).
typedef _Calls = List<(int, int?)>;

final _made = <int, Uint8List>{};

/// A body of [length] bytes that is the same every time it is asked for.
Uint8List _bytes(int length) => _made[length] ??= () {
      final bytes = Uint8List(length);
      for (var i = 0; i < length; i++) {
        bytes[i] = (i * 31 + 7) % 251;
      }
      return bytes;
    }();

/// A body that compresses well: [length] bytes of a repeated line.
Uint8List _text(int length) {
  const line = 'A line of text that repeats, so that it compresses well.\n';
  final bytes = Uint8List(length);
  for (var i = 0; i < length; i++) {
    bytes[i] = line.codeUnitAt(i % line.length);
  }
  return bytes;
}

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Whether "received" grows from call to call.
bool _grows(_Calls calls) {
  for (var i = 1; i < calls.length; i++) {
    if (calls[i].$1 <= calls[i - 1].$1) return false;
  }
  return true;
}

/// A request the server received.
class _Seen {
  _Seen(this.method, this.path);
  final String method;
  final String path;

  /// The bytes of the request's body, and of the answer's written so far.
  int read = 0;
  int written = 0;

  /// The answer went out whole, or the connection went away before that.
  bool whole = false;
  bool cut = false;
}

/// The server inside the app. A request names its answer in its address:
/// `size`, the body's bytes, and `rate`, how many of them a second (0 for
/// no limit). The path chooses the kind:
///
/// - `/file`: the body, its size announced; with `watch=1`, written on the
///   connection's bare socket, which tells when the client drops it
/// - `/chunked`: the body, its size not announced
/// - `/gzip`: a text of that size, compressed, the compressed size announced
/// - `/redirect`: 302 to `/file`
/// - `/missing`: 404 with the body
/// - `/empty`: 204, no body
/// - `/broken`: the size announced, half of the body, then the connection
///   is dropped
class _Server {
  late final HttpServer _server;
  final requests = <_Seen>[];

  Uri url(String path) => Uri.parse('http://127.0.0.1:${_server.port}$path');

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) => unawaited(_answer(request)));
  }

  Future<void> stop() => _server.close(force: true);

  static const _piece = 32 * _kb;

  Future<void> _write(HttpResponse response, Uint8List body, int rate, _Seen seen) async {
    for (var at = 0; at < body.length; at += _piece) {
      final end = at + _piece < body.length ? at + _piece : body.length;
      response.add(Uint8List.sublistView(body, at, end));
      await response.flush();
      seen.written = end;
      if (rate > 0) {
        await Future<void>.delayed(Duration(microseconds: (end - at) * 1000000 ~/ rate));
      }
    }
  }

  /// As [_write], on the connection's bare socket, whose end tells that the
  /// client dropped the connection. The server's own response does not
  /// tell: after the client went away its `flush` neither completed nor
  /// failed (seen on the iOS simulator).
  Future<void> _writeWatched(HttpResponse response, Uint8List body, int rate, _Seen seen) async {
    final socket = await response.detachSocket();
    void gone([Object? _]) {
      if (!seen.whole) seen.cut = true;
    }

    socket.listen((_) {}, onDone: gone, onError: gone);
    for (var at = 0; at < body.length && !seen.cut; at += _piece) {
      final end = at + _piece < body.length ? at + _piece : body.length;
      socket.add(Uint8List.sublistView(body, at, end));
      await socket.flush();
      seen.written = end;
      if (rate > 0) {
        await Future<void>.delayed(Duration(microseconds: (end - at) * 1000000 ~/ rate));
      }
    }
    if (!seen.cut) seen.whole = true;
    await socket.close();
  }

  Future<void> _answer(HttpRequest request) async {
    final seen = _Seen(request.method, request.uri.path);
    requests.add(seen);
    try {
      await for (final piece in request) {
        seen.read += piece.length;
      }
      final size = int.parse(request.uri.queryParameters['size'] ?? '0');
      final rate = int.parse(request.uri.queryParameters['rate'] ?? '0');
      final response = request.response;
      switch (request.uri.path) {
        case '/redirect':
          response.statusCode = HttpStatus.found;
          response.headers.set(HttpHeaders.locationHeader, '/file?size=$size&rate=$rate');
        case '/empty':
          response.statusCode = HttpStatus.noContent;
        case '/gzip':
          final packed = Uint8List.fromList(gzip.encode(_text(size)));
          response.headers.contentType = ContentType.text;
          response.headers.set(HttpHeaders.contentEncodingHeader, 'gzip');
          response.contentLength = packed.length;
          await _write(response, packed, rate, seen);
        case '/chunked':
          response.headers.contentType = ContentType.binary;
          await _write(response, _bytes(size), rate, seen);
        case '/missing':
          response.statusCode = HttpStatus.notFound;
          response.headers.contentType = ContentType.binary;
          response.contentLength = size;
          await _write(response, _bytes(size), rate, seen);
        case '/broken':
          response.headers.contentType = ContentType.binary;
          response.contentLength = size;
          final socket = await response.detachSocket();
          socket.add(Uint8List.sublistView(_bytes(size), 0, size ~/ 2));
          await socket.flush();
          seen.written = size ~/ 2;
          await Future<void>.delayed(const Duration(milliseconds: 200));
          socket.destroy();
          seen.cut = true;
          return;
        default:
          response.headers.contentType = ContentType.binary;
          response.contentLength = size;
          if (request.uri.queryParameters['watch'] == '1') {
            await _writeWatched(response, _bytes(size), rate, seen);
            return;
          }
          await _write(response, _bytes(size), rate, seen);
      }
      await response.close();
      seen.whole = true;
    } catch (_) {
      // The app stopped the request, and the connection went away with it.
      seen.cut = true;
    }
  }
}

/// One download from an isolate of its own: the status, how often the
/// callback was called, what its last call said, and the body's length.
Future<List<int>> _downloadInIsolate(String url) async {
  final client = NativeHttpClient();
  var calls = 0;
  var last = (0, -1);
  final response = await client.get(Uri.parse(url), onDownloadProgress: (received, total) {
    calls++;
    last = (received, total ?? -1);
  });
  client.close();
  return [response.statusCode, calls, last.$1, last.$2, response.bodyBytes.length];
}

/// [_downloadInIsolate] on an isolate of its own. A function of its own
/// too, so that what is sent to the isolate holds this one value and
/// nothing of the check's.
Future<List<int>> _inIsolate(String url) => Isolate.run(() => _downloadInIsolate(url));

/// Runs every check and returns its lines: `PASS …`, `FAIL …`, `NOTE …`,
/// and a last line with the counts.
Future<List<String>> runDownloadCheck() async {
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
  final client = NativeHttpClient(cache: false);

  try {
    // ── What it costs ──────────────────────────────────────────────────────
    // First, while the app starts: later in the app's life the same
    // requests take several times as long on the simulator, so only timings
    // from the same moment compare.
    await _cost(lines, server, client);

    // ── The callback, on a whole-body call ─────────────────────────────────
    {
      const size = 2 * _mb;
      final _Calls calls = [];
      final marks = <(int ms, int received, int written)>[];
      final watch = Stopwatch();
      http.Response? response;
      await check('get: the callback is called, and the body arrives whole', () async {
        final at = server.requests.length;
        watch.start();
        response = await client.get(server.url('/file?size=$size&rate=${2 * _mb}'),
            onDownloadProgress: (received, total) {
          calls.add((received, total));
          marks.add((watch.elapsedMilliseconds, received, server.requests[at].written));
        });
        watch.stop();
        return calls.isNotEmpty && response!.statusCode == 200 && _same(response!.bodyBytes, _bytes(size));
      });
      await check('its last call says the whole body has arrived',
          () async => calls.isNotEmpty && calls.last == (size, size));
      await check('every call gives the body\'s size, and "received" grows and never passes it',
          () async => calls.every((c) => c.$2 == size && c.$1 > 0 && c.$1 <= size) && _grows(calls));
      await check('the calls are paced: no more than one for each half per cent',
          () async => calls.length >= 2 && calls.length <= 201);
      await check('the progress follows the download', () async {
        // Half of the body is reported near the middle of the time, and
        // never more than the server has written.
        final half = marks.firstWhere((m) => m.$2 >= size ~/ 2);
        final whole = watch.elapsedMilliseconds;
        return marks.every((m) => m.$2 <= m.$3) && half.$1 * 5 >= whole && half.$1 * 5 <= whole * 4;
      });
      final half = marks.isEmpty ? null : marks.firstWhere((m) => m.$2 >= size ~/ 2, orElse: () => marks.last);
      lines.add('NOTE 2 MB at 2 MB a second: ${calls.length} calls, half reported after '
          '${half?.$1} of ${watch.elapsedMilliseconds} ms');
    }

    await check('post with both callbacks: the upload is told first, then the download', () async {
      final order = StringBuffer();
      (int, int)? up;
      (int, int?)? down;
      final body = _bytes(600 * _kb);
      final at = server.requests.length;
      final response = await client.post(server.url('/file?size=${500 * _kb}&rate=${2 * _mb}'),
          body: body, onUploadProgress: (sent, total) {
        order.write('u');
        up = (sent, total);
      }, onDownloadProgress: (received, total) {
        order.write('d');
        down = (received, total);
      });
      final text = order.toString();
      return server.requests[at].read == body.length &&
          _same(response.bodyBytes, _bytes(500 * _kb)) &&
          up == (body.length, body.length) &&
          down == (500 * _kb, 500 * _kb) &&
          text.contains('u') &&
          text.contains('d') &&
          !text.substring(text.indexOf('d')).contains('u');
    });

    await check('put, patch and delete: each is told about its answer', () async {
      const size = 200 * _kb;
      final url = server.url('/file?size=$size');
      (int, int?)? put, patch, delete;
      final a = await client.put(url, body: 'x', onDownloadProgress: (r, t) => put = (r, t));
      final b = await client.patch(url, body: 'x', onDownloadProgress: (r, t) => patch = (r, t));
      final c = await client.delete(url, onDownloadProgress: (r, t) => delete = (r, t));
      return put == (size, size) &&
          patch == (size, size) &&
          delete == (size, size) &&
          _same(a.bodyBytes, _bytes(size)) &&
          _same(b.bodyBytes, _bytes(size)) &&
          _same(c.bodyBytes, _bytes(size));
    });

    await check('the response is the same with the callback as without it', () async {
      final url = server.url('/redirect?size=${100 * _kb}');
      final plain = await client.get(url);
      final told = await client.get(url, onDownloadProgress: (r, t) {});
      final plainUrl = (plain as http.BaseResponseWithUrl).url;
      final toldUrl = (told as http.BaseResponseWithUrl).url;
      return told.statusCode == plain.statusCode &&
          told.reasonPhrase == plain.reasonPhrase &&
          told.isRedirect == plain.isRedirect &&
          told.contentLength == plain.contentLength &&
          told.headers['content-type'] == plain.headers['content-type'] &&
          told.headers['content-length'] == plain.headers['content-length'] &&
          toldUrl == plainUrl &&
          toldUrl.path == '/file' &&
          _same(told.bodyBytes, plain.bodyBytes) &&
          _same(told.bodyBytes, _bytes(100 * _kb));
    });

    await check('an error status: the response comes back, and its body is counted', () async {
      const size = 150 * _kb;
      (int, int?)? last;
      final response =
          await client.get(server.url('/missing?size=$size'), onDownloadProgress: (r, t) => last = (r, t));
      return response.statusCode == 404 && last == (size, size) && _same(response.bodyBytes, _bytes(size));
    });

    await check('a response without a body does not call it', () async {
      var calls = 0;
      final response = await client.get(server.url('/empty'), onDownloadProgress: (r, t) => calls++);
      final streamed = await client.send(http.Request('GET', server.url('/empty')),
          onDownloadProgress: (r, t) => calls++);
      await streamed.stream.drain<void>();
      return response.statusCode == 204 && response.bodyBytes.isEmpty && calls == 0;
    });

    // ── When the size is not known ─────────────────────────────────────────
    await check('a size that is not announced: the total is null, the count is right', () async {
      const size = 700 * _kb;
      final _Calls calls = [];
      final response = await client.get(server.url('/chunked?size=$size&rate=${2 * _mb}'),
          onDownloadProgress: (r, t) => calls.add((r, t)));
      return calls.isNotEmpty &&
          calls.every((c) => c.$2 == null) &&
          _grows(calls) &&
          calls.last.$1 == size &&
          _same(response.bodyBytes, _bytes(size));
    });

    {
      const size = 900 * _kb;
      final _Calls calls = [];
      http.Response? response;
      await check('a compressed body: the total is null, and the count is of the bytes as decompressed',
          () async {
        response = await client.get(server.url('/gzip?size=$size'), onDownloadProgress: (r, t) => calls.add((r, t)));
        return calls.isNotEmpty &&
            calls.every((c) => c.$2 == null) &&
            calls.last.$1 == size &&
            _same(response!.bodyBytes, _text(size));
      });
      lines.add('NOTE compressed: the server announced ${gzip.encode(_text(size)).length} bytes; '
          'the platform says content-length ${response?.headers['content-length']}, '
          'content-encoding ${response?.headers['content-encoding']}; '
          '${response?.bodyBytes.length} bytes arrived, in ${calls.length} calls');
    }

    // ── A large body ───────────────────────────────────────────────────────
    await check('20 MB with the callback arrives whole', () async {
      const size = 20 * _mb;
      final _Calls calls = [];
      final response =
          await client.get(server.url('/file?size=$size'), onDownloadProgress: (r, t) => calls.add((r, t)));
      lines.add('NOTE 20 MB: ${calls.length} calls');
      return calls.last == (size, size) && calls.length <= 201 && _same(response.bodyBytes, _bytes(size));
    });

    // ── The streamed call ──────────────────────────────────────────────────
    await check('send: told as the chunks arrive, and the stream gives the body', () async {
      const size = 3 * _mb;
      final _Calls calls = [];
      final response = await client.send(http.Request('GET', server.url('/file?size=$size&rate=${4 * _mb}')),
          onDownloadProgress: (r, t) => calls.add((r, t)));
      final body = await response.stream.toBytes();
      return response.contentLength == size &&
          calls.every((c) => c.$2 == size) &&
          _grows(calls) &&
          calls.last == (size, size) &&
          _same(body, _bytes(size));
    });

    // At a set pace: a body that comes at once, as on the device's own
    // address, has all arrived before a pause can hold anything back.
    await check('send, with the stream paused: the count stops a little ahead of the reader', () async {
      const size = 8 * _mb;
      var received = 0;
      var read = 0;
      final response = await client.send(http.Request('GET', server.url('/file?size=$size&rate=${4 * _mb}')),
          onDownloadProgress: (r, t) => received = r);
      final done = Completer<void>();
      late final StreamSubscription<List<int>> reading;
      var paused = false;
      reading = response.stream.listen((chunk) {
        read += chunk.length;
        if (!paused) {
          paused = true;
          reading.pause();
        }
      }, onDone: done.complete);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final readThen = read;
      final stopped = received;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final still = received == stopped;
      reading.resume();
      await done.future;
      lines.add('NOTE paused with ${readThen ~/ _kb} KB read: the count stopped at ${stopped ~/ _kb} KB, '
          '${(stopped - readThen) ~/ _kb} KB ahead of the reader, and stayed there: $still');
      return still && stopped < size && stopped - readThen <= 3 * _mb && read == size && received == size;
    });

    // ── Stopping ───────────────────────────────────────────────────────────
    await check('an abort during the download: no call after it, and the request is stopped on the platform',
        () async {
      const size = 8 * _mb;
      final abort = Completer<void>();
      final _Calls calls = [];
      final at = server.requests.length;
      final response = await client.send(
          http.AbortableRequest('GET', server.url('/file?size=$size&rate=$_mb&watch=1'),
              abortTrigger: abort.future),
          onDownloadProgress: (r, t) => calls.add((r, t)));
      Object? error;
      final done = Completer<void>();
      response.stream.listen((_) {}, onError: (Object e) => error = e, onDone: done.complete);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      abort.complete();
      final atAbort = calls.length;
      await done.future.timeout(const Duration(seconds: 2), onTimeout: () {});
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final seen = server.requests[at];
      lines.add('NOTE aborted after ${calls.isEmpty ? 0 : calls.last.$1 ~/ _kb} KB reported, in $atAbort calls, '
          '${calls.length - atAbort} calls after it; the stream ended with ${error.runtimeType}; the server had '
          'written ${seen.written ~/ _kb} KB of ${size ~/ _kb}, and saw its connection go away: ${seen.cut}');
      return atAbort > 0 &&
          calls.length == atAbort &&
          error is http.RequestAbortedException &&
          seen.cut &&
          !seen.whole &&
          seen.written < size;
    });

    await check('a cancelled subscription: no call after it, and the request is stopped on the platform',
        () async {
      const size = 8 * _mb;
      final _Calls calls = [];
      final at = server.requests.length;
      final response = await client.send(http.Request('GET', server.url('/file?size=$size&rate=$_mb&watch=1')),
          onDownloadProgress: (r, t) => calls.add((r, t)));
      final reading = response.stream.listen((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await reading.cancel();
      final atCancel = calls.length;
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final seen = server.requests[at];
      lines.add('NOTE cancelled after $atCancel calls, ${calls.length - atCancel} calls after it; the server had '
          'written ${seen.written ~/ _kb} KB of ${size ~/ _kb}, and saw its connection go away: ${seen.cut}');
      return atCancel > 0 && calls.length == atCancel && seen.cut && !seen.whole && seen.written < size;
    });

    await check('a connection lost half way: the call fails, and nothing is told after it', () async {
      const size = 4 * _mb;
      final _Calls calls = [];
      Object? error;
      try {
        await client.get(server.url('/broken?size=$size'), onDownloadProgress: (r, t) => calls.add((r, t)));
      } on Object catch (e) {
        error = e;
      }
      final atFailure = calls.length;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      lines.add('NOTE lost half way: ${calls.length} calls, the last at '
          '${calls.isEmpty ? 0 : calls.last.$1 ~/ _kb} KB of ${size ~/ _kb}; the error: $error');
      return error is http.ClientException &&
          calls.length == atFailure &&
          calls.every((c) => c.$1 <= size ~/ 2 && c.$2 == size);
    });

    // ── Where the callback runs ────────────────────────────────────────────
    await check('the callback runs in the caller\'s zone, and what it throws goes there', () async {
      const size = 300 * _kb;
      final errors = <Object>[];
      var calls = 0;
      var inZone = true;
      http.Response? response;
      await runZonedGuarded(() async {
        response = await client.get(server.url('/file?size=$size&rate=${600 * _kb}'),
            onDownloadProgress: (received, total) {
          calls++;
          if (Zone.current[#check] != 'download') inZone = false;
          if (calls == 1) throw StateError('thrown by the callback');
        });
      }, (error, stack) => errors.add(error), zoneValues: {#check: 'download'});
      return inZone &&
          calls >= 2 &&
          errors.length == 1 &&
          errors.single is StateError &&
          response != null &&
          _same(response!.bodyBytes, _bytes(size));
    });

    await check('on an isolate of its own, the callback is called there', () async {
      const size = 400 * _kb;
      final result = await _inIsolate(server.url('/file?size=$size').toString());
      return result[0] == 200 && result[1] > 0 && result[2] == size && result[3] == size && result[4] == size;
    });
  } finally {
    client.close();
    await server.stop();
  }

  final passed = lines.where((l) => l.startsWith('PASS')).length;
  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  lines.add('DONE $passed passed, $failed failed');
  return lines;
}

/// What following a download costs: the time of a whole-body `get`, and the
/// most memory the app held while it ran, without the callback and with it.
/// The body stays in native memory either way; with the callback the native
/// side also says how much has arrived, at most 200 times. Notes only: the
/// numbers are for a reader to compare.
Future<void> _cost(List<String> lines, _Server server, NativeHttpClient client) async {
  for (final size in const [8 * _mb, 32 * _mb]) {
    final url = server.url('/file?size=$size');
    _bytes(size); // Made before anything is timed.
    await client.get(url);

    Future<int> time(bool told) async {
      final watch = Stopwatch()..start();
      final response = await client.get(url, onDownloadProgress: told ? (r, t) {} : null);
      watch.stop();
      if (response.bodyBytes.length != size) throw StateError('a body of ${response.bodyBytes.length} bytes');
      return watch.elapsedMicroseconds;
    }

    // One of each in turn, so that neither has the better moment.
    var plain = 1 << 62;
    var told = 1 << 62;
    for (var i = 0; i < 5; i++) {
      final a = await time(false);
      final b = await time(true);
      if (a < plain) plain = a;
      if (b < told) told = b;
    }

    // The memory the app held before one request and the most it held
    // while the request ran, looked at every 2 ms. Memory a request leaves
    // behind is given back late or kept for the next one, so the level
    // before differs from run to run: read the pairs, not one number.
    Future<String> memory(bool told) async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final before = ProcessInfo.currentRss;
      var most = before;
      final looking = Timer.periodic(const Duration(milliseconds: 2), (_) {
        final now = ProcessInfo.currentRss;
        if (now > most) most = now;
      });
      final response = await client.get(url, onDownloadProgress: told ? (r, t) {} : null);
      final now = ProcessInfo.currentRss;
      if (now > most) most = now;
      looking.cancel();
      if (response.bodyBytes.length != size) throw StateError('a body of ${response.bodyBytes.length} bytes');
      return '${before ~/ _mb} to ${most ~/ _mb} (+${(most - before) ~/ _mb})';
    }

    final plainMemory = <String>[];
    final toldMemory = <String>[];
    for (var i = 0; i < 3; i++) {
      toldMemory.add(await memory(true));
      plainMemory.add(await memory(false));
    }

    String ms(int micros) => (micros / 1000).toStringAsFixed(1);
    lines.add('NOTE ${size ~/ _mb} MB without the callback: best of five ${ms(plain)} ms; '
        'memory in MB, before to most, three times: ${plainMemory.join(', ')}');
    lines.add('NOTE ${size ~/ _mb} MB with the callback: best of five ${ms(told)} ms; '
        'memory in MB, before to most, three times: ${toldMemory.join(', ')}');
  }
  server.requests.clear();
}
