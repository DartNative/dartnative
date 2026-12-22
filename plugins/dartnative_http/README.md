# dartnative_http

An HTTP client for DartNative apps that runs on the networking libraries
native apps use: NSURLSession on iOS, OkHttp on Android. It implements
package:http's `Client`, so code written for package:http works unchanged.
WebSockets come with it: same package, same import, nothing extra to add.
iOS and Android.

## Why you'll like it

- **What native apps get, at almost their speed**: your requests go
  through the phone's own networking, so they get HTTP/2 (and HTTP/3 on
  iOS), the phone's proxy and VPN settings, an HTTP cache and cookies,
  none of which dart:io's client gives you.
  [dartnative_http or dart:io?](#dartnative_http-or-dartio) has the
  details.
- **Your UI stays smooth**: the request itself, HTTPS, decompression and
  HTTP/2 run on the platform's own networking threads, not on your app's UI
  thread.
- **Fast JSON**: `getJson` downloads a URL and decodes the JSON on a
  background isolate that DartNative keeps ready, then hands you the result
  without copying it.
- **No extra copies**: for `get`, `post`, `put`, `patch`, `delete` and
  `head`, the response body stays in native memory, and `response.bodyBytes`
  reads it there instead of copying it.
- **Works with your existing code**: `NativeHttpClient` is a package:http
  `Client`, so you can pass it to anything that expects one.
- **WebSockets included**: `NativeWebSocket` keeps a connection to the
  server open, so messages can flow both ways at any time (chat, live
  scores, live updates), on the same native networking. The socket, its
  event types and its exceptions are all in this package. Nothing else to
  add.

## Highlights

- **`NativeHttpClient()`** creates the client. Create one and reuse it for
  all your requests: the client keeps its connections to a server open, so
  later requests to the same server start faster. Call `client.close()` when
  you no longer need it.
- **`getJson(url)`** downloads a URL and decodes the body as JSON, into the
  same maps, lists, strings and numbers that `jsonDecode` returns. The result
  has the status code, the headers, the final URL (after any redirects) and
  the decoded `json`. The body is decoded whatever the status code, so check
  `statusCode` as you would after `get`. A body that is not valid JSON throws
  a `FormatException`; a request that fails throws package:http's
  `ClientException`, as `get` does.
- **`get`, `post`, `put`, `patch`, `delete` and `head`** work as in
  package:http. For a request body, pass a `String`, a list of bytes, or a
  `Map<String, String>` of form fields.
- **`send`** delivers a large download piece by piece, so the whole file is
  never held in memory at once. If your code falls behind (for example while
  it writes a piece to a file), the download pauses once about 1 MB is
  waiting for you, and continues when you read on.
- **To cancel a request**, send a package:http `AbortableRequest` and
  complete its `abortTrigger`. The request then fails with a
  `RequestAbortedException`.
- **To follow an upload**, pass `onUploadProgress` to `post`, `put`,
  `patch`, `delete` or `send`. It is called with the bytes sent so far and
  the body's size, as the phone sends them, so a progress bar shows what
  has really gone out.
- **To upload a file**, pass its path to `putFile`. The phone reads the file
  as it sends it, so its bytes never reach your Dart code and a file of any
  size takes the same little memory. `offset` and `length` send a part of
  it.
- **To follow a download**, pass `onDownloadProgress` to `get`, `post`,
  `put`, `patch`, `delete` or `send`. It is called with the bytes received
  so far and the body's size. The size is null when it is not known.
- **Interceptors** run code of yours for every request: before it is sent,
  when its response arrives and when it fails. Add an authorization header,
  renew a token and send the request again, log what is sent, or answer a
  request yourself. They work as in the `dio` package (`Interceptor`,
  `InterceptorsWrapper`, `QueuedInterceptor`, `LogInterceptor`). A client
  without interceptors sends its requests exactly as before.
- **Options**: `timeout` is how long a request may wait for data before it
  fails; when you do not set it, the platform's own default applies. `cache`
  turns HTTP caching on or off and `cookies` turns cookies on or off; both
  are on by default. `ios:` holds the settings that exist on iOS only:
  whether requests may use cellular data or networks the system marks as
  expensive (a personal hotspot, for example), whether they may run while Low
  Data Mode is on, and whether a request with no network waits for one
  instead of failing at once.
- **Cookies** are shared by every client in the app. On iOS they are kept
  between launches; on Android they last until the app is closed.
- **Background isolates**: the client also works inside your own isolate,
  for example in `Isolate.run`. Create the client in that isolate.
- **`NativeWebSocket.connect(url)`** opens a WebSocket: a connection that
  stays open, so your app and the server can send each other messages at
  any time. Messages from the server arrive on `socket.events`; send yours
  with `socket.sendText` or `socket.sendBytes`, and call `socket.close()`
  when you are done. The socket, its events and its exceptions all come from
  the one import, `package:dartnative_http/http.dart`. The WebSockets part
  of "Quick look" has an example and the details.

## Install

```yaml
dependencies:
  dartnative_http: ^1.4.0   # from dartpub.dev
```

```bash
dn pub get
```

```dart
void main() {
  DartNativePluginRegistrant.registerAll();
  runApp(const MyApp());
}
```

## Quick look

```dart
import 'dart:convert';

import 'package:dartnative_http/http.dart';

final client = NativeHttpClient();

// Fetch JSON: the request and the decoding both run off the UI thread.
final response = await client.getJson(Uri.https('example.com', '/items.json'));
if (response.statusCode == 200) {
  final items = response.json as List;
  // ...
}

// Send data, as with package:http.
await client.post(
  Uri.https('example.com', '/items'),
  headers: {'content-type': 'application/json'},
  body: jsonEncode({'name': 'Dart'}),
);

client.close(); // when you no longer need the client
```

`getJson` sends a GET. For any other request whose answer is JSON, decode the
body with DartNative's `jsonDecodeInBackground`, which also keeps the UI
thread free:

```dart
import 'dart:convert';

import 'package:dartnative/dartnative.dart';

final url = Uri.https('example.com', '/items');
final response = await client.post(url, body: jsonEncode({'name': 'Dart'}));
final result = await jsonDecodeInBackground(response.bodyBytes);
```

A large download, read as it arrives:

```dart
import 'package:http/http.dart' as http;

final request = http.Request('GET', Uri.https('example.com', '/big-file.zip'));
final download = await client.send(request);
await for (final chunk in download.stream) {
  // write the chunk to a file, update a progress bar, ...
}
```

A request you can cancel:

```dart
import 'dart:async';

import 'package:http/http.dart' as http;

final url = Uri.https('example.com', '/items.json');
final cancel = Completer<void>();
final request = http.AbortableRequest('GET', url, abortTrigger: cancel.future);
final pending = client.send(request);
cancel.complete(); // for example when the user leaves the screen
try {
  await pending;
} on http.RequestAbortedException {
  // the request was cancelled
}
```

An upload with its progress:

```dart
import 'dart:io';

final photo = await File('photo.jpg').readAsBytes();
final response = await client.put(
  Uri.https('example.com', '/photos/1'),
  body: photo,
  onUploadProgress: (sent, total) {
    // update a progress bar: sent / total
  },
);
```

`onUploadProgress` is called on the isolate that sent the request, about
every half per cent of a large body, and never after the response has
arrived. A request without a body does not call it. If the phone has to
send the body again (after a 307 or 308 redirect, or when the connection
was lost), `sent` starts again from the beginning. To cancel such an upload
too, pass the callback to `send` with an `AbortableRequest`.

A file, sent from its path:

```dart
import 'dart:async';

final cancel = Completer<void>();
final response = await client.putFile(
  Uri.https('example.com', '/videos/1'),
  file.path,
  headers: {'content-type': 'video/mp4'},
  onUploadProgress: (sent, total) {
    // update a progress bar: sent / total
  },
  abortTrigger: cancel.future, // cancel.complete() stops the upload
);
```

The phone reads the file a small piece at a time as it sends it. The bytes
never reach your Dart code, so a large video takes no more memory than a
small photo. That also makes it a good fit for an app extension, where
memory is limited.

To send a large file in parts, give each request its part. `length` left
out means up to the end of the file:

```dart
await client.putFile(url, file.path, offset: 5 * 1024 * 1024, length: 5 * 1024 * 1024);
```

For another method, or to read the answer as it arrives, send a
`FileRequest`:

```dart
final request = FileRequest('POST', url, file.path)
  ..headers['content-type'] = 'video/mp4';
final response = await client.send(request);
```

Leave the file as it is until the request has ended. If something is wrong
with the file, the request fails with a `RequestFileException`, and its
`problem` says what: `unreadable` (there is no such file, or your app may
not read it), `outOfRange` (the part reaches past the end of the file) or
`shortened` (the file got shorter while it was being sent). Trying again
does not help then, as it can after a network failure:

```dart
import 'package:http/http.dart' as http;

try {
  await client.putFile(url, file.path);
} on RequestFileException catch (e) {
  // something is wrong with the file: e.problem
} on http.ClientException {
  // the network failed: try again later
}
```

A download with its progress:

```dart
final response = await client.get(
  Uri.https('example.com', '/photos/1.jpg'),
  onDownloadProgress: (received, total) {
    if (total != null) {
      // update a progress bar: received / total
    }
  },
);
```

`onDownloadProgress` is called on the isolate that sent the request, about
every half per cent of a large body, and once more when the body has
ended. `total` is null when the size is not known: the server did not
announce it, or the body is compressed. The phone decompresses such a body,
so `received` counts the bytes your code gets, while the size the server
announced counts the compressed ones. A response without a body does not
call it.

The callback changes nothing else: with `get` and the other whole-body
calls the body still stays in native memory. For a file too large to hold
in memory, pass the callback to `send` and write each chunk where it
belongs:

```dart
import 'dart:io';

import 'package:http/http.dart' as http;

final request = http.Request('GET', Uri.https('example.com', '/big-file.zip'));
final download = await client.send(
  request,
  onDownloadProgress: (received, total) {
    // update a progress bar
  },
);
await download.stream.pipe(File('big-file.zip').openWrite());
```

With `send`, `received` counts what has arrived from the network, which
can be up to about 1 MB more than your code has read. To cancel such a
download, send an `AbortableRequest`: after the abort the callback is not
called again.

Every option, shown with its default. `timeout` alone has no default of its
own: the platform's applies.

```dart
final client = NativeHttpClient(
  timeout: const Duration(seconds: 20), // fail after 20 seconds without data
  cache: true,   // follow HTTP caching
  cookies: true, // send and keep cookies
  ios: const IosHttpOptions(
    allowsCellularAccess: true,
    allowsExpensiveNetworkAccess: true,   // personal hotspots and the like
    allowsConstrainedNetworkAccess: true, // requests while Low Data Mode is on
    waitsForConnectivity: false,
  ),
);
```

### Interceptors

An interceptor is code of yours that the client runs for every request:
before it is sent, when its response arrives, and when it fails. Use one to
add an authorization header, to renew a token, to log what is sent, or to
answer a request yourself.

They work as in the `dio` package: the same classes, handlers and order of
calls. What an interceptor receives is package:http's: the request, the
response and the `ClientException`.

```dart
import 'package:dartnative_http/http.dart';

final client = NativeHttpClient();

client.interceptors.add(
  InterceptorsWrapper(
    onRequest: (request, handler) {
      request.headers['authorization'] = 'Bearer $token';
      handler.next(request); // go on with the request
    },
    onResponse: (response, handler) {
      handler.next(response); // hand the response to the caller
    },
    onError: (error, handler) {
      handler.next(error); // let the request fail with it
    },
  ),
);
```

Every way to send a request goes through the interceptors: `get`, `post`,
`put`, `patch`, `delete`, `head`, `putFile`, `send` and `getJson`. A
WebSocket connection does not. They are called in the order you added
them: every `onRequest`, then the request is sent, then every `onResponse`,
or every `onError` if it failed. Leave out the functions you do not need.

Each function ends by calling its handler once. Call it on every path,
also before an early return: a request whose handler is never called never
ends.

- **`handler.next(...)`** passes the request, the response or the failure
  on to the next interceptor.
- **`handler.resolve(response)`** ends the request with that response. From
  `onRequest`, the request is then never sent; from `onError`, the caller
  gets the response in place of the failure.
- **`handler.reject(error)`** fails the request with that
  `ClientException`. The `onError` of the interceptors is not called for
  it, unless you pass `true` as a second argument.

The functions may be `async`. To keep the code in a class of its own,
extend `Interceptor`:

```dart
import 'package:http/http.dart' as http;

class AuthInterceptor extends Interceptor {
  @override
  void onRequest(http.BaseRequest request, RequestInterceptorHandler handler) {
    request.headers['authorization'] = 'Bearer $token';
    handler.next(request);
  }
}

client.interceptors.add(AuthInterceptor());
```

A status such as 401 or 500 is a response, not a failure, as everywhere
in package:http, so look for it in `onResponse`. `onError` is called when
the request got no response: the network failed, the request timed out or
was aborted, or an interceptor threw a `ClientException`.

An error of another kind that an interceptor throws goes straight to the
caller of the request. So to give your callers an error type of your own,
throw it from `onError`:

```dart
client.interceptors.add(
  InterceptorsWrapper(onError: (error, handler) => throw MyNetworkError(error)),
);
```

To send a request again, call `handler.sendAgain()` in `onResponse` or
`onError`. This one tries a GET once more when the server was busy:

```dart
client.interceptors.add(
  InterceptorsWrapper(
    onResponse: (response, handler) async {
      final busy = const {502, 503, 504}.contains(response.statusCode);
      if (!busy || handler.request.method != 'GET' || handler.timesSentAgain > 0) {
        return handler.next(response);
      }
      handler.resolve(await handler.sendAgain());
    },
  ),
);
```

`sendAgain` sends a copy of the request: the same method, URL, headers
and body, whether the body is text, bytes, a multipart form or a file. The
copy is sent by the same call, so a `getJson` is still decoded in the
background, and the caller's progress callbacks and abort trigger work for
it too. It goes through every interceptor again.

`handler.timesSentAgain` says how many times this interceptor has sent
the request again, so it is 1 for the copy. Check it before you send
again, as above. Without the check, a request the server keeps turning
down would be sent again and again, until `sendAgain` refuses after 20
times. Each interceptor has its own count, so this one works together
with the next example: a request sent again because the server was busy
still gets its token renewed.

To renew a token once and send the request again:

```dart
final tokenClient = NativeHttpClient(); // sends the renewal's own request

String? token;
Future<String>? renewing;

String? authorization() => token == null ? null : 'Bearer $token';

client.interceptors.add(
  InterceptorsWrapper(
    onRequest: (request, handler) {
      if (token != null) request.headers['authorization'] = authorization()!;
      handler.next(request);
    },
    onResponse: (response, handler) async {
      // Pass on a 401 for a request that was already sent again: the new
      // token did not help, and trying once more would never end.
      if (response.statusCode != 401 || handler.timesSentAgain > 0) {
        return handler.next(response);
      }
      // Renew the token, unless another request has renewed it since this
      // one was sent. Requests answered with 401 at the same time share
      // one renewal.
      if (renewing != null || handler.request.headers['authorization'] == authorization()) {
        token = await (renewing ??= renewToken(tokenClient).whenComplete(() => renewing = null));
      }
      handler.resolve(await handler.sendAgain());
    },
  ),
);
```

`handler.request` is the request the response answers. The request sent
again passes through `onRequest`, which gives it the new token. If the
server answers 401 to the new token as well, the caller gets that 401.
After `sendAgain`, do not pass the first response on: it was given up.

`renewToken` is your own function that asks your server for a new token.
Give it a client of its own, as here. Sent through `client`, the renewal
would pass through this interceptor too, and a 401 to the renewal itself
would wait for the renewal to end, which it never would. If `renewToken`
fails, the request fails with its error.

`onRequest` may wait as well: `await` there what must be ready before the
request goes out, such as a renewal that is under way.

`onResponse` gets the kind of response the method returns: a `Response`
from `get`, a `StreamedResponse` from `send`, a `JsonResponse` from
`getJson`. When the body a `getJson` received is not JSON, as often with a
401 or a 502, `onResponse` gets a `Response` with the status and the
bytes, and the caller gets the `FormatException` afterwards. An
interceptor may end a request with any of the three kinds: the caller gets
the kind its method returns. If you replace the response of a `send`
yourself, nobody reads the first one, so end it with
`response.stream.listen(null).cancel()`.

To see what your app sends and receives, add a `LogInterceptor`. Add it
last, so that it logs what the interceptors before it changed. It prints in
debug builds only, unless you give it a `logPrint` of your own:

```dart
client.interceptors.add(LogInterceptor(requestBody: true, responseBody: true));
```

A `QueuedInterceptor` (or `QueuedInterceptorsWrapper`, from functions)
handles one request at a time: while its `onRequest` works on a request,
the requests after it wait. Use it when something must be ready before any
request goes out, for example a token fetched once:

```dart
final tokenClient = NativeHttpClient(); // sends the token's own request

client.interceptors.add(
  QueuedInterceptorsWrapper(
    onRequest: (request, handler) async {
      token ??= await fetchToken(tokenClient);
      request.headers['authorization'] = 'Bearer $token';
      handler.next(request);
    },
  ),
);
```

A request that a queued interceptor sends through its own client would wait
behind the request it is working on, and neither would ever go on. Send it
with another client, as above. That is also why the renewal further up
uses a plain interceptor: there, the request sent again passes through
`onResponse` while the first one is still in it. In a queued interceptor,
`handler.sendAgain()` fails with a `StateError` for that reason.

A client without interceptors sends its requests exactly as before. Three
interceptors add about 2 millionths of a second to a request; in dio 5.11.1
the same three add about 15.

If you already use dio, this table shows what to write here for each
thing you write there. Most rows are only a new name. Two rows work
differently: a status such as 401 arrives in `onResponse`, and an error
that an interceptor throws is not wrapped.

| dio | dartnative_http |
|---|---|
| `dio.interceptors.add(...)` | `client.interceptors.add(...)` |
| `RequestOptions options` | `BaseRequest request`: `request.headers`, `request.url`, `request.method` |
| `Response response` | `BaseResponse response`: a `Response`, a `StreamedResponse` or a `JsonResponse` |
| `DioException err` | `ClientException error` |
| `err.requestOptions`, `response.requestOptions` | `handler.request` |
| a 401 or a 500 arrives in `onError`, as `err.response` | it arrives in `onResponse`, as `response.statusCode` |
| `dio.fetch(err.requestOptions)` | `handler.sendAgain()` |
| `CancelToken` | the request's `abortTrigger` |
| an error an interceptor throws arrives in `onError`, wrapped in a `DioException` | a `ClientException` arrives in `onError`; any other error goes to the caller as it is |

### WebSockets

A WebSocket is a connection that stays open, so your app and the server can
send each other messages at any time. The import is the same one as above:
`package:dartnative_http/http.dart` gives you the socket, its event types and
its exceptions. There is no other package to add.

Connect, listen, send, close:

```dart
import 'package:dartnative_http/http.dart';

final socket = await NativeWebSocket.connect(Uri.parse('wss://example.com/chat'));

// Everything the server sends arrives here, one event at a time.
socket.events.listen((event) {
  switch (event) {
    case TextDataReceived(:final text):
      print('Message: $text');
    case BinaryDataReceived(:final data):
      print('Binary message: ${data.length} bytes');
    case CloseReceived(:final code, :final reason):
      // Always the last event: the server closed the connection, or it was
      // lost (then the code is 1006). Errors never arrive here.
      print('Closed: $code $reason');
  }
});

socket.sendText('Hello');

await socket.close(); // when you are done, for example when the screen closes
```

What can go wrong, and where it shows up:

```dart
import 'package:dartnative_http/http.dart';

final NativeWebSocket socket;
try {
  socket = await NativeWebSocket.connect(Uri.parse('wss://example.com/chat'));
} on WebSocketException {
  // The connection could not be opened: no network, a wrong address, the
  // server refused, ... Tell the user, or try again later.
  return;
}

try {
  socket.sendText('Hello');
} on WebSocketConnectionClosed {
  // The connection is already closed, by you or by the server.
}
```

- **The URL** starts with `wss://` (secure) or `ws://`; anything else throws
  an `ArgumentError`.
- **Three kinds of event** arrive on `socket.events`: `TextDataReceived`
  with the `text`, `BinaryDataReceived` with the `data` (a `Uint8List`), and
  `CloseReceived` with a `code` and a `reason`. `CloseReceived` is always the
  last one: the server closed the connection, or it was lost (then the code
  is 1006). Errors never arrive on `events`. Listen to `socket.events` once:
  a second `listen` throws a `StateError`.
- **Two exceptions**: `connect` throws a `WebSocketException` when it cannot
  open the connection, or when the server picks a subprotocol you did not
  offer. `sendText`, `sendBytes` and `close` throw a
  `WebSocketConnectionClosed` once the connection is closed, by either side.
- **Closing**: `socket.close()` with no arguments is fine. If you give a
  code, it must be 1000 or between 3000 and 4999, and a reason at most 123
  bytes; anything else throws an `ArgumentError`.
- **Subprotocols**: only when your server's documentation names one, pass it
  as `protocols: ['its-name']`. `socket.protocol` is the one the server
  chose, or `''` if none.
- **Cookies** are sent and kept just as `NativeHttpClient` sends and keeps
  them.
- **Message size on iOS**: one message from the server must be smaller than
  1 MB, or the connection closes. Android has no such limit.
- **Background isolates**: the socket also works inside your own isolate,
  for example in `Isolate.run`. Connect on that isolate.
- **Already using package:web_socket_channel?**
  `AdapterWebSocketChannel(socket)` turns the socket into a
  `WebSocketChannel`. You don't need that package otherwise.

## dartnative_http or dart:io?

Both are supported, so you can pick the one that fits your app.

**dartnative_http for servers on the internet**, which is what almost
every app talks to. It sends your requests through the phone's own
networking, the same code native apps use, so your app gets what they
get:

- **HTTP/2, and HTTP/3 on iOS.** Many requests to a server travel
  together over one connection, and HTTP/3 copes better with patchy
  mobile networks. dart:io only speaks HTTP/1.1.
- **The phone's proxy and VPN settings**, which dart:io ignores.
- **An HTTP cache**: when the server allows it, a response is reused
  instead of downloaded again.
- **Cookies**, kept for you from one request to the next.

**Almost as fast as a native app.** Your requests run on the same
NSURLSession and OkHttp that Swift and Kotlin apps use, and going through
Dart adds very little: well under a millisecond per request on iPhone,
and about a millisecond on Android. That is a small fraction of the time
a request spends waiting for a server on the internet.

**dart:io's `HttpClient` for hundreds of requests a second to a server
that replies instantly**, for example one on the same phone or your local
network. It does less work per request, which only shows when there is
no network to wait for.

```dart
import 'dart:io';

import 'package:http/io_client.dart';

final client = IOClient(HttpClient()); // instead of NativeHttpClient()
```

## Platform setup

### iOS

No native setup required.

### Android

No native setup required: the plugin declares the `INTERNET` permission for
you.

## Example

The [`example/`](./example) app is Dart Package Search, the example app of
Dart's own `http` package, rewritten with DartNative's widgets: it searches
pub.dev's packages as you type, and every request goes through one
`NativeHttpClient`. Borrow from it freely.

## Credits & license

- The client is **adapted from**
  [`cupertino_http`](https://github.com/dart-lang/http/tree/master/pkgs/cupertino_http)
  and [`ok_http`](https://github.com/dart-lang/http/tree/master/pkgs/ok_http)
  by the Dart project authors (BSD-3-Clause), with the platform calls
  rewritten over FFI.
- The interceptors are **adapted from** [`dio`](https://github.com/cfug/dio)
  by Wen Du and the CFUG team (MIT): its interceptor classes, handlers and
  `LogInterceptor`, on package:http's requests and responses.
- On Android it runs on [OkHttp](https://square.github.io/okhttp/)
  (Apache-2.0).

First-party DartNative plugin, free to use in any DartNative app. Distributed
through [dartpub.dev](https://dartpub.dev); report issues on the plugin's page.
