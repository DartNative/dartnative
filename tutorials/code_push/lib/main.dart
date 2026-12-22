// The app's entry point.
//
// Only main() lives here. The screen is in checkout_screen.dart and the four
// mistakes are in fix_me.dart.

import 'package:dartnative/dartnative.dart';

import 'checkout_screen.dart';
import 'dartnative_plugin_registrant.dart';

void main() {
  // Platform bindings + (once you add plugins) their FFI symbols. Keep this
  // as the FIRST line of main() — see lib/dartnative_plugin_registrant.dart.
  DartNativePluginRegistrant.registerAll();
  // Dark status-bar icons over the white screen.
  SystemChrome.defaultStyle = const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  // Code push needs nothing here. A fix that an earlier run downloaded is in
  // place before this line runs, and runApp asks for a newer one once the
  // screen is up. The release version it checks a fix against is the one
  // `dn release` wrote into dn_code_push.yaml. With no fix, or a fix that does
  // not fit this release, the app runs exactly as shipped.
  runApp(const CheckoutScreen());
}
