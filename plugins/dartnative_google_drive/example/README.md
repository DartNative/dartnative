# dartnative_google_drive_example

The example app of `dartnative_google_drive`: a button for each call, a switch between the
app's hidden folder and My Drive, and a check that runs every call against Google Drive.
It signs in with `dartnative_social_sign_in`, on iOS and Android.

The app's bundle ID (iOS) and package name (Android) are both
`com.dartnative.dartnativeGoogleDriveExample`.

## Google Cloud setup

The calls need a Google sign-in, and a sign-in needs OAuth clients of a Google Cloud
project. The example carries none, since they belong to one developer's project: as it
is here, every button answers that setup or sign-in is needed, which is what an app sees
before its setup is done.

To see the calls work, in the [Google Cloud console](https://console.cloud.google.com):

1. **A project.** Create one for trying the example.
2. **The Drive API.** Under **APIs & Services > Library**, find **Google Drive API** and
   click **Enable**.
3. **The consent screen.** Under **Google Auth platform > Branding**, give an app name and
   a support email. Under **Audience**, pick **External**, and add the Google accounts you
   test with as **test users**. Under **Data Access**, add the two scopes the example asks
   for:
   - `https://www.googleapis.com/auth/drive.appdata` (the app's hidden folder)
   - `https://www.googleapis.com/auth/drive.file` (My Drive, the files the app makes)
4. **Three OAuth clients**, under **Google Auth platform > Clients > Create client**:
   - **iOS**, with the bundle ID `com.dartnative.dartnativeGoogleDriveExample`. Its client
     ID ends in `.apps.googleusercontent.com`.
   - **Android**, with the package name `com.dartnative.dartnativeGoogleDriveExample` and
     the SHA-1 fingerprint of your computer's debug key, which this prints:

     ```sh
     keytool -list -v -keystore ~/.android/debug.keystore \
       -alias androiddebugkey -storepass android -keypass android
     ```

   - **Web application**, with no origins or redirect URIs. Android's sign-in takes its
     client ID.

   If Google refuses the bundle ID or the package name because another project uses it,
   give the example an ID of your own (in Xcode, the Runner target under **General**; on
   Android, `applicationId` in `android/app/build.gradle.kts`) and use that.
5. **On iOS, the URL scheme.** Google's sign-in screen comes back to the app through the
   iOS client ID reversed. Put it in `ios/Secrets.xcconfig`, a file git ignores:

   ```sh
   echo 'GOOGLE_REVERSED_CLIENT_ID = com.googleusercontent.apps.1234-abcd' > ios/Secrets.xcconfig
   ```

   where `1234-abcd` stands for the part of your iOS client ID before
   `.apps.googleusercontent.com`. `Info.plist` reads it as `$(GOOGLE_REVERSED_CLIENT_ID)`.

No client ID goes in a file of the example: you pass them when you run it.

## Run it

```sh
dn pub get
dn devices
```

On the iOS simulator:

```sh
dn run -d <simulator-id> \
  --dart-define=GOOGLE_IOS_CLIENT_ID=1234-abcd.apps.googleusercontent.com
```

On the Android emulator, with a system image that has Google Play, signed in to one of
your test accounts:

```sh
dn run -d <emulator-id> \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=5678-efgh.apps.googleusercontent.com
```

Passing both defines works on both platforms; each takes its own. Then tap **Sign in for
Drive**: Google's account picker, then its consent for the folder in use. The other
buttons list, upload a small file with its progress, download it, rename it and delete
it. `--dart-define=GOOGLE_DRIVE_ROOT=myDrive` starts in My Drive instead of the hidden
folder. The switch on the screen changes it too; tap **Sign in for Drive** again there to
grant access to it.

## The check

Sign in once for the folder you want to check, as above; the sign-in stays across
launches. Then:

```sh
dn run -d <device-id> \
  --dart-define=GOOGLE_IOS_CLIENT_ID=... \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=... \
  --dart-define=GOOGLE_DRIVE_CHECK=true
```

It uploads, lists, downloads, moves, renames and deletes files in a folder of its own,
`dn_drive_check`, which it deletes at the end, among them a file of 20 MB of random bytes
that must come back the same. Inside that folder it also makes a second folder of one name
behind the plugin's back, with a file in it, to check the listing of every copy and every
call by id, folders by id among them. A run that passes ends with
`DONE  41 passed, 0 failed`, or two or three more with `GOOGLE_DRIVE_CHECK_EXPIRE` below.
It says each result on the screen and in `drive_check.txt` in the app's temporary folder
(`tmp/` in the app's folder on iOS), with no token and no email address in it. On the iOS
simulator:

```sh
cat "$(xcrun simctl get_app_container booted com.dartnative.dartnativeGoogleDriveExample data)/tmp/drive_check.txt"
```

Without a sign-in it runs the two checks that need none and says the rest were not run.
The button **Check every call** runs the same check.

More defines:

- `--dart-define=GOOGLE_DRIVE_CHECK_EXPIRE=true` adds a token that expires in the middle of
  a transfer: once a long upload is under way, and once a long download has lost its
  connection, the app's token function hands out a token Drive refuses, one time. The
  check passes when the plugin asks for a fresh token, the transfer goes on from where it
  was (it counts the bytes sent and asked for), and the file arrives whole. If Drive takes
  the changed token on an upload without refusing it, the check says so in a `NOTE` line.
- `--dart-define=GOOGLE_DRIVE_CHECK_TRANSFER=true` puts a 64 MB upload first, which says
  each figure and adds its lines to `drive_transfer.txt` beside the report. Press `R` while
  the figures arrive: the app starts again, and so does the upload. Left alone, the upload
  ends and the check runs.
- `--dart-define=GOOGLE_DRIVE_CHECK_EXIT=true` closes the app when the check is done.

The plugin's `tool/drive_check.dart` runs the same check on a computer, with an access
token in an environment variable.

## Running a DartNative app

DartNative apps need a licence. Subscribe at
[dartpub.dev/framework](https://dartpub.dev/framework), copy your licence key
(`dnk_...`) from the Framework panel, and set it once:

```sh
dn config --license-key dnk_...
```

Use **`dn`** for every run, build and package command.
