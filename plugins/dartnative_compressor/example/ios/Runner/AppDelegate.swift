import Photos
import UIKit
import dartnative_ios

@main
@objc class AppDelegate: DartNativeAppDelegate {
  // The base class owns the engine lifecycle; the window is built in
  // SceneDelegate. Override didCreateEngine(_:) for custom native setup.
}

/// For the plugin's check (lib/compressor_check.dart) only: how many
/// pictures (kind 0) or videos (kind 1) the photo library holds, or -1 when
/// the app may not read the library. Asks for nothing.
@_cdecl("DNCompressorCheckPhotoCount")
public func DNCompressorCheckPhotoCount(_ kind: Int32) -> Int32 {
  guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .authorized else { return -1 }
  return Int32(PHAsset.fetchAssets(with: kind == 1 ? .video : .image, options: nil).count)
}
