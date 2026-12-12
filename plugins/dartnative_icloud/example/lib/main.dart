import 'package:dartnative/dartnative.dart';

import 'dartnative_plugin_registrant.dart';
import 'icloud_demo.dart';

void main() {
  // Platform bindings and the plugins' native functions. Keep this as the
  // first line of main(): see lib/dartnative_plugin_registrant.dart.
  DartNativePluginRegistrant.registerAll();
  SystemChrome.defaultStyle = const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  );
  runApp(const ICloudDemo());
}
