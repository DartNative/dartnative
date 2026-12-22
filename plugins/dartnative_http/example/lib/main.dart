import 'package:dartnative/dartnative.dart';

import 'dartnative_plugin_registrant.dart';
import 'download_check.dart';
import 'http_demo.dart';
import 'interceptor_check.dart';
import 'upload_check.dart';

void main() {
  // Registers the platform bindings and the plugins' FFI symbols. Keep this
  // as the first line of main(); see lib/dartnative_plugin_registrant.dart.
  DartNativePluginRegistrant.registerAll();
  // Only with --dart-define=HTTP_UPLOAD_CHECK=true: see upload_check.dart.
  if (uploadCheckRequested) {
    runUploadCheck().then((lines) {
      for (final line in lines) {
        // ignore: avoid_print
        print('[HttpUploadCheck] $line');
      }
    });
  }
  // Only with --dart-define=HTTP_DOWNLOAD_CHECK=true: see download_check.dart.
  if (downloadCheckRequested) {
    runDownloadCheck().then((lines) {
      for (final line in lines) {
        // ignore: avoid_print
        print('[HttpDownloadCheck] $line');
      }
    });
  }
  // Only with --dart-define=HTTP_INTERCEPTOR_CHECK=true: see
  // interceptor_check.dart.
  if (interceptorCheckRequested) {
    runInterceptorCheck().then((lines) {
      for (final line in lines) {
        // ignore: avoid_print
        print('[HttpInterceptorCheck] $line');
      }
    });
  }
  runApp(const PackageSearchApp());
}
