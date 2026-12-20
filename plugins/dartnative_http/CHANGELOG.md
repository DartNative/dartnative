## 1.3.0

- You can now upload a file straight from its path: `putFile(url, path)`.
  The phone reads the file as it sends it, so its bytes never reach your
  Dart code, and a file of any size takes the same little memory.
- `offset` and `length` send a part of the file, for an upload in parts.
- `onUploadProgress` follows the upload, and completing `abortTrigger`
  cancels it.
- `FileRequest` is the same as a request for `send`, with any method that
  carries a body.
- A file that cannot be read, a part past its end, and a file that gets
  shorter while it is sent fail with a `RequestFileException`, so your code
  can tell them from a network failure.
- On iOS, many requests in a row from a background isolate use less memory.
- On Android, a request whose body does not fit in memory fails with a
  `ClientException` that says so.
- On Android, if the app stops at its first request with
  `Failed to lookup symbol` after the update, run `dn clean` once, then
  build again.

## 1.2.0

- You can now follow an upload and a download.
- For an upload, pass `onUploadProgress` to `post`, `put`, `patch`,
  `delete` or `send`: it is called with the bytes sent so far and the
  body's size.
- The upload's count is the phone's own, so a progress bar shows what has
  really gone out, on iOS and on Android.
- For a download, pass `onDownloadProgress` to `get`, `post`, `put`,
  `patch`, `delete` or `send`: it is called with the bytes received so far
  and the body's size.
- The download's size is null when it is not known: the server did not
  announce it, or the body is compressed.
- On Android, if the app stops at its first request with
  `Failed to lookup symbol` after the update, run `dn clean` once, then
  build again.

## 1.1.2

- On iOS, requests are faster. When several run at once, the client keeps
  using its open connections instead of opening new ones, and each response
  reaches your code with less work.
- On iOS, large responses reach your code sooner.
- On Android, requests are faster with the HTTP cache on (the default). A
  response the cache could never reuse, one with no `ETag`,
  `Last-Modified`, `Expires` or `max-age`, is no longer written to it. On a
  mid-range phone, that write cost about 1 ms per small request and 5 ms
  per megabyte. Such a response is also no longer returned for a request
  that sends `Cache-Control: max-stale`. The cache starts empty once after
  the update.
- On Android, if the app stops at its first request with
  `Failed to lookup symbol` after the update, run `dn clean` once, then
  build again.

## 1.1.1

- On iOS, the first request after the app starts is faster.

## 1.1.0

- WebSockets now work too, through `NativeWebSocket`.

## 1.0.0

- First release: an HTTP client for iOS and Android that runs on the phone's
  own networking and works with your `package:http` code.
