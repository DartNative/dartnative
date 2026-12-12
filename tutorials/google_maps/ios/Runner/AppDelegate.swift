import UIKit
import dartnative_ios

/// AppDelegate for the google-maps tutorial app.
///
/// The base class owns the engine lifecycle; the window is built in
/// SceneDelegate. The Maps API key needs no code here: the plugin reads
/// `GMSApiKey` from Info.plist.
@main
@objc class AppDelegate: DartNativeAppDelegate {}
