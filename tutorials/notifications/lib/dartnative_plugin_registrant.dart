// GENERATED FILE — DO NOT EDIT BY HAND.
//
// Regenerated automatically on `dn pub get` / `dn create` whenever the set of
// DartNative plugins changes. `registerAll()` selects the platform bindings
// AND loads every plugin's FFI symbols, so `main()` needs only:
//
//   void main() {
//     DartNativePluginRegistrant.registerAll();
//     runApp(const MyApp());
//   }
//
// To hand-own this file, delete the header line above; the CLI then stops
// overwriting it.
//
// Plugins loaded:
//   • dartnative_crypto
//   • dartnative_notifications
//   • dartnative_secure_storage
//
// In the app's notification service extension, `registerAll()` loads only
// the plugins listed under `dartnative: ios: notificationService: plugins:`
// in pubspec.yaml, the ones the extension links, and returns.
//
// Plugins loaded in the notification service extension:
//   • dartnative_crypto
//   • dartnative_secure_storage

// ignore_for_file: type=lint

import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';
import 'package:dartnative_ios/dartnative_ios.dart';
import 'package:dartnative_android/dartnative_android.dart';
import 'package:dartnative_crypto/dartnative_crypto.dart';
import 'package:dartnative_notifications/dartnative_notifications.dart';
import 'package:dartnative_secure_storage/dartnative_secure_storage.dart';

abstract final class DartNativePluginRegistrant {
  /// Registers the platform bindings and loads every DartNative plugin's
  /// FFI symbols. Call once as the first line of `main()`, before `runApp`.
  static void registerAll() {
    const dnLicenseToken = String.fromEnvironment('DART_NATIVE_LICENSE_TOKEN');
    if (dnLicenseToken.isNotEmpty) {
      DartNativeLicense.instance.provideToken(dnLicenseToken);
    }
    const dnLicenseKey = String.fromEnvironment('DN_LICENSE_KEY');
    if (dnLicenseKey.isNotEmpty) {
      DartNativeLicense.instance.provideLicenseKey(dnLicenseKey);
    }
    const dnTrialEnded = bool.fromEnvironment('DN_TRIAL_ENDED');
    if (dnTrialEnded) {
      DartNativeLicense.instance.noteTrialEnded();
    }
    if (_inNotificationService) {
      registerNativeBindings(IOSNativeBindings.instance);
      _loadInExtension('dartnative_crypto', () {
        CryptoFFIBindings.loadSymbols();
      });
      _loadInExtension('dartnative_secure_storage', () {
        SecureBindings.loadSymbols();
      });
      return;
    }
    DartNativeLicense.instance.reportPluginUsage(const <String>[
      'dartnative_crypto',
      'dartnative_firebase',
      'dartnative_notifications',
      'dartnative_secure_storage',
    ]);
    registerNativeBindings(
      Platform.isAndroid
          ? AndroidNativeBindings.instance
          : IOSNativeBindings.instance,
    );
    _load('dartnative_crypto', () {
      CryptoFFIBindings.loadSymbols();
    });
    _load('dartnative_notifications', () {
      NotificationsFFIBindings.loadSymbols();
    });
    _load('dartnative_secure_storage', () {
      SecureBindings.loadSymbols();
    });
  }

  /// Loads one plugin's FFI symbols, turning a missing native side into a
  /// message that names the fix.
  static void _load(String plugin, void Function() load) {
    try {
      load();
    } catch (e) {
      dnLog(
        '[dartnative] $plugin: its native symbols are not in this build.\n'
        '  iOS:     run `pod install` in ios/, then rebuild.\n'
        '  Android: rebuild so the plugin library is packaged.\n'
        '  The app keeps going; this plugin will not work until then.\n'
        '  $e',
      );
    }
  }

  /// Whether this is the app's notification service extension, whose
  /// executable lives in the app's `PlugIns/<target>.appex/`.
  static bool get _inNotificationService {
    try {
      return Platform.isIOS && Platform.resolvedExecutable.contains('.appex/');
    } catch (_) {
      return false;
    }
  }

  /// Loads one listed plugin's FFI symbols in the notification service
  /// extension, saying so when its native side is not linked there.
  static void _loadInExtension(String plugin, void Function() load) {
    try {
      load();
    } catch (e) {
      dnLog(
        '[dartnative] $plugin is listed under notificationService: plugins: in '
        'pubspec.yaml,\n'
        '  but its native symbols are not in the notification service extension.\n'
        '  Run `pod install` in ios/, then rebuild.\n'
        '  $e',
      );
    }
  }
}
