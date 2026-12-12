import 'dart:async';

import 'package:dartnative/dartnative.dart';

import 'compressor_check.dart';
import 'dartnative_plugin_registrant.dart';
import 'screens/compressor_demo.dart';

void main() {
  DartNativePluginRegistrant.registerAll();
  // Only with --dart-define=COMPRESSOR_CHECK=<address>,
  // COMPRESSOR_STRESS=<address> or COMPRESSOR_GALLERY_DENIED=<address>: see
  // compressor_check.dart.
  if (compressorCheckRequested) unawaited(runCompressorCheck());
  if (compressorStressRequested) unawaited(runCompressorStress());
  if (compressorGalleryDeniedRequested) {
    unawaited(runCompressorGalleryDenied());
  }
  runApp(const CompressorDemo());
}
