# Testing

`dn test` runs your tests on your computer, with no device. Plain Dart logic
is tested with `package:test` as in any Dart project. Screens are tested with
`package:dartnative/testing.dart`: the framework builds your widgets as it
does in the app, and the test taps them, types into them, moves time on and
checks what they show.

## Setup

Add `test` to your dev dependencies:

```yaml
dev_dependencies:
  test: ^1.25.0
```

Tests live in `test/`, in files ending in `_test.dart`. Run them all with
`dn test`, or one file with `dn test test/home_test.dart`.

## A widget test

```dart
import 'package:dartnative/dartnative.dart';
import 'package:dartnative/testing.dart';
import 'package:test/test.dart';

import 'package:my_app/home.dart';

void main() {
  test('tapping Open pushes the detail page', () {
    return WidgetTester.run((tester) async {
      await tester.pumpWidget(const App(home: Home()));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(Detail).evaluate(), hasLength(1));
      expect(find.text('Home').evaluate(), isEmpty);
    });
  });
}
```

`WidgetTester.run` gives the test a tester on a phone-sized screen, then
takes down everything the test built, so each `State` is disposed. It takes
the screen's `size`, its safe area (`padding`), the system `textScaleFactor`
and the system appearance (`dark`).

## Building and time

- `pumpWidget(widget)` makes `widget` the app, as `runApp` does. A second
  call puts the new widget in its place, and a widget of the same type keeps
  its state.
- `pump()` builds what changed. `pump(duration)` also moves time on, one
  frame at a time.
- `pumpAndSettle()` pumps frames until no animation runs and nothing is due,
  and returns how many pumps it took.

A build that throws fails the test at the pump that ran it, as in Flutter.

Time in a test belongs to the tester. A `Timer`, a `Future.delayed` and an
animation move only when the tester pumps, so a test of a five-second timeout
runs at once:

```dart
await tester.pump(const Duration(seconds: 5));
expect(find.text('Timed out').evaluate(), hasLength(1));
```

## Acting

- `tap(finder)` taps a button, a gesture detector, a list tile, a checkbox, a
  switch or a text field. The widget found takes the tap, or the first widget
  on screen inside it that takes taps, or else the nearest one around it. A
  disabled button lets the tap through to what is around it, as in Flutter,
  and an `IgnorePointer` or an `AbsorbPointer` keeps the tap from it.
- `longPress(finder)` long-presses.
- `enterText(finder, text)` gives a text field the focus and replaces its
  text: its controller and `onChanged` get it. A field that is not enabled
  throws.
- `testTextInput.receiveAction(TextInputAction.done)` presses the keyboard's
  action key in the focused field (one the test typed in or tapped, or one
  with `autofocus`), and its `onSubmitted` gets the text it holds.
- `pageBack()` presses Back: an open sheet or dialog closes, or else the top
  page pops, unless a `PopScope` refuses.

Each action builds what it changed. Pump to let animations and pushed pages
finish.

## Finding

`find` makes the finders: `find.text`, `find.textContaining`, `find.byType`,
`find.byKey`, `find.byIcon`, `find.byWidget`, `find.byWidgetPredicate`,
`find.widgetWithText`, `find.descendant` and `find.ancestor`. A finder's
`first`, `last` and `at(index)` pick one of what a finder finds.
`find.text` also finds a text field by its text, and an empty one by its
hint. A finder's `evaluate()` lists what it found now, so `package:test`
matchers check it:

```dart
expect(find.text('Saved').evaluate(), hasLength(1));
expect(find.byType(ErrorBanner).evaluate(), isEmpty);
```

The tester reads what a finder found: `tester.widget<Text>(finder)`,
`tester.state<CounterState>(finder)`, and `tester.element(finder)`, its
`BuildContext`.

Finders look at what is on screen: a page covered by the page pushed over
it, the pages under the top one in a `Navigator`, the children an
`IndexedStack` does not show, a closed drawer, and an `Offstage` or
invisible `Visibility` subtree are left out. Pass `skipOffstage: false` to
include them. Sheets and dialogs cover nothing. The pages of a `PageView` or
a `TabBarView` are all found, the ones beside the page in view too.

A button's label and a bar's title are drawn by the platform, and are still
found: `find.text('Save')` finds the button, a tap there presses it,
`tester.widget(find.text('Save'))` is its label, and the button is around
it for `find.ancestor` and `find.widgetWithText`.

## What a test does not have

Nothing is laid out in a test, so widgets have no size or position, and a
tap goes to a widget rather than to a point on the screen. Drags and
scrolls are not made. What the platform draws on its own is out of the
tester's reach: the items of a tab bar, a bottom navigation bar and a
segmented control, alerts, and snack bars. Plugins do not run in a test:
keep a plugin's calls behind an interface of your own and give the test
one that answers.

## Coming from Flutter

`flutter_test` is not part of DartNative. A Flutter widget test ports in
three steps:

1. Import `package:dartnative/testing.dart` and `package:test/test.dart`
   instead of `package:flutter_test/flutter_test.dart`.
2. Write `testWidgets(name, (tester) async { ... })` as
   `test(name, () => WidgetTester.run((tester) async { ... }))`.
3. Check finders with `package:test` matchers: `findsOneWidget` is
   `hasLength(1)` on `evaluate()`, `findsNothing` is `isEmpty`, and
   `findsNWidgets(n)` is `hasLength(n)`.
