# How code push works

Code push sends a fix straight to the phones that already have your app,
without a new version on the App Store or Google Play. This page shows what
happens between `dn patch` and the fixed app, and why Android and iPhone do
it differently. To try it yourself, follow the
[code push tutorial](../tutorials/code_push/). It also shows how to release
and send fixes
[from CI or a remote machine](../tutorials/code_push/#from-ci-or-a-remote-machine).

## What happens to a fix

```mermaid
flowchart TD
    R["<b>dn release</b><br>builds the store version<br>and remembers it"] --> S["App Store, Google Play"]
    S --> P["Your app on a phone"]
    R --> F["You correct the code,<br>then run <b>dn patch</b>"]
    F --> D["dn compares with the release<br>and sends only what changed"]
    D --> U["Update service"]
    U --> A["The app starts, asks for a fix<br>and downloads it in the background"]
    P --> A
    A --> N["Next start: the fix is checked<br>and runs from the first screen"]
    N -- "the app does not get<br>through its start" --> B["The start after that puts the fix<br>aside and runs the store version"]
    U -. "optional" .-> W["You send a silent push:<br>it wakes the app, which<br>downloads the fix"]
    W --> N
    A -. "optional" .-> T["Your app is told that a fix waits<br>and asks people to reopen it"]
    T --> N
```

In the diagram, the solid arrows happen by themselves. The dotted ones are
optional steps, explained in
[Making an urgent fix arrive sooner](#making-an-urgent-fix-arrive-sooner).

1. **Release.** `dn release` builds the app you send to the stores and
   remembers exactly what was in it.
2. **Fix.** You correct the code and run `dn patch`. It compares your code
   with that release and sends only the difference.
3. **Download.** Each time the app starts, it asks whether a fix is waiting
   and downloads it in the background. The running app does not change.
4. **Start.** At the next full start the app runs with the fix.

A new fix replaces the one before it. Each one holds everything that differs
from the release, so phones never need them in order.

## Making an urgent fix arrive sooner

A fix needs two starts: one downloads it, the next one runs it. That is soon
enough for most fixes. For an urgent one, your app can do more. Both are
optional, and both work on Android and iPhone.

- **Send a silent push, so the fix is there sooner.** After `dn patch` you
  send a push without a notification, through your own Firebase project. It
  wakes the app, `CodePush.checkFromPush()` downloads the fix, and the next
  start runs it. People need not open the app once just to download. Android
  and iOS decide when such a push arrives, and some phones will not get it:
  those download the fix when the app starts, as always.
  [How to set it up](../tutorials/code_push/#getting-a-fix-to-phones-sooner).
- **Ask people to reopen the app.** When a fix has been downloaded while the
  app is in use, `CodePush.nextStartChanges` tells your app, and
  `CodePush.nextStart` says what the next start will run. Your app can then
  show a message or a screen of its own. DartNative shows nothing by itself
  and never closes an app that someone is using.
  [How to set it up](../tutorials/code_push/#telling-people-a-fix-is-waiting).

## Android and iPhone

On both, a fix can change any of your Dart code, your packages included, and
only the difference from the app on the phone is sent. What differs is how the
fixed code runs. Android lets an app run compiled code that it downloaded.
Apple does not: an iPhone runs only the compiled code that came with the app
from the store.

```mermaid
flowchart LR
    subgraph Android
        direction TB
        A1["Your whole app is compiled again"] --> A2["The difference from the app<br>on the phone is sent"]
        A2 --> A3["The phone puts the new<br>compiled app together"]
        A3 --> A4["<b>All code runs compiled</b>"]
    end
    subgraph iPhone
        direction TB
        I1["Your whole app is compiled again"] --> I2["The difference from the app<br>on the phone is sent"]
        I2 --> I3["The phone puts the new app together<br>and keeps what did not change"]
        I3 --> I4["<b>Unchanged code runs compiled from<br>the store version, changed and new<br>code runs in an interpreter</b>"]
    end
```

| | Android | iPhone |
|---|---|---|
| What is sent | the difference between two compiled apps | the same |
| What a fix can change | any of your Dart code, your packages included | the same |
| Speed after the fix | the same as before | the same for everything you did not change; changed and new functions run interpreted, the way a React Native app runs all its code |

On iPhone, a loop in the code you changed runs about six times slower than
compiled. In practice you rarely see the difference. A fix usually changes a
small part of your app, and most of the work of drawing a screen happens in
DartNative's own code, which a fix leaves compiled. If a fix needs a long
calculation, keep the part you change small. Your next store release compiles
the fixed code in, and it runs at full speed again.

**On neither can a fix bring** a new picture or font, the native code of a
plugin, or another version of DartNative. Those need a store release. Before
it sends a fix, `dn patch` lists the files and plugins that changed since the
release.

**Your app's extensions on iPhone** can run a fix too. Give the app and its
[share extension](share_extension.md) or
[notification service extension](push_notifications.md) the same App Group. The
extension then runs a fix once your app has started with it. While it does, the
extension of a large app needs a few megabytes more memory.

## What keeps it safe

- **Made for one release.** A fix only goes to the release it was made for.
- **Checked on the phone.** A download that is damaged or incomplete is not
  used.
- **Never in the middle of use.** The app changes only at a full start.
- **It undoes itself.** When the app does not get through its start with a
  fix, the next start puts that fix aside. On Android it runs the store
  version; on an iPhone the last fix that worked, or else the store version.
  On an iPhone, a fix whose own code breaks a screen while it is drawn is put
  aside too, and an extension that doesn't get through two starts in a row with
  a fix goes back to the store version.
- **You can take it back.** `dn withdraw ios 2` takes fix 2 down. Phones that
  have it remove it at their next start, and the start after that runs the
  newest fix you have not withdrawn, or the store version.
