import UIKit
import dartnative_ios

/// AppDelegate for the dartnative_google_maps example app.
///
/// The base class owns the engine lifecycle; the window is built in
/// SceneDelegate. The Maps API key needs no code here: the plugin reads
/// `GMSApiKey` from Info.plist (see README → "Setting up your API key").
@main
@objc class AppDelegate: DartNativeAppDelegate {}
