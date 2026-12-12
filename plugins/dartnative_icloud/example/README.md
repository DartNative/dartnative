# dartnative_icloud_example

The example app of `dartnative_icloud`: a button for each call, and a check that runs all
of them against a container.

## iCloud setup

The calls need an app with the iCloud capability and a container. The example cannot
carry either, since a container belongs to one developer account: as it is here, every
button answers "iCloud setup needed", which is what an app sees before its setup is done.

To see the calls work:

1. Open `ios/Runner.xcworkspace` in Xcode. On the Runner target, under **Signing &
   Capabilities**, choose your team and a bundle id of yours.
2. Add the **iCloud** capability, tick **iCloud Documents**, and tick or create a
   container. The plugin's README has the entitlements this writes.
3. Run it on a device signed in to iCloud, with the container's id:

   ```sh
   dn pub get
   dn run -d <device-id> --dart-define=ICLOUD_CONTAINER=iCloud.com.yourcompany.yourapp
   ```

## The check

```sh
dn run -d <device-id> \
  --dart-define=ICLOUD_CONTAINER=iCloud.com.yourcompany.yourapp \
  --dart-define=ICLOUD_CHECK=true
```

It uploads, lists, downloads, moves, renames and deletes small files (the largest is
4 MB) in a folder of its own in the container, `dn_icloud_check`, which it deletes at the
end, and says what passed on the screen and in `tmp/icloud_check.txt` in the app's own
folder. Without the iCloud setup it runs the three checks that need no container and says
the rest were not run.

One of the checks downloads a file that is not on the device. To get there it asks iOS to
drop the device's copy of a file it has just uploaded (`lib/evict.dart`), which is what a
second device or a restored phone starts from.

To hot restart the app while a transfer reports its progress, add
`--dart-define=ICLOUD_CHECK_TRANSFER=true`. A 32 MB upload comes first and says each
figure; press `R` while they arrive. Left alone, the upload ends and the check runs.

## Running a DartNative app

DartNative apps need a licence. Subscribe at
[dartpub.dev/framework](https://dartpub.dev/framework), copy your licence key
(`dnk_...`) from the Framework panel, and set it once:

```sh
dn config --license-key dnk_...
```

Use **`dn`** for every run, build and package command.
