# Share extension

Let people send a photo, a video or a file to your app from the iPhone's
share sheet, and do the work in your app's own Dart: the same upload code,
the same encryption, the same database.

iOS runs a share extension as a small program of its own, beside your app.
Your Swift code shows the sheet. It hands each job to Dart and shows what
Dart reports back.

You need DartNative 1.16.0 or later.

## How it works

- Swift starts your app's Dart when the sheet opens.
- Swift sends a **request**: a name, and a few values such as a file's path.
- Your Dart handler does the work. It can report progress on the way.
- Swift gets the **answer**, or the reason there is none.

Dart has no screen here: widgets and `runApp` are not available. The plugins
you name in `pubspec.yaml` are.

## 1. Add the extension

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Choose File > New > Target, then Share Extension.
3. Name it `ShareExtension`, with Swift as the language and Runner under
   Embed in Application. If Xcode asks to activate the new scheme, choose
   Cancel.
4. Select the new target. In its General tab, set Minimum Deployments to the
   iOS version of your app. Xcode picks the newest one, and the extension
   would not run on older iPhones.
5. In its Signing & Capabilities tab, choose the same Team as Runner.

Xcode gives the sheet a storyboard. To build the sheet in code instead, as
the example below does, delete `MainInterface.storyboard`, then open the
extension's `Info.plist` and, under `NSExtension`:

- remove `NSExtensionMainStoryboard`;
- add `NSExtensionPrincipalClass` with the value
  `$(PRODUCT_MODULE_NAME).ShareViewController`;
- choose what the extension accepts. For one photo, under
  `NSExtensionAttributes`, make `NSExtensionActivationRule` a dictionary with
  `NSExtensionActivationSupportsImageWithMaxCount` set to the number 1.

## 2. Name it in `pubspec.yaml`

`target` is the name you gave it in Xcode. `plugins` lists the ones its Dart
uses; the others are not available there.

```yaml
dartnative:
  ios:
    shareExtension:
      target: ShareExtension
      plugins:
        - dartnative_http
```

Then run `dn pub get`. This section is for a share extension only; an action
extension is another kind.

## 3. Write the Dart function

Put it in the file that holds `main`:

```dart
import 'package:dartnative/dartnative.dart';
import 'package:dartnative_http/http.dart';

import 'dartnative_plugin_registrant.dart';

@pragma('vm:entry-point')
void shareExtensionMain() {
  DartNativePluginRegistrant.registerAll();
  final client = NativeHttpClient();
  runExtension((request) async {
    final response = await client.putFile(
      Uri.https('example.com', '/photos'),
      request.payload['path'] as String,
      onUploadProgress: (sent, total) =>
          request.report({'progress': sent / total}),
      abortTrigger: request.cancelled,
    );
    return {'sent': response.statusCode == 200};
  });
}
```

- `request.name` and `request.payload` are what Swift sent.
- `request.report` sends a value to Swift while you work.
- `request.cancelled` completes when Swift cancels. You decide what that
  stops; here it stops the upload.
- What you return is the answer. If your code throws, Swift gets the error's
  text.

## 4. Write the sheet

The whole content of `ShareViewController.swift`:

```swift
import UIKit
import UniformTypeIdentifiers
import dartnative_extension

class ShareViewController: UIViewController {
  private let status = UILabel()
  private var request: DartNativeExtensionRequest?

  override func viewDidLoad() {
    super.viewDidLoad()
    // First, so that Dart is ready by the time there is something to send.
    DartNativeExtension.shared.start(entrypoint: "shareExtensionMain")

    view.backgroundColor = .systemBackground
    status.text = "Preparing…"
    status.numberOfLines = 0
    status.textAlignment = .center
    let cancel = UIButton(type: .system, primaryAction: UIAction(title: "Cancel") { [weak self] _ in
      self?.request?.cancel()
      self?.close()
    })
    let stack = UIStackView(arrangedSubviews: [status, cancel])
    stack.axis = .vertical
    stack.spacing = 16
    stack.alignment = .center
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      stack.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -48),
    ])
    sendPhoto()
  }

  private func sendPhoto() {
    let item = extensionContext?.inputItems.first as? NSExtensionItem
    let image = UTType.image.identifier
    guard let photo = item?.attachments?.first(where: { $0.hasItemConformingToTypeIdentifier(image) })
    else { return close() }
    photo.loadFileRepresentation(forTypeIdentifier: image) { url, _ in
      // iOS removes this file as soon as this block ends, so keep a copy.
      let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
      let copied = url.map { (try? FileManager.default.copyItem(at: $0, to: copy)) != nil } ?? false
      DispatchQueue.main.async { copied ? self.send(copy) : self.close() }
    }
  }

  private func send(_ file: URL) {
    request = DartNativeExtension.shared.send(
      "photo", ["path": file.path],
      onEvent: { [weak self] event in
        guard let progress = (event as? [String: Any])?["progress"] as? Double else { return }
        self?.status.text = "Sending \(Int(progress * 100))%"
      },
      completion: { [weak self] result in
        try? FileManager.default.removeItem(at: file)
        switch result {
        case .success(let answer) where (answer as? [String: Any])?["sent"] as? Bool == true:
          self?.close()
        case .success:
          self?.status.text = "The photo could not be sent. Try again later."
        case .failure(let error):
          print(error.localizedDescription) // the reason, for you
          self?.status.text = "The photo could not be sent. Try again later."
        }
      })
  }

  private func close() {
    extensionContext?.completeRequest(returningItems: nil)
  }
}
```

Both blocks are called on the main thread, so you can change the sheet from
them. Xcode shows an error on the import until you have built the app once
with `dn run` or `dn build ios`.

## 5. Try it

Run the app with `dn run --release` on an iPhone, or with `dn run` on the
simulator. Then open Photos, choose a photo, tap Share and pick your app. If
it is not in the row, tap More at its end.

A debug build can't run Dart in the extension on an iPhone: `send` then fails
and says so.

Before you upload the app to Apple, give the extension the same Version and
Build as your app, in its General tab.

## Good to know

- **Pass files by their path.** iOS gives an extension less memory than an
  app. Plugins such as `dartnative_http` and `dartnative_crypto` read a file
  in small pieces, so a large video takes no more memory than a photo.
- **Keep long work off the main thread.** Dart runs on the thread that draws
  the sheet. Plugins work in the background already; for your own long
  calculations use [`runInBackground`](background.md).
- **Keep the sheet open until the work is done.** When it closes, or when
  the person leaves for another app, iOS may stop the extension. Write down
  what must not be lost before you start, so your app can finish it.
- **To share keys or files with your app,** give both targets the same
  Keychain Sharing group or App Group in Signing & Capabilities, with All
  chosen above the list.
- **A code push fix can reach the extension too.** Give the app and the
  extension the same App Group, as above. The extension then runs a fix once
  your app has started with it. If the fix stops the extension twice in a
  row, the extension goes back to the code of the release. Without a shared
  group it always runs the code of the release you sent to the App Store.

## If it does not work

| What you see | Likely cause | What to do |
|---|---|---|
| `dn` stops at `pod install` and asks for the extension | The name in `pubspec.yaml` is not a target in Xcode | Do step 1 first, and use the same name |
| "… has not called runExtension" | The name given to `start` is not the Dart function's, or the function stopped before `runExtension` | Compare the two names, and keep `@pragma('vm:entry-point')` above the function |
| "… the app is a debug build" | A debug build on an iPhone | `dn run --release` |
| An error about a plugin, only in the extension | The plugin is not in the `plugins` list | Add it, then run `dn pub get` |
| Your app is not in the share sheet | The extension does not accept that kind of file, or needs a newer iOS | Check the activation rule and Minimum Deployments in step 1 |
