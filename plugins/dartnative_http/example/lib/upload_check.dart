// A check of upload progress, run on the device.
//
//   dn run --dart-define=HTTP_UPLOAD_CHECK=true
//
// prints one line per check, each starting with [HttpUploadCheck].
//
// The requests go to two small servers this file starts inside the app, on
// the device's own address, so nothing leaves the device. One answers as a
// server does, and one path with a 307 redirect, after which the platform
// sends the body again. The other reads a body at a set pace and keeps
// almost nothing unread, to show that the progress follows what goes out.
// The files the last part sends (upload_file_check.dart) are written to the
// app's temporary folder and deleted at the end.
//
// On Android a debug build may talk plain HTTP to that address:
// android/app/src/debug/res/xml/network_security_config.xml.

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dartnative_http/http.dart';
import 'package:http/http.dart' as http;

part 'upload_file_check.dart';

/// Whether this run was asked for the check.
const bool uploadCheckRequested = bool.fromEnvironment('HTTP_UPLOAD_CHECK');

/// A request the server received.
class _Seen {
  _Seen(this.method, this.path);
  final String method;
  final String path;
  int length = 0;

  /// The length its head announced (-1: none), whether the body came in
  /// chunks instead, and its type.
  int announced = -1;
  bool chunked = false;
  String? type;

  /// A number that another order of the bytes, or another byte, changes.
  int sum = 0;

  _Seen _add(List<int> piece) {
    for (var i = 0; i < piece.length; i++) {
      sum = (sum * 31 + piece[i]) & 0xFFFFFFFFFFFF;
    }
    return this;
  }
}

/// The server inside the app. It answers every request with 200 and the
/// number of bytes it read, except a path that starts with `/redirect`,
/// which it answers with 307 to `/final`.
class _Server {
  late final HttpServer _server;
  final requests = <_Seen>[];

  /// How fast a request's body is read, in bytes a second; 0 for no limit.
  int readRate = 0;

  /// Whether each body is summed ([_Seen.sum]): not while requests are timed.
  bool sums = false;

  Uri url(String path) => Uri.parse('http://127.0.0.1:${_server.port}$path');

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) => unawaited(_answer(request)));
  }

  Future<void> stop() => _server.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    try {
      final seen = _Seen(request.method, request.uri.path);
      requests.add(seen);
      seen
        ..announced = request.headers.contentLength
        ..chunked = request.headers.chunkedTransferEncoding
        ..type = request.headers.value(HttpHeaders.contentTypeHeader);
      await for (final piece in request) {
        seen.length += piece.length;
        if (sums) seen._add(piece);
        if (readRate > 0) {
          await Future<void>.delayed(
              Duration(microseconds: piece.length * 1000000 ~/ readRate));
        }
      }
      final response = request.response;
      if (request.uri.path.startsWith('/redirect')) {
        response.statusCode = HttpStatus.temporaryRedirect;
        response.headers.set(HttpHeaders.locationHeader, '/final');
      } else {
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode({'read': seen.length}));
      }
      await response.close();
    } catch (_) {
      // The app cancelled, and the connection went away with it.
    }
  }
}

/// A server on a bare socket that reads a request's body at a set pace, for
/// the checks that watch an upload while it runs.
///
/// [_Server] cannot show that. A connection inside the device holds
/// megabytes its reader has not taken yet (16 MB went into one at once on
/// the Android emulator), so a client has "sent" a large body long before a
/// slow reader has it. This server gives its socket a small receive buffer
/// and takes bytes from it only at its pace, so the client can hand over
/// little more than has been read, as on a real network.
class _SlowServer {
  _SlowServer(this.bytesPerSecond);

  final int bytesPerSecond;
  late final RawServerSocket _server;

  Uri url(String path) => Uri.parse('http://127.0.0.1:${_server.port}$path');

  Future<void> start() async {
    _server = await RawServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_serve);
  }

  Future<void> stop() => _server.close();

  static const _piece = 32 * 1024;

  void _serve(RawSocket socket) {
    try {
      // SO_RCVBUF, whose number is 8 on Android and 0x1002 on iOS.
      socket.setRawOption(RawSocketOption.fromInt(
          RawSocketOption.levelSocket, Platform.isAndroid ? 8 : 0x1002, 64 * 1024));
    } catch (_) {
      // Left as it is: the check's own numbers will show it.
    }
    final head = BytesBuilder();
    int? length; // The body's length, once the request's head is read.
    var body = 0;
    var answered = false;
    Timer? pause;

    void take(Uint8List data) {
      if (length == null) {
        head.add(data);
        final bytes = head.toBytes();
        var end = -1;
        for (var i = 3; i < bytes.length; i++) {
          if (bytes[i] == 10 && bytes[i - 1] == 13 && bytes[i - 2] == 10 && bytes[i - 3] == 13) {
            end = i + 1;
            break;
          }
        }
        if (end < 0) return;
        final text = latin1.decode(bytes.sublist(0, end)).toLowerCase();
        final found = RegExp(r'content-length:\s*(\d+)').firstMatch(text);
        length = found == null ? 0 : int.parse(found.group(1)!);
        body = bytes.length - end;
      } else {
        body += data.length;
      }
      if (body >= length!) {
        answered = true;
        final answer = '{"read":$body}';
        socket.write(ascii.encode('HTTP/1.1 200 OK\r\n'
            'content-type: application/json\r\n'
            'content-length: ${answer.length}\r\n'
            'connection: close\r\n\r\n$answer'));
        socket.shutdown(SocketDirection.send);
      }
    }

    socket.listen((event) {
      switch (event) {
        case RawSocketEvent.read:
          final data = socket.read(_piece);
          if (data == null || answered) return;
          take(data);
          if (!answered) {
            // No more reading until this piece's share of a second is over.
            socket.readEventsEnabled = false;
            pause = Timer(
                Duration(microseconds: data.length * 1000000 ~/ bytesPerSecond),
                () => socket.readEventsEnabled = true);
          }
        case RawSocketEvent.readClosed || RawSocketEvent.closed:
          // The client has the answer, or it went away (an abort).
          pause?.cancel();
          socket.close();
        default:
      }
    }, onError: (Object _) {
      pause?.cancel();
      socket.close();
    });
  }
}

Uint8List _bytes(int length) {
  final bytes = Uint8List(length);
  for (var i = 0; i < length; i++) {
    bytes[i] = (i * 31 + length) % 251;
  }
  return bytes;
}

/// What `onUploadProgress` was called with, in order.
typedef _Calls = List<(int sent, int total)>;

bool _neverBack(_Calls calls) {
  for (var i = 1; i < calls.length; i++) {
    if (calls[i].$1 < calls[i - 1].$1) return false;
  }
  return true;
}

/// One upload from an isolate of its own: how often the callback was
/// called, and what its last call said.
Future<List<int>> _uploadInIsolate(String url, int length) async {
  final client = NativeHttpClient();
  var calls = 0;
  var last = (0, 0);
  final response = await client.put(Uri.parse(url), body: _bytes(length),
      onUploadProgress: (sent, total) {
    calls++;
    last = (sent, total);
  });
  client.close();
  return [response.statusCode, calls, last.$1, last.$2];
}

/// [_uploadInIsolate] on an isolate of its own. A function of its own too,
/// so that what is sent to the isolate holds these two values and nothing
/// of the check's.
Future<List<int>> _inIsolate(String url, int length) =>
    Isolate.run(() => _uploadInIsolate(url, length));

/// Runs every check and returns its lines: `PASS …`, `FAIL …`, `NOTE …`,
/// and a last line with the counts.
Future<List<String>> runUploadCheck() async {
  final lines = <String>[];
  Future<void> check(String what, Future<bool> Function() holds) async {
    try {
      lines.add('${await holds() ? 'PASS' : 'FAIL'} $what');
    } on Object catch (e) {
      lines.add('FAIL $what (threw $e)');
    }
  }

  const kb = 1024;
  const mb = 1024 * 1024;
  final server = _Server();
  await server.start();
  final slow = _SlowServer(4 * mb);
  await slow.start();
  final client = NativeHttpClient();

  try {
    // ── What it costs ──────────────────────────────────────────────────────
    // First, while the app starts, which is where the run that timed
    // version 1.1.2 had it: later in the app's life the same requests take
    // several times as long on the simulator, with or without this plugin's
    // changes, so only timings from the same moment compare.
    await _time(lines, server, client);

    // ── The callback, on each method ───────────────────────────────────────
    {
      final body = _bytes(300 * kb);
      final _Calls calls = [];
      http.Response? response;
      await check('put: the callback is called, and the server gets the body',
          () async {
        response = await client.put(server.url('/put'),
            body: body, onUploadProgress: (s, t) => calls.add((s, t)));
        return calls.isNotEmpty &&
            response!.statusCode == 200 &&
            jsonDecode(response!.body)['read'] == body.length;
      });
      await check('its last call says the whole body has gone out',
          () async => calls.isNotEmpty && calls.last == (body.length, body.length));
      await check('every call gives the body\'s size, and "sent" never passes it',
          () async => calls.every((c) => c.$2 == body.length && c.$1 > 0 && c.$1 <= c.$2));
      await check('"sent" never goes back while the body goes out once',
          () async => _neverBack(calls));
      lines.add('NOTE 300 KB: ${calls.length} calls');
    }

    await check('post with a text, patch and delete with bytes: each is told',
        () async {
      const text = 'A text with an accent: perché. ';
      final long = text * 2000;
      final _Calls post = [];
      final _Calls patch = [];
      final _Calls delete = [];
      await client.post(server.url('/post'),
          body: long, onUploadProgress: (s, t) => post.add((s, t)));
      final bytes = _bytes(40 * kb);
      await client.patch(server.url('/patch'),
          body: bytes, onUploadProgress: (s, t) => patch.add((s, t)));
      await client.delete(server.url('/delete'),
          body: bytes, onUploadProgress: (s, t) => delete.add((s, t)));
      final encoded = utf8.encode(long).length;
      return post.isNotEmpty &&
          post.last == (encoded, encoded) &&
          patch.isNotEmpty &&
          patch.last == (bytes.length, bytes.length) &&
          delete.isNotEmpty &&
          delete.last == (bytes.length, bytes.length);
    });

    await check('send with a request: told, and the answer still streams',
        () async {
      final body = _bytes(200 * kb);
      final _Calls calls = [];
      final request = http.Request('PUT', server.url('/send'))..bodyBytes = body;
      final response = await client.send(request,
          onUploadProgress: (s, t) => calls.add((s, t)));
      final answer = await response.stream.bytesToString();
      return calls.isNotEmpty &&
          calls.last == (body.length, body.length) &&
          jsonDecode(answer)['read'] == body.length;
    });

    await check('send with a multipart request: the total is the whole form',
        () async {
      final _Calls calls = [];
      final request = http.MultipartRequest('POST', server.url('/form'))
        ..fields['name'] = 'photo'
        ..files.add(http.MultipartFile.fromBytes('file', _bytes(150 * kb),
            filename: 'photo.bin'));
      final length = request.contentLength;
      final response = await client.send(request,
          onUploadProgress: (s, t) => calls.add((s, t)));
      await response.stream.drain<void>();
      return calls.isNotEmpty && calls.last == (length, length);
    });

    await check('a request without a body does not call it', () async {
      var calls = 0;
      await client.post(server.url('/empty'), onUploadProgress: (s, t) => calls++);
      final response = await client.send(http.Request('GET', server.url('/get')),
          onUploadProgress: (s, t) => calls++);
      await response.stream.drain<void>();
      return calls == 0;
    });

    // ── The progress follows what goes out ─────────────────────────────────
    await check('to a slow server, the progress follows what goes out',
        () async {
      final body = _bytes(8 * mb);
      final watch = Stopwatch()..start();
      final calls = <(int ms, int sent)>[];
      var lastCallBeforeAnswer = true;
      var answered = false;
      final response = await client.put(slow.url('/slow'), body: body,
          onUploadProgress: (sent, total) {
        if (answered) lastCallBeforeAnswer = false;
        calls.add((watch.elapsedMilliseconds, sent));
      });
      answered = true;
      final took = watch.elapsedMilliseconds;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (calls.isEmpty) return false;
      final half = calls.firstWhere((c) => c.$2 >= body.length ~/ 2).$1;
      final all = calls.last.$1;
      lines.add('NOTE 8 MB to a server that reads 4 MB a second: half was '
          'reported after $half ms, all after $all ms, the answer came after '
          '$took ms; ${calls.length} calls');
      // A count of the bytes handed over would say "all" at once. This one
      // says "half" after a quarter of the upload's time at the earliest,
      // and "all" in its last part: the count runs ahead of the server only
      // by what the connection holds.
      return response.statusCode == 200 &&
          jsonDecode(response.body)['read'] == body.length &&
          lastCallBeforeAnswer &&
          calls.last.$2 == body.length &&
          calls.length >= 5 &&
          calls.length <= 260 &&
          half * 4 >= took &&
          all * 10 >= took * 6;
    });

    // ── The body sent twice ────────────────────────────────────────────────
    await check('after a 307 the body goes out again, and is counted again from the start',
        () async {
      // Large and slow enough for several calls each time the body goes
      // out: on a connection inside the device a small body is one call.
      final body = _bytes(12 * mb);
      final _Calls calls = [];
      server.requests.clear();
      server.readRate = 6 * mb;
      final http.Response response;
      try {
        response = await client.put(server.url('/redirect'),
            body: body, onUploadProgress: (s, t) => calls.add((s, t)));
      } finally {
        server.readRate = 0;
      }
      final paths = server.requests.map((r) => '${r.method} ${r.path} ${r.length}');
      // How often a call said "all of it", and how often one said less
      // than the call before it.
      final complete = calls.where((c) => c.$1 == c.$2).length;
      final back = [
        for (var i = 1; i < calls.length; i++)
          if (calls[i].$1 < calls[i - 1].$1) i,
      ];
      final most = calls.fold(0, (m, c) => c.$1 > m ? c.$1 : m);
      final shown = calls.length <= 12
          ? calls.map((c) => c.$1).join(', ')
          : '${calls.take(3).map((c) => c.$1).join(', ')}, … '
              '${calls.skip(calls.length - 3).map((c) => c.$1).join(', ')}';
      lines.add('NOTE 12 MB through a 307: ${calls.length} calls ($shown), '
          '$complete said "all of it", ${back.length} said less than the one '
          'before; the server saw ${paths.join(', ')}');
      // Counted on across the two sendings, the largest value would be
      // twice the body. Counted again from the start, the body's size is
      // reached twice and never passed. A call that says less than the one
      // before shows the same, when the second sending has more than one.
      return response.statusCode == 200 &&
          server.requests.length == 2 &&
          server.requests.every((r) => r.method == 'PUT' && r.length == body.length) &&
          complete == 2 &&
          back.length <= 1 &&
          calls.last == (body.length, body.length) &&
          most == body.length;
    });

    // ── Cancelling, a callback that throws, another isolate ────────────────
    await check('after an abort the callback is not called again', () async {
      // An upload of two seconds, aborted a little after its first call
      // (or after a second and a half without one), then watched for a
      // second: left alone it would be called many times more.
      final body = _bytes(8 * mb);
      final abort = Completer<void>();
      var calls = 0;
      var afterAbort = 0;
      void askAbort() {
        if (!abort.isCompleted) abort.complete();
      }

      final request = http.AbortableRequest('PUT', slow.url('/aborted'),
          abortTrigger: abort.future)
        ..bodyBytes = body;
      var aborted = false;
      final latest = Timer(const Duration(milliseconds: 1500), askAbort);
      try {
        final sending = client.send(request, onUploadProgress: (sent, total) {
          calls++;
          if (abort.isCompleted) {
            afterAbort++;
          } else if (calls == 1) {
            Timer(const Duration(milliseconds: 200), askAbort);
          }
        });
        final response = await sending;
        await response.stream.drain<void>();
      } on http.RequestAbortedException {
        aborted = true;
      } finally {
        latest.cancel();
        await Future<void>.delayed(const Duration(seconds: 1));
      }
      lines.add('NOTE the abort came after $calls call(s)');
      return aborted && calls > 0 && afterAbort == 0;
    });

    await check('a callback that throws does not stop the request', () async {
      final caught = <Object>[];
      http.Response? response;
      final done = Completer<void>();
      runZonedGuarded(() async {
        response = await client.put(server.url('/throws'),
            body: _bytes(200 * kb),
            onUploadProgress: (s, t) => throw StateError('from the callback'));
        done.complete();
      }, (error, stack) => caught.add(error));
      await done.future.timeout(const Duration(seconds: 10));
      return response?.statusCode == 200 &&
          caught.isNotEmpty &&
          caught.every((e) => e is StateError);
    });

    await check('a client in an isolate of its own is told there', () async {
      final result =
          await _inIsolate(server.url('/isolate').toString(), 300 * kb);
      return result[0] == 200 &&
          result[1] > 0 &&
          result[2] == 300 * kb &&
          result[3] == 300 * kb;
    });

    // ── A body that is a file ──────────────────────────────────────────────
    await _checkFiles(lines, check, server, slow, client);
  } finally {
    client.close();
    await server.stop();
    await slow.stop();
  }

  final passed = lines.where((l) => l.startsWith('PASS')).length;
  final failed = lines.where((l) => l.startsWith('FAIL')).length;
  lines.add('DONE $passed passed, $failed failed');
  return lines;
}

/// How long requests take: without the callback, to compare one version of
/// the plugin with another, and with it. The best of five rounds.
Future<void> _time(
    List<String> lines, _Server server, NativeHttpClient client) async {
  Future<int> best(int rounds, Future<void> Function() round) async {
    var best = 1 << 62;
    for (var i = 0; i < rounds; i++) {
      final watch = Stopwatch()..start();
      await round();
      if (watch.elapsedMicroseconds < best) best = watch.elapsedMicroseconds;
    }
    return best;
  }

  final small = _bytes(1024);
  final large = _bytes(1024 * 1024);
  for (var i = 0; i < 50; i++) {
    await client.post(server.url('/warm'), body: small);
  }

  const posts = 300;
  final smallTime = await best(5, () async {
    for (var i = 0; i < posts; i++) {
      await client.post(server.url('/small'), body: small);
    }
  });
  lines.add('NOTE without progress, $posts posts of 1 KB: best of five '
      '${(smallTime / 1000).toStringAsFixed(1)} ms, '
      '${(smallTime / posts).toStringAsFixed(0)} µs each');

  const puts = 20;
  final largeTime = await best(5, () async {
    for (var i = 0; i < puts; i++) {
      await client.put(server.url('/large'), body: large);
    }
  });
  lines.add('NOTE without progress, $puts puts of 1 MB: best of five '
      '${(largeTime / 1000).toStringAsFixed(1)} ms, '
      '${(largeTime / puts / 1000).toStringAsFixed(2)} ms each');

  var calls = 0;
  final toldTime = await best(5, () async {
    for (var i = 0; i < puts; i++) {
      await client.put(server.url('/large'),
          body: large, onUploadProgress: (s, t) => calls++);
    }
  });
  lines.add('NOTE with progress, $puts puts of 1 MB: best of five '
      '${(toldTime / 1000).toStringAsFixed(1)} ms, '
      '${(toldTime / puts / 1000).toStringAsFixed(2)} ms each, '
      '${calls ~/ (5 * puts)} calls a put');
  server.requests.clear();
}
