# Widget Reference

DartNative ships a widget set designed to be source-compatible with Flutter, under one import: `package:dartnative/dartnative.dart`.

This reference covers what is available, what isn't, and what to use instead when a Flutter widget has no native equivalent.

As in Flutter, a colour or text style set back to `null` returns the widget to its default look, so `color: selected ? accent : null` works.

---

## Layout

| Widget | Status | Notes |
|---|---|---|
| `Column` | ✅ | `textDirection` sets which side `CrossAxisAlignment.start` and `end` mean for this column only; by default the nearest `Directionality`. As in Flutter, a column keeps within the height its parent offers, and children that overflow start at its top, whatever `mainAxisAlignment`, and draw past its end. Inside a column that does not stretch its children, a `Center`, an aligned `Container` or a `Stack`, a column is as wide as its widest child, as in Flutter; a child that takes the whole width, such as a `Row` or a text field, or `CrossAxisAlignment.stretch`, makes it as wide as the space it is given. A column directly in a `Scaffold` body still takes the whole width `spacing` works as in Flutter: the space between the children, kept when `mainAxisAlignment` spreads the room left over. |
| `Row` | ✅ | `textDirection` sets the order of this row only, for example a phone number kept left to right in a right-to-left screen; by default the nearest `Directionality`. As in Flutter, a child that is not in an `Expanded` or `Flexible` has no width limit: a text wider than the row stays on one line and runs past the row's end. Put it in an `Expanded` or `Flexible` to wrap it or end it with an ellipsis. A row keeps within the width its parent offers, and children that overflow start at its start, whatever `mainAxisAlignment`, and draw past its end. With `CrossAxisAlignment.stretch` every child is as tall as the row, even one with a height of its own, as in Flutter; inside an `IntrinsicHeight` the row is as tall as its tallest child. A child wrapped in a `Padding` keeps its own height. A row inside another row, outside an `Expanded`, is as wide as its content, as in Flutter `spacing` works as in Flutter: the space between the children; `Expanded` children share what is left after it. |
| `Flex` | ✅ | `textDirection` as on `Row` and `Column` |
| `Expanded` | ✅ | Takes its share of the free space whatever its content, as in Flutter: two `Expanded` children with `flex: 1` are the same width |
| `Flexible` | ✅ | As in Flutter, the child gets at most its share of the free space and a smaller child keeps its own size (`fit: FlexFit.loose`, the default); `FlexFit.tight` fills the share like `Expanded` |
| `Spacer` | ✅ | |
| `Stack` | ✅ | As in Flutter, a `Positioned` child that reaches past the `Stack` makes it clip: everything past its edges is cut. A child that is not positioned never makes it clip. `clipBehavior: Clip.none` lets every child draw outside, as a badge at `top: -8` needs. A child with a key keeps its state when the children are reordered, added or removed, as in Flutter. A `Stack` whose children are all positioned takes the biggest size its parent allows, as in Flutter. A `Container` with an `alignment` and no width, sizing the `Stack`, makes it as wide as its parent allows, as in Flutter, also inside a `ClipRRect` |
| `Positioned` | ✅ | A child of the `Stack` or what a child's `build` returns, also inside a `Visibility`, as in Flutter. Its child is as wide as `left` and `right` leave it, or as `width` says; with only one of them it is as wide as its content. The same holds for `top`, `bottom` and `height`, as in Flutter. `Positioned.directional(textDirection:, start:, end:, …)` places by start and end in the direction you give; `Positioned.fromRect` and `Positioned.fromRelativeRect` (with `RelativeRect`) as in Flutter |
| `PositionedDirectional` | ✅ | A `Positioned` by `start` and `end` instead of left and right, as in Flutter: they follow the nearest `Directionality`, or the app's direction, so a badge at `end: 8` sits on the right in left-to-right text and on the left in right-to-left text, and moves when the direction changes |
| `Padding` | ✅ | Passes the height it is given on to its child, as in Flutter: under a `SafeArea` or a `Scaffold` body, a `Column` inside it with an `Expanded` fills the screen. |
| `Container` | ✅ | `width: double.infinity`, `height: double.infinity` and `constraints: BoxConstraints.expand()` take the whole of that side of the space the parent gives, as `SizedBox` does. `transform` and `transformAlignment` transform the whole box, as in Flutter. A `Container` with only a child is no box of its own, as in Flutter: a child that a transform moves out of it still takes taps where it is drawn. `clipBehavior` as in Flutter: by default nothing is clipped, so a rounded or circular decoration shapes the fill, border and shadow and a child that reaches the corners keeps its own; `Clip.antiAlias` (or `hardEdge`) cuts the child to the decoration's shape, and the shadow still shows |
| `SizedBox` | ✅ | `double.infinity` takes the whole of that side of the space the parent gives, as in Flutter: `SizedBox(width: double.infinity)` spans a column, and `SizedBox.expand()` or `SizedBox.fromSize(size: Size.infinite)` fill both sides. As a child of a `Stack` that is not `Positioned`, it makes the `Stack` fill that side of its space too. In a `Wrap`, `width: double.infinity` makes the box as wide as the `Wrap`, on a line of its own. In a `Row` or `Column`, along its direction, where Flutter reports an error, the box takes the space the other children leave; in a scroll view, along the scrolling direction, it keeps its child's size. As in Flutter, a parent that sets its children's width, such as a `Column` that stretches its children, a vertical `ListView` or a box with a width, gives that width to a `SizedBox`, `Container` or `Image` whatever width of its own it has, and a `Row` that stretches its children or a horizontal `ListView` gives its height the same way. Inside an `IntrinsicWidth`, a column that stretches its children is as wide as its widest child, and every child as wide as the column, as in Flutter |
| `ConstrainedBox` | ✅ | Lays its child out within the limits, as in Flutter, and is laid out as `Container(constraints:)`. A size the parent sets, such as a grid cell, an `Expanded`, or the width of a stretched column or a list, takes precedence over the limits, as in Flutter. A minimum height reaches the child, which fills the box. |
| `DecoratedBox` | ✅ | Paints its decoration behind its child, or over it with `position: DecorationPosition.foreground`, where touches still reach the child. It takes its child's size: no padding, not even for a border, and nothing is clipped, so the child keeps its own corners. It paints what a `Container`'s decoration paints: a colour or a linear gradient (a radial gradient shows its first colour), each corner with its own radius, a circle (a capsule on a box that is not square), a border, each side with its own colour and width, and every shadow |
| `Align` / `Center` | ✅ | Any alignment from -1 to 1 on each axis: `Alignment(0.5, 0)` puts the child three quarters of the way to the right, and an animated alignment moves smoothly. `widthFactor` and `heightFactor` size the box as a multiple of its child, unless the room it is given is fixed (an `Expanded` share, a sized parent), which it then fills. Along a `Row`'s or a `Column`'s main axis an `Align` is as long as its child, as in Flutter: a `Column` holding a `Center` puts the centred text at the top, not in the middle of the screen. A factor on an axis where the child fills all the room it is given (a `ListView`, `SizedBox.expand()`) leaves the box filling that axis. A `Center` takes all the room it is given, so in a `Stack`, behind a `Padding` too, it fills the `Stack` and centres its child |
| `SafeArea` | ✅ | `minimum` works as in Flutter: each side is padded by the larger of the screen's inset and the minimum, so content keeps a margin on a phone without a notch too. Inside a `Column`, a `SafeArea` takes the room left over; wrap it in a `SizedBox` or put it last. |
| `Divider` / `VerticalDivider` | ✅ | On iPhone the table separator: one pixel in the separator grey. |
| `AspectRatio` | ✅ | In a `Center` or an `Align`, also through a `Padding`, the box is the largest with its ratio that fits, placed by the alignment, as in Flutter |
| `Opacity` | ✅ | A child at opacity 0 still takes taps, as in Flutter |
| `Visibility` | ✅ | Default flags match Flutter (hidden child is replaced and its state disposed). The full `maintain*` set is supported. With `maintainState: true` the child stays mounted and is hidden natively. Pair it with `maintainSize` to keep its layout slot. A hidden child takes no taps, unless `maintainInteractivity` is set |
| `Offstage` | ⚠️ | The offstage child is unmounted (state lost), while Flutter keeps it mounted at zero size. For state-preserving show/hide, use `IndexedStack` |
| `ClipRRect` | ✅ | Takes the size of what it clips, as in Flutter: in a `Row` or a `Column` it is as long as its child, and in a sized box or an `Expanded` its child fills it. In a `Column`, a picture inside keeps its proportions. Each corner takes its own radius, as in Flutter |
| `ClipRSuperellipse` | ✅ | iOS squircle clip: wraps child in `ShapeDecoration(shape: RoundedSuperellipseBorder(...))` |
| `ClipOval` | ✅ | Circle clip via `BoxDecoration(shape: BoxShape.circle)` |
| `ClipRect` | ✅ | As large as its child, or as the room it is given when that is fixed (an `Expanded` share, a sized parent), and clips what reaches past its edges. `clipBehavior: Clip.none` draws the child unclipped |
| `Wrap` | ✅ | flex-wrap. `alignment`, `runAlignment`, `spacing`, `runSpacing` and `crossAxisAlignment` work as in Flutter: runs that overflow start at the wrap's start, a child is at most the wrap's width, and what overflows a wrap in a box of fixed size draws past it |
| `FractionallySizedBox` | ✅ | Sizes its child to a fraction of the space around it, placed by `alignment`. Where that space is not fixed (a `Column` that does not stretch, a `Center`), the box itself is the fraction |
| `IntrinsicWidth` / `IntrinsicHeight` | ✅ | Sizes the child to its own width or height: a `Column` of buttons as wide as the widest, a `Row` as tall as its tallest child |
| `FittedBox` | ✅ | Lays the child out at its natural size, then scales it into the box per `fit` (every `BoxFit`) and places it by `alignment`; `clipBehavior` cuts what reaches past the box |
| `ColoredBox` | ✅ | Prefer over `Container(color:…)` for simple fills |
| `IgnorePointer` | ✅ | Blocks hit testing for the subtree. Decided when a pointer goes down: a drag already in progress keeps flowing when `ignoring` flips mid-gesture |
| `AbsorbPointer` | ✅ | Touches in its box reach neither its child nor what is behind it; widgets around it, such as an outer `GestureDetector` or a scroll view, still get them. Decided when a pointer goes down |
| `IndexedStack` | ✅ | One child visible at a time; all children stay mounted (state + scroll position preserved, the tab-switcher pattern). Sizing note: it fills its parent, while Flutter sizes to the largest child. Wrap it in a `SizedBox` when you need an intrinsic size |
| `LayoutBuilder` | ✅ | The builder gets the constraints Flutter gives it: the space left inside the boxes around it, their padding and margins taken off; no limit along a Row's or a Column's main axis outside an `Expanded`, along a scrolling list, nor across a `Wrap`; an `Expanded`'s share and a `GridView` cell, tight; as a `Scaffold`'s body, the screen's width and the height between the bars. After the first frame the constraints are measured on screen, and the builder runs again if they changed, and again after a rotation |
| `Directionality` | ✅ | `Directionality.of(context)` works everywhere: every screen starts from the direction the platform lays the app out in, which is right-to-left only when the app declares a right-to-left language (`CFBundleLocalizations` on iOS, `android:supportsRtl` on Android). Wrap a subtree to override it: its rows, cross-axis alignment, directional padding and alignment and `TextAlign.start` follow it. Horizontal scroll views keep the app's direction. `MediaQueryData.textDirection` carries the same value |
| `EdgeInsetsDirectional` / `AlignmentDirectional` | ✅ | `EdgeInsetsDirectional.fromSTEB` included; `start` and `end` follow the nearest `Directionality`; `AlignmentDirectional` is its own type, as in Flutter, and `AlignmentGeometry.resolve` gives the physical `Alignment` |
| `TextAlign.start` / `TextAlign.end` | ✅ | Follow `Text.textDirection` when given, else the nearest `Directionality`. `Row`, `Column` and `Wrap` mirror on their own under right-to-left |
| Right-to-left chrome | ✅ | The `AppBar` mirrors with the rest of the app: the back arrow, the title, a search field and the actions swap sides, the back chevron points the way back, and `actionsPadding`'s start and end follow the reading direction. The bar's own items are placed by the framework, so this holds on both hosts and on both platforms |
| `Card` | ✅ | Without a `color`, the platform's card: Material's outlined card on Android (the surface colour with a thin edge, no shadow), white with a shadow on iOS. `elevation` left out is that default; a `color` of your own drops the edge. `margin` as in Flutter: 4 all round by default; `EdgeInsets.zero` puts the card's edge on its bounds. `clipBehavior` as in Flutter: nothing is clipped by default; use `Clip.antiAlias` when the content reaches the corners, such as an image at the top. A `RoundedRectangleBorder` shape keeps each corner's radius. |
| `Material` | ⚠️ Deprecated | Port it the DartNative way: a transparent `Material` around an `InkWell` is dropped, since an `InkWell` needs no `Material` around it; one with its own colour keeps it on a `Container` (`Container(color: c, child: InkWell(...))`); a `Material` that is a surface becomes a `Container` whose `BoxDecoration` carries its `color`, `borderRadius`, side (`border`) and elevation (`boxShadow`), with its `clipBehavior`; one that colours a screen becomes `Scaffold(backgroundColor:)`; a card becomes a `Card`. Kept so ported code compiles: a plain box drawn as any DartNative box, with `color` (none given: the platform's page or card colour), `type` (`MaterialType.transparency` is the child alone), `borderRadius` or `shape` (its side painted over the content), `elevation` and `shadowColor`, `clipBehavior` and `textStyle` |
| `Ink` | ⚠️ Deprecated | Port it as a `Container` with the same fields (`color` or `decoration`, `width`, `height`, `padding`, `child`): an `InkWell` shows its press feedback over a `Container`'s colour. Kept so ported code compiles, as that `Container`. `Ink.image` is not offered: an `Image` as the `InkWell`'s child (on iPhone the press highlight sits behind an opaque image) |
| `ListTile` | ✅ | Leading / title / subtitle / trailing row. On Android the title and subtitle wear Material's list item type and colours unless you style them. On Android the tile is at least 56 dp tall, 72 with a subtitle, with its content centred and 8 dp above and below the text, as in Flutter. On iPhone the subtitle is 15 pt in the secondary style, the text colour at half opacity, and the row is the 70 pt row of a plain list, 15 pt above and below the two lines. `onTap` and `onLongPress` make the row answer a press as the platform's own list rows do: the grey highlight of a table row on iPhone, the ripple of a Material list item on Android. `enabled: false` ignores them and dims the row, as in Flutter. |
| `Table` | ✅ | Column-sized grid layout |
| `BackdropFilter` | ✅ | Native backdrop blur (Gaussian). On iPhone the blur is made from what is behind the widget when it appears, when its size changes and when the blur changes; what moves behind it later is not blurred again. On Android it follows what is behind it as it moves. |
| `ImageFiltered` | ✅ | Blurs the child's own content (Gaussian) |
| `ColorFiltered` | ✅ | Draws a `ColorFilter` on the images below it, natively: `ColorFilter.mode(color, blendMode)` with every `BlendMode`, and `ColorFilter.matrix` (20 values, as Flutter's), so `ColorFilter.mode(Colors.grey, BlendMode.saturation)` shows a photo in greys. It reaches every `Image` below it, whatever holds it; text, boxes and other widgets are drawn as they are. The filter covers the image's own box: Flutter's covers its whole layer, so a filter that colours transparent pixels there (saturation with a grey) spreads past the image unless a clip holds it. An image's own `color` is drawn first; where one `ColorFiltered` is inside another, the nearest applies. `Image(color:, colorBlendMode:)` blends the image's colour by any `BlendMode` (by default `srcIn`, the image's shape in the colour), on every `Image` constructor |
| `ShaderMask` | ✅ | Shows the child through a `LinearGradient`, `RadialGradient` or `SweepGradient` (`createShader(bounds)`): `BlendMode.dstIn` keeps it where the gradient is opaque, `BlendMode.dstOut` where it is transparent, and the default `BlendMode.modulate` with white colours works as `dstIn`. The system draws the mask, so a child that moves inside it, such as a scrolling title, is not redrawn. The child shows only inside the mask's box |
| `SnackBar` | ✅ | Shown via `ScaffoldMessenger.of(context).showSnackBar`; `content`, `backgroundColor`, `duration`, and `action: SnackBarAction(label:, onPressed:)` |
| `RepaintBoundary` | ✅ | Captures a widget as an image, as in Flutter: give it a `GlobalKey`, then `(key.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage(pixelRatio: 3)`, and `image.toByteData(format: ui.ImageByteFormat.png)` for a PNG, or `image.toJpeg(quality: 90)` for a JPEG at a quality from 0 to 100 (DartNative's own: Flutter has no JPEG there; transparent pixels come out white). Both files are encoded by the platform's own encoder, off the UI thread; on iPhone the PNG favours speed over size, so use the JPEG for a small file. `ui.Image` and `ui.ImageByteFormat` come from `import 'package:dartnative/canvas.dart' as ui;`, where Flutter code imports `dart:ui`. The image is the widget as the platform draws it, all of it, also the parts scrolled out of sight. A video, a map or a camera preview inside it is left out, as Flutter leaves out a platform view, and on Android so is a `BackdropFilter` blur. It adds no view and does not change the layout |

---

## Measuring Widgets

| API | Status | Notes |
|---|---|---|
| `context.mounted` | ✅ | False once the widget has left the tree and its `State` has been disposed. Check it after an `await` before using the context again, the same as in Flutter |
| `GlobalKey.currentContext` | ✅ | Resolves to the mounted element for that key |
| `findRenderObject()` | ✅ | Returns the `RenderBox` of the first native view the widget draws into, as in Flutter, so it works on the context of a `StatelessWidget` or a `StatefulWidget` as well as on a `Container` or a `Text`. Null before the widget is on screen |
| `context.size` | ✅ | The size of that view, as in Flutter |
| `RenderBox.size` | ✅ | The native view's size, in logical pixels |
| `RenderBox.localToGlobal` | ✅ | Converts to screen coordinates. Use it whenever the answer has to be the truth rather than a calculation. A bar that follows the keyboard, for example, does not sit where inset arithmetic says. With `ancestor:`, in the coordinates of a box the view is inside, as in Flutter |
| `RenderBox.globalToLocal` | ✅ | Converts screen coordinates to the view's, as in Flutter, `ancestor:` included |
| `findAncestorStateOfType` | ✅ | The `State` of the nearest ancestor of that type, as in Flutter; `findRootAncestorStateOfType` returns the furthest. The lookups go up the screen the widget is on, then on above the app's navigator, as in Flutter: from a pushed screen, a sheet or a dialog they reach the widgets above `App`, not the ones around the app's first screen. For the `Navigator`, use `Navigator.of(context)`, and for a `Scaffold`'s drawer, `Scaffold.of(context)` |
| `findAncestorWidgetOfExactType` | ✅ | The nearest ancestor widget of exactly that type, as in Flutter |
| `findAncestorRenderObjectOfType` | ✅ | The nearest ancestor's render object of that type, as in Flutter: a `RepaintBoundary`'s, or the `RenderBox` of a view the widget is inside |
| `visitAncestorElements` | ✅ | Visits each ancestor, from the parent up, until the visitor returns `false`, as in Flutter |

---

## Text & Input

| Widget | Status | Notes |
|---|---|---|
| `Text` | ✅ | `UILabel`. A `Text` with no colour takes the platform's default text colour: the label colour on iOS; on Android the colour a `TextView` with no style has, the theme's secondary text colour. A `ListTile` title and the bar title use the primary text colour, as Material's styles do. Under a screen with a forced `Scaffold.brightness`, or in a sheet or dialog opened over it, it is the primary colour of that brightness. `textWidthBasis` works as in Flutter: a text that wraps takes the whole width it is given; `TextWidthBasis.longestLine` makes it as wide as its longest line, for a chat bubble. A text taller than its box, such as an `Expanded` body holding more text than fits, is drawn from the top, wrapped, and cut at the box's edge, as in Flutter. On iOS a text with `TextOverflow.visible` is cut at its box too, where Flutter draws past it. `Text.rich(TextSpan(...))` shows styled spans, as a `RichText` does; its `style` applies under the spans' own styles. In a native title or label (an app bar title, a tab, a button), a `Text.rich` shows its plain text. |
| `RichText` / `TextSpan` | ✅ | `NSMutableAttributedString`: per-span font, color, weight, italic, underline, strikethrough. `const TextSpan(...)` works as in Flutter. `TextSpan.recognizer: TapGestureRecognizer` supported for tappable spans; dispose the recognizer in your `State.dispose`, as in Flutter. `textWidthBasis` as on `Text`. `maxLines` and `overflow: TextOverflow.ellipsis` work on both platforms. `WidgetSpan` puts an `Icon` or an `Image` in a line of text, placed by its `alignment` as in Flutter. Any other widget is left out: put it beside the text in a `Row` or a `Wrap`. |
| `TextField` | ✅ | `UITextField` / `UITextView`. `style.letterSpacing` spaces the field's text the way it spaces a `Text`, on both platforms. `keyboardType` opens the keyboard each `TextInputType` opens in Flutter: `TextInputType.number` is the digits-only pad, `TextInputType.numberWithOptions(decimal: true)` adds the decimal separator key, the one of the user's region (a comma in much of Europe), and `signed: true` allows a minus sign (on iPhone the numbers and punctuation keyboard, since the number pads have no minus key). `autofillHints` (the `AutofillHints` strings), `AutofillGroup` and `TextInput.finishAutofillContext()` work as in Flutter: the one-time code from Messages above the keyboard, the password manager's entries and its offer to save. A field without `autofillHints` still takes part, as in Flutter: a field with `obscureText` is a password field to the password manager. On Android, `labelText` is Material's floating label: it sits in the field and moves up onto the box's edge when the field is focused. `labelText`, `helperText`, an `OutlineInputBorder` or `filled` give the field Material's box; a field with only `hintText` is Android's plain field, whose hint stays in place and clears as the user types, the kind a chat screen uses. If `InputDecoration.contentPadding` is omitted, the field uses the platform's own inset: on iOS none for a bare field (the rounded field insets its text itself), and 16 beside and above and below the text, in a box at least 56 tall, for a field that draws a box you gave it (an `OutlineInputBorder` with your own side, or `filled`), whose height then follows your `contentPadding` when you set one; on Android the plain field's 4dp beside and 10dp above and below the text, or Material's 16dp for a Material field (override explicitly to customize). `inputFormatters` run on every edit before the keystroke is drawn, caret included: `FilteringTextInputFormatter` (`digitsOnly`, `allow`, `deny`), `LengthLimitingTextInputFormatter`, or your own `TextInputFormatter` over `TextEditingValue` / `TextSelection`. `onSubmitted` fires when the user taps the keyboard's action key and receives the field's current text. The key itself is chosen by `textInputAction` (Done, Go, Search, Send, Next). As in Flutter, only single-line fields report a submission: in a multiline field that key inserts a newline. The key then ends the edit as in Flutter: Done (the default for a one-line field when you set no `textInputAction`; Apple's search field on iPhone keeps its Search key), Go, Search and Send close the keyboard and take the focus away, and Next moves to the following text field, on iPhone too. On the last field Next closes the keyboard, as a native form does; in Flutter, Next goes to the next widget that can take the focus, a button included, and from the last one back to the first. If your `onSubmitted` moves the focus itself, your choice wins. **The field owns its box:** `InputDecoration.border` given as an `OutlineInputBorder` (its side's colour and width, one radius), `focusedBorder`, `enabledBorder` and `disabledBorder` by Flutter's precedence, and `filled` with a `fillColor`, are drawn by the native field itself, so a decorated field is one native view: the keyboard reveals the whole box, and the focused outline follows focus. An `UnderlineInputBorder` and no border leave the platform's own look; `InputBorder.none` draws no line. A box an app draws around a field is not the field, and the keyboard keeps only the field visible, as a native Android field does. On Android, a decoration with `labelText`, `helperText`, an `OutlineInputBorder` or `filled` is drawn by Material's own text field: the label floats onto the edge when the field takes focus, the helper line sits below, and the outlined or filled box has Material's colours and its 56dp height; your own border sides, corner radius or `fillColor` still apply, and `hintText` is the placeholder. `filled` alone is Material's filled box, with its line along the bottom and the label inside; with an `OutlineInputBorder` the outline goes all around the fill, and with `InputBorder.none`, or an outline whose side is `BorderSide.none`, the fill has no line. A field with none of those is Android's plain field with its underline; `InputBorder.none` removes it. **Helper and error lines:** `helperText`, and `errorText` in its place, show under the field in the platform's own style: on iPhone a footnote, grey for the helper and red for the error; on Android Material's line, also under a plain field, and a Material field shows Material's error icon at the end of its box when no other icon is there. `helperStyle` and `errorStyle` set their colour, and `helperMaxLines` and `errorMaxLines` let them wrap; by default each is one line ending with an ellipsis, as in Flutter. The space they take moves the widgets below, as in Flutter. While an error shows, the box takes `errorBorder` (`focusedErrorBorder` while focused), or its own border in the error colour; on iPhone the rounded field's outline takes your `errorBorder`'s colour, or the error colour. On iOS `labelText` is not drawn as a floating label. On iPhone a field whose `OutlineInputBorder` keeps its default side is the platform's own rounded field, 34 pt with its grey bezel, and with several lines (`maxLines` other than 1) the box the system draws round those, the text 6 pt beside it and 4 pt above and below; a field whose `style` names no size has the system's body text, 17 pt, on one line and on several; `labelText` stands in for a missing `hintText` there; a bare field is the text line alone, with no inset. **Search fields:** a single-line field whose `prefixIcon` is the search icon (`MaterialIcons.search` or `CupertinoIcons.search`) is the platform's own search field. On iPhone it is Apple's search field, as tall as the one in a search bar, with its clear button while the user types; Apple draws its box and places its text there, so the decoration's border, fill and `contentPadding` do not apply. A search icon that takes a tap when the field first appears (`onPrefixIconTap`, or an `IconButton`'s `onPressed`) keeps the field a text field with that icon, since Apple's magnifier takes no taps; a tap the icon gains later does not change the field. On Android a field with a label, a border or a fill shows the icon in Material's own place at the start of the box; set `prefixIconPadding` to place it yourself. `prefixIconSize` defaults to the platform's size. `clearButtonMode` adds a clear button (on Android Material's own round ✕ at the end of the box), and `clearIconColor` tints it. A field with a `suffixIcon` too shows both, the clear button just before the icon, so the icon stays in place while the clear button comes and goes. `suffixIconMode` says when the icon shows, as `suffixMode` does on Flutter's `CupertinoTextField`: `OverlayVisibilityMode.always` (the default), `editing`, `notEditing` or `never`; `notEditing` gives the icon's place to the clear button while the user types. **Icons:** `TextField.prefixIcon` and `suffixIcon` take an icon, drawn as the field's own icon; `onPrefixIconTap` and `onSuffixIconTap` make it tappable, for example a show and hide password button that flips `obscureText`. Code written for Flutter works too: an `Icon`, or an `IconButton` whose icon is an `Icon`, in `InputDecoration.prefixIcon` or `suffixIcon` becomes the same native icon, and the button's `onPressed` runs when it is tapped. Other widgets there are not drawn. **`onTapOutside`** is called when a touch starts outside the focused field and its helper or error line, as in Flutter, on a button, on another field or on a list as it starts to scroll; `(_) => FocusManager.instance.primaryFocus?.unfocus()` closes the keyboard. A tap on another field then moves the focus without the keyboard closing and opening again. **A page of text:** `TextField(expands: true, maxLines: null)` is as tall as the height its parent gives it, as in Flutter: as a Scaffold's `body`, in an `Expanded`, or in a box with a height. A text longer than the field scrolls inside it, before it has the focus as well, so a note-style editor is that one widget. `maxLines` works as in Flutter too: a number is the most rows the field shows before it scrolls, and `null` sets no limit, so the field grows with its text. For each line, the box keeps slightly more room than the font needs, so that the last line is never cut off: on Android a field of five lines is about 3 dp taller than the same field in a native Android app. To set the line height yourself, give `style` a `height`. A field that scrolls also keeps clear of the keyboard by itself, on both platforms: tap a line and that line stays in view as the keyboard opens, the page around it stays where it is, and the text scrolls up to its last line above the keyboard. One that runs to the bottom edge of the screen scrolls its text under the home indicator (the navigation bar on Android) and rests its last line above it, with no bottom padding added for it. `counterText` and `buildCounter` are accepted and change nothing, since DartNative draws no character counter; `labelStyle` is accepted and the label keeps the platform's style. |
| `TextEditingController` | ✅ | `text`, `value`, `selection`, `clear()`. Typing updates the controller before `onChanged`; a selection the user makes, or a caret they move, updates `selection` and tells the listeners, without calling `onChanged`. Setting `selection` or `value` moves the caret, setting `text` keeps it where the field has it. Focusing the field from code keeps a selection the controller already has, as in Flutter |
| `Form` / `FormField` / `TextFormField` | ✅ | As in Flutter: `Form` with a `GlobalKey<FormState>` or `Form.of(context)`, `validate()`, `validateGranularly()`, `save()`, `reset()`, `autovalidateMode` (every `AutovalidateMode`), `onChanged`, and `canPop` / `onPopInvokedWithResult`. `TextFormField` takes the `TextField` parameters plus `initialValue`, `validator`, `onSaved`, `onFieldSubmitted`, `autovalidateMode` and `forceErrorText`, and shows the validator's message as the decoration's `errorText`. `FormField<T>` builds any other kind of field from its `FormFieldState`. `errorBuilder` and `restorationId` are not available. |

> **Font size units.** dartnative renders text using real native APIs, so `TextStyle.fontSize` follows each platform's conventional unit: **UIKit points** on iOS (fixed, does not scale with Dynamic Type) and **SP** on Android (scales with the user's font-size accessibility setting). This is identical to what you get writing native UIKit or Android code directly.
| `TextPainter` | ✅ | Drop-in replacement backed by the platform's text measurement. Call `layout(maxWidth:)`, then read `.size`. As in Flutter, a text that wraps is as wide as the `maxWidth` given (`textWidthBasis: TextWidthBasis.longestLine` keeps the longest line), and `minWidth` is honoured. After `layout`, `computeLineMetrics()`, `getPositionForOffset()` and `getLineBoundary()` work as in Flutter, from the same layout a `Text` of that style and width is drawn with, so the lines break where the `Text` breaks them: use them to split a text into pages before it is shown. Spans are laid out in the root span's style |
| `RenderParagraph` | ✅ | Drop-in replacement. Call `layout(BoxConstraints)`, then read `.size`. No RenderObject tree is required |
| `SelectableText` | ✅ | Covered by `Text(selectable: true)`, which gives long-press to select/copy on BOTH platforms. Plain `Text` stays `UILabel` / `TextView`; the flag swaps in a read-only `UITextView` (iOS) / read-only `EditText` (Android), so use plain `Text` when selection isn't needed. Its width is Flutter's `SelectableText`'s: a text that wraps takes the whole width it is given, or its longest line with `textWidthBasis: TextWidthBasis.longestLine`, and the box keeps a 3-point margin for the caret. A dedicated `SelectableText` class is not exported; pass the flag. |
| `ValueListenableBuilder<T>` | ✅ | Full `StatefulWidget`: subscribes via `addListener`, passes typed `value` to builder, cleans up on `dispose`. Drop-in from Flutter. |
| `StreamBuilder<T>` | ✅ | Full `StatefulWidget`: manages `StreamSubscription`, full `ConnectionState` lifecycle (none → waiting → active → done). Drop-in from Flutter. |
| `FutureBuilder<T>` | ✅ | Full `StatefulWidget`. A completion after the builder left the tree, or after its future was replaced, is ignored. Drop-in from Flutter. |

---

## Scrolling

### Drop-in Flutter replacements

All of these are backed by `UIScrollView` with Yoga-managed content. Every child is a live native view, which suits short, bounded lists.

| Widget | Status | Notes |
|---|---|---|
| `ListView` | ✅ | A list of `children` lays out all its items, as in Flutter. With no `padding`, a list keeps its first and last items clear of the status bar and the home indicator (or navigation bar), as Flutter's does: unless the screen's `AppBar`, a bottom bar, a `SafeArea`, an outer list, a sheet or a dialog already keeps them clear. On a `Scaffold` with `extendBody: true` the list runs behind the bottom bar, and its last item rests above the bar, as in Flutter; on iOS 26, when the tab bar minimizes on scroll or has a bottom accessory or a search tab, give the list a bottom padding of its own. Pass `padding: EdgeInsets.zero` to have none. `MediaQuery.padding` itself still reports the whole safe area |
| `ListView.builder` | ✅ | Lazy, as in Flutter: items are built as they near the screen and let go once they are more than `cacheExtent` off it (250 points unless set), on the platform's own list, the one `FastList` uses, so it scrolls smoothly at any `itemCount`. `controller`, `listController`, `physics`, `keyboardDismissBehavior`, `itemExtent`, `padding`, `reverse` and `scrollDirection` work as in Flutter. An item's `State` ends once it is off screen, unless the item asks to stay: a `State` with `AutomaticKeepAliveClientMixin` (as in Flutter, `wantKeepAlive`, `updateKeepAlive()` and `super.build(context)`), or a `KeepAlive(keepAlive: true)` around it. `addAutomaticKeepAlives: false` turns the mixin off. With `shrinkWrap: true` every item is built, as in Flutter |
| `KeepAlive` / `AutomaticKeepAliveClientMixin` | ✅ | Keep an item of a lazy list built while it is off screen, its `State` included: `ListView.builder`, `.separated`, `GridView.builder`, a lazy `CustomScrollView`, `FastList` and `FastGrid`. `AutomaticKeepAlive` is accepted and shows its child |
| `ListView.separated` | ✅ | A `separatorBuilder` between each two items; lazy like `builder` |
| `SingleChildScrollView` | ✅ | A horizontal one in a `Column` is as tall as its content, as in Flutter, with no `SizedBox` around it. `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag` hides the keyboard when a drag scrolls the view, as on `ListView` and `CustomScrollView`: the system's own on iPhone, the keyboard closing as the drag starts on Android. With the default `manual`, a drag that reaches the keyboard still pulls it down on iPhone. In a `Flexible` it is as long as its content, up to its share of the space, and scrolls beyond it, as in Flutter |
| `RefreshIndicator` | ✅ | Pull to refresh on the vertical scrollable inside it: `onRefresh`, `color`, `backgroundColor`; start a refresh from code with `GlobalKey<RefreshIndicatorState>` and `show()`. `style: RefreshStyle.pullDown` (default): the content follows the finger and a spinner shows in the band the pull opens above it (`UIRefreshControl` on iOS, a Material spinner on Android), turning once the pull passes the threshold; `color` is the spinner's colour and `backgroundColor` the band's, and left out the spinner is drawn for the screen's brightness. For content that runs under a header (a feed's tabs, the status bar), `edgeOffset` keeps the spinner in the band below it, never over the content, `displacement` is how far below that edge the content rests while the refresh runs, and `triggerDistance` how far the band opens before letting go refreshes. In this style the spinner is the platform's own, recoloured with `color`; give a `builder` and the platform's spinner stays hidden while the content still follows the finger: the builder gets the pull (phase, the band's height as `distance`, progress), through the refresh and the way back so what it draws follows the content, and draws in the band, a `PullDownIndicator` restyled or with a `child` of your own in the spinner's place, a logo or an arrow turning with the pull, riding with the content a `gap` above its edge and sliding under the header's edge as the band closes; the builder wraps the whole child, so it may keep the pull's look through the refresh and show the loading anywhere on the page, your `onRefresh` future being the loading state; `RefreshStyle.pullOver` holds the content still and draws the indicator over it: by default a video feed's: a gradient darkens the top of the screen while the pull lasts, and the line, `label` ("Pull down to refresh"), fades in under the top safe area and slides down a little with the pull, playing back when you let go, with a spinner in its place while the refresh runs, a `child` of your own there instead (an animated icon, beside the line while you pull and in its place while the refresh runs), or none with `showSpinner: false`; or give a `builder(context, child, state)` and draw your own from the state's phase, distance and progress, placing a `PullOverIndicator` where you like. `triggerDistance` is the release threshold. Works on `ListView`, `SingleChildScrollView`, `FastList`, a vertical `PageView`, the grids and `CustomScrollView`; the control sits at the top, so a horizontal or reversed scrollable has none |
| `CustomScrollView` | ✅ | Lazy, as in Flutter, when its slivers are `SliverToBoxAdapter`, `SliverList` and `SliverFixedExtentList` with a count, `SliverGrid` with a fixed column count, and `SliverPadding` around them: rows are built as they near the screen, on the platform's own list. With other slivers (`SliverAppBar`, `SliverFillRemaining`, a grid sized by a maximum extent) every sliver is built. With `reverse: true` the first sliver is at the bottom, as in Flutter. `listController` counts items of the first list sliver |
| `SliverList` / `SliverList.builder` | ✅ | |
| `SliverFixedExtentList` | ✅ | `.builder` and `.list`; every item takes `itemExtent` |
| `SliverGrid` | ✅ | `.count` and `.extent` constructors; `.extent` takes as many columns as fit its width; cells come in rows |
| `SliverToBoxAdapter` | ✅ | |
| `SliverPadding` | ✅ | Pads the sliver as a whole, as in Flutter |
| `SliverFillRemaining` | ✅ | Takes what the viewport has left after the slivers before it, as in Flutter. By default (`hasScrollBody: true`) its child is always the size of what shows of it, and the view scrolls on until it fills the screen; with `hasScrollBody: false` a taller child keeps its own height. Inside a `SliverPadding` the padding before it counts, as in Flutter. In a reversed view too, its child sits right against the slivers before it |
| `SliverAppBar` | ✅ | Every named parameter of Flutter's widget is accepted. In a `NestedScrollView` header it collapses natively: `expandedHeight`, `collapsedHeight`, `pinned`, `floating`, `snap`, `bottom`, `toolbarHeight`, the title, leading and actions, `backgroundColor`, and a `FlexibleSpaceBar.background` behind the bar. In a `CustomScrollView` it is a bar at the top of the content; its collapse there and the `FlexibleSpaceBar` title are not available yet |
| `GridView` | ✅ | `.count`, `.extent` and `.builder`. `GridView.builder` is lazy, as in Flutter: cells are built as they near the screen and let go once they are more than `cacheExtent` off it (250 points unless set), on the platform's own grid, the one `FastGrid` uses, so it scrolls smoothly at any `itemCount`; a cell's `State` ends off screen unless the cell asks to stay, as in `ListView.builder`. With no `padding` it keeps clear of the status bar and the home indicator as `ListView` does. With `shrinkWrap: true` or `NeverScrollableScrollPhysics` every cell is built, as in Flutter. `GridView.extent`, or a `SliverGridDelegateWithMaxCrossAxisExtent`, takes as many columns as fit cells no wider than `maxCrossAxisExtent`, so a wider screen or a rotation gets more columns. A cell's content fills the cell, as in Flutter: a `Card` in a cell is as tall as the cell, and a `Container` or `SizedBox` with a height of its own takes the cell's. `showScrollBar: true` shows the scroll indicator, on a horizontal grid too, and a change on a rebuild applies |
| `ScrollController` | ✅ | On `ListView`, `GridView`, `SingleChildScrollView` and `CustomScrollView`: `offset`, `position.pixels` and `position.maxScrollExtent` follow the scroll along the view's axis, and `position.maxScrollExtent` and `position.viewportDimension` are known once the view is laid out, before any scroll, as in Flutter. `jumpTo` and `animateTo` move the view along it, so a horizontal `ListView`, `GridView` or `SingleChildScrollView` reads and moves sideways. `animateTo` returns a future that completes when the scroll ends, as in Flutter, so it can be awaited; the offset follows the view as it moves. The scroll animation is the platform's own: `duration` and `curve` are not used. A rebuild that gives the view another controller, a first one or none is followed. On a reversed list, offset 0 is the list's start, its bottom, as in Flutter: `jumpTo(0)` shows the newest message of a chat. `position.isScrollingNotifier` tells when the view starts and stops scrolling, and `position.userScrollDirection` the way the user scrolls it, as in Flutter. `ScrollController(initialScrollOffset:)` opens the view at that offset, as in Flutter, without calling the controller's listeners; they are called when the offset changes |
| `NotificationListener` | ✅ | Hears the notifications that bubble up from below, as in Flutter: return `true` from `onNotification` to stop one there. `Notification.dispatch(context)` sends your own. `ListView`, `GridView`, `SingleChildScrollView`, `CustomScrollView`, `FastList`, `FastGrid` and `MasonryFastGrid` send Flutter's scroll notifications in Flutter's order: `ScrollStartNotification`, `UserScrollNotification`, `ScrollUpdateNotification`, `ScrollEndNotification`, each with its `metrics` (`pixels`, `maxScrollExtent`, `extentAfter` and the rest) and its `depth`. A drag's notifications carry `dragDetails` with the finger's movement, not its position. A notification goes up its screen, then on above the app's navigator, as in Flutter: a listener above `App` hears the ones sent on pushed screens, sheets and dialogs, and a listener around the first screen does not. `OverscrollNotification`, and scroll notifications from `PageView`, `NestedScrollView` and `TabBarView`, are not sent yet, and a list inside one of those three still reports a `depth` of 0 above it |
| `PageView` | ✅ | `PageView`, `.builder`, `.custom` and `PageController`; each swipe settles on one page on the platform's own paging. `PageController.page` is the page the view rests on before the first swipe. A page is always the whole viewport (`viewportFraction` other than 1 is not supported) |
| `NestedScrollView` | ✅ | Flutter's API: `headerSliverBuilder`, `body`, `floatHeaderSlivers`, `NestedScrollViewState` through a `GlobalKey`, `sliverOverlapAbsorberHandleFor`, `SliverOverlapAbsorber` and `SliverOverlapInjector`. The header (a `SliverAppBar`) sits over the body's top and its height follows the body's scroll natively: it shrinks away as the body scrolls, comes back when the content returns (at once when `floating`), keeps its collapsed height when `pinned`, and `snap` animates it open or shut when a drag ends, moving the content with it. The header always floats over the content; `controller`, `physics` and the other scroll-view knobs are accepted and not honoured yet; only a `SliverAppBar` renders among the header slivers |
| `ReorderableListView` | ✅ | Flutter's API on the platform's own reordering: the list's own drag on iOS, the recycler's touch helper on Android, each with its auto-scroll at the edges. `children` (every item keyed) and `.builder`; `onReorder` in Flutter's index convention. A long press lifts a row by default; with `buildDefaultDragHandles: false` a `ReorderableDragStartListener` starts the drag on Android, and on iOS each row shows the platform's reorder grabber at its trailing edge, which starts the drag. `FastList` offers the same through `onReorder`. VoiceOver and TalkBack offer each row Flutter's move actions: Move up, Move down, Move to the start and Move to the end, named in English as Flutter's defaults are. The row reads as one element, and the buttons, switches and fields in it stay their own. UI tests still find the texts in a row and the views named in it with `Semantics(identifier:)`: on iPhone from iOS 17, and on Android outside a part of the row that takes taps of its own, whose text becomes the row's. Every named parameter of Flutter's widget is accepted, so Flutter code compiles unchanged; not honoured yet: `header`/`footer`, `proxyDecorator`, `onReorderStart`/`End`, `scrollController`, `shrinkWrap`, `cacheExtent` and the other scroll-view knobs, a horizontal list. |

### High-performance native lists

These are DartNative-specific widgets built directly on the platform's own list machinery. The scroll physics, momentum and rubber-banding are UIKit's / `RecyclerView`'s, not a re-implementation. That buys three things that are hard to get elsewhere:

- **Native scrolling feel.** The platform draws only on-screen cells (cell-container recycling), so scrolling stays smooth at any list length, even with heavy cells.
- **Exact index jumps.** `jumpToItem(5000)` lands precisely on item 5000 via the platform's own index APIs (`scrollToRow` / `scrollToPosition`), instantly, no pixel-offset guessing. This is notoriously hard to achieve with offset-based scroll controllers.
- **Rows are built as they near the viewport.** The mount builds the rows that fill the first screen, the margin beyond them right after the first frame, and each further row is built as the scroll approaches it, so `itemCount` is a number, not a cost: a list of ten thousand rows launches like one of thirty. Give `itemExtent` when every row has the same height and the list's geometry is exact from the start; otherwise an unbuilt row takes the average of the rows measured so far, as Flutter's estimated extents do.
- **Bounded memory (content windowing).** The list or grid keeps built content only for the visible rows and a window around them: 250 points on each side by default, as Flutter's `cacheExtent`, or `keepAliveCount` rows (cells, in a grid) on each side: **built content is O(visible + the window), independent of `itemCount`**. Rows leaving the window release everything they built (images, animations, native views) while keeping their exact height, so scroll position never moves. Rows re-entering rebuild *before* they reach the screen, so there's no visible seam. Give rows an `Image.placeholder` (e.g. `Shimmer`) to cover deep scroll-back reloads.

| Widget | Status | iOS | Android |
|---|---|---|---|
| `FastList` | ✅ | `UICollectionView` with cell recycling | `RecyclerView` |
| `FastGrid` | ✅ | `UICollectionView` with cell recycling | `RecyclerView` |
| `MasonryFastGrid` | ✅ | Staggered Pinterest-style grid; heights from `itemHeightBuilder`. `UICollectionView` with a custom staggered layout | `RecyclerView` (`StaggeredGridLayoutManager`) |

**Paging.** `FastList(pagingEnabled: true)` makes every swipe settle on exactly one item: a full-screen video feed, an onboarding carousel (`scrollDirection: Axis.horizontal`). The paging is the platform's own, so the feel is native and a fling moves one page. Each item is laid out at the list's own size, so a page is always one viewport. `PageView` is this with Flutter's names; use the `FastList` form when the feed also needs `keepAliveCount`, `onVisibleRange` or `stableItems`.

**When to use `FastList` vs `ListView.builder`:**

Both run on the platform's list (`UICollectionView` on iOS, `RecyclerView` on Android), which **recycles cell containers** so only on-screen cells are *drawn* and laid out. That gives smooth scrolling at any length, even when rows change height as they load, and instant index-based jumps. Rows are built as they near the viewport, so the mount costs the same at any `itemCount`, and the rows more than 250 points off screen are let go, so content memory is bounded by that window, not by the rows the user has scrolled past. Keep Flutter code on `ListView.builder` as it is; reach for `FastList` for what only it has: `keepAliveCount` (the window in rows), `recycleItems`, paging, `onVisibleRange`, `onReorder`. Paginate when the data comes from a server, for the data's sake rather than the list's: grow `itemCount` from the `onScroll` callback as the user nears the end.

**Reusing rows.** Add `recycleItems: true` and the rows the window lets go are reused for the rows that scroll in, the way UIKit's lists and `RecyclerView` reuse their cells: a released row's widgets and native views are kept and updated with the next item's `itemBuilder` output instead of being torn down and built again. A row's native views are the expensive part of a list (a card is a few dozen of them), so a long fling then costs a few property updates per row. Keep the window small when rows are reused, a few rows on each side (`keepAliveCount: 4`): the rows outside it are what the list reuses, so a large window leaves a fling building fresh rows until it has gone past it. Rows must have the same shape for the reuse to be in place; an item of another widget type, or with another `key`, is built from scratch as usual. A reused row keeps its cell-local `State` across items, as a recycled cell does on the platform: a `StatefulWidget` in the row sees the new item in `didUpdateWidget` and resets what belonged to the old one there (an expanded state, a swipe offset), or keeps that state in the model. A row that holds no state (no `StatefulWidget`, scroll view, list, text field or tab strip inside it) is reused even without `recycleItems`: updating it with the next item gives exactly what building that item afresh would.

**The recipe for a long image list:**

```dart
FastList(
  itemCount: photos.length,
  keepAliveCount: 4,                        // bound held content (the OOM killer)
  recycleItems: true,                       // reuse the rows the window lets go
  itemBuilder: (_, i) => Image.network(
    photos[i].url,
    cacheWidth: 300, cacheHeight: 300,      // bound each decoded bitmap
    fit: BoxFit.cover,
  ),
  onScroll: (offset, maxExtent, viewport, dragging) {
    if (maxExtent - offset < 2 * viewport) loadMore(); // bound itemCount
  },
)
```

> ⚠️ Like Flutter's lazy lists beyond `cacheExtent`: a row outside the
> window loses any cell-local `State` (a checkbox, text being
> typed). Keep item state in your model, not in the cell. Tuning: placeholders
> on hard flings → raise `keepAliveCount`; memory too high → lower it or set
> `cacheWidth`/`cacheHeight`.

### FastList properties

FastList mirrors the `ListView.builder` API with the following configuration options:

| Property | Type | Default | Description |
|---|---|---|---|
| `itemCount` | `int` | (required) | Total number of items in the list |
| `itemBuilder` | `Widget Function(BuildContext, int)` | (required) | Called for each visible index; returns a native widget |
| `scrollDirection` | `Axis` | `Axis.vertical` | Scroll axis; `horizontal` lays the children out in a row |
| `reverse` | `bool` | `false` | If `true`, list starts from the bottom |
| `showScrollBar` | `bool` | `false` | Show/hide the scroll indicator along the scroll axis |
| `padding` | `EdgeInsets?` | `null` | Content inset around the list |
| `physics` | `ScrollPhysics?` | `null` | `NeverScrollableScrollPhysics` to disable scrolling; `BouncingScrollPhysics` / `ClampingScrollPhysics` for scroll behaviour |
| `keepAliveCount` | `int?` | `null` | Content windowing in rows: keep built content only for visible rows + this many on each side (memory becomes independent of `itemCount`). `null` uses `cacheExtent` |
| `cacheExtent` | `double?` | `null` | The same window measured in points, as Flutter's `ListView.cacheExtent`: rows within that distance of the screen stay built, rows beyond it are let go; 250 points when neither this nor `keepAliveCount` is set, as in Flutter. Holds the same amount of content whatever a row holds (one card or a row of four). `keepAliveCount` wins when both are set |
| `recycleItems` | `bool` | `false` | Reuse the rows the window lets go for the rows that scroll in: their widgets and native views are updated to the new item instead of rebuilt. A reused row keeps its cell-local `State`, reset it in `didUpdateWidget`. Rows that hold no state are reused either way |
| `itemExtent` | `double?` | `null` | The main-axis size of every row when all rows are the same size, as Flutter's `ListView.itemExtent`: rows not built yet then take exactly that size, so the scroll bar and a jump to a far index are exact. Without it an unbuilt row takes the average of the rows measured so far |
| `onScroll` | `FastScrollCallback?` | `null` | Fires `(offset, maxExtent, viewport, dragging)` on scroll. Use it for load-more, hide-on-scroll and progress |

> **Off-screen cells are reused by the native platform** (`UICollectionView` /
> `RecyclerView`), and the content of the rows around the screen is kept by
> `cacheExtent` (in points, as in Flutter) or `keepAliveCount` (in rows).
> Long-distance navigation is O(1): use
> `FastListController.jumpToItem` /
> `scrollToItem` / `animateToItem` to jump to **any** index instantly,
> regardless of how far it is off-screen. Their `alignment` rests the item
> at the top (`0.0`), the centre (`0.5`) or the bottom (`1.0`) of the list,
> on both platforms, animated or not; an animated scroll to an item far
> away is quick (on iOS the list moves the whole way in a third of a
> second, as the platform's own lists do, showing the rows of a few
> screens on the way; on Android it starts a screen short of the item),
> and it ends on the item even when rows near it change size as they are
> built. For scroll position (load-more,
> hide-on-scroll, progress), use the `onScroll(offset, maxExtent, viewport,
> dragging)` callback rather than a Flutter `ScrollController`.
> `ScrollController` works on every scrollable, horizontal ones included:
> `offset` and `position.pixels`/`maxScrollExtent` update live along the
> scroll axis, and `jumpTo`/`animateTo` drive the native scroll view along
> it. The dedicated Fast controllers add what a
> pixel offset cannot express: jumping to an item by index
> (`jumpToItem`) inside recycled content. Any of these controllers can be
> given or replaced by a rebuild: the new one drives the list from then on
> and the old one lets go. A controller moved to another list in the same
> rebuild stays with that list, as Flutter's `ScrollController` does.

```dart
FastList(
  itemCount: items.length,
  itemBuilder: (context, index) => Text(items[index].title),
  showScrollBar: false,   // hide the scroll indicator
)
```

### FastGrid properties

FastGrid is the grid counterpart, backed by `UICollectionView` (iOS) /
`RecyclerView` (Android). Same build-on-approach and recycle model as `FastList`,
with its own index-based `FastGridController` (`jumpToItem` / `scrollToItem`) and
the same `onScroll` callback. (`MasonryFastGrid` shares the `FastGridController`.)

| Property | Type | Default | Description |
|---|---|---|---|
| `itemCount` | `int` | (required) | Total number of items |
| `itemBuilder` | `Widget Function(BuildContext, int)` | (required) | Called for each visible index |
| `crossAxisCount` | `int` | `2` | Number of columns |
| `maxCrossAxisExtent` | `double?` | `null` | The widest a cell may be: the grid takes as many columns as fit, from its width, as Flutter's `SliverGridDelegateWithMaxCrossAxisExtent`. Wins over `crossAxisCount` |
| `mainAxisSpacing` / `crossAxisSpacing` | `double` | `0.0` | Spacing between items |
| `padding` | `EdgeInsets?` | `null` | Content inset |
| `cacheExtent` | `double?` | `null` | How far beyond the screen, in points, cells stay built: 250 when neither this nor `keepAliveCount` is set, as in Flutter |
| `keepAliveCount` | `int?` | `null` | The same window counted in cells on each side; wins over `cacheExtent` |

Like `FastList`, the native view recycles cell containers for smooth scrolling,
cells are built as they near the viewport (a cell's size comes from the grid's
own configuration, so an unbuilt cell needs nothing and `itemCount` is not a
cost), and both grids keep built content only for a window around the screen,
250 points on each side by default: content memory is O(visible + the window),
independent of `itemCount`. `keepAliveCount` counts **items, not rows**, so
multiply by your column count (a 3-column grid wants ~3× a list's value).
Combine with `Image.cacheWidth`/`cacheHeight` for the full recipe. A cell's
content fills the cell, as in Flutter.

```dart
FastGrid(
  itemCount: photos.length,
  itemBuilder: (context, index) => Image.network(photos[index].url),
  crossAxisCount: 3,
  mainAxisSpacing: 2,
  crossAxisSpacing: 2,
)
```

---

## Navigation & Scaffold

| Widget | Status | Notes |
|---|---|---|
| `Scaffold` | ✅ | The body is laid out as in Flutter: content that does not take the width, such as a `Column` of texts and buttons, sits at the start of the screen, as wide as it is; wrap it in a `Center` to centre it. A list, a `Center`, a `Row` and a `Column` with `crossAxisAlignment: CrossAxisAlignment.stretch` fill the width. With a `floatingActionButton` the body takes the whole width. `backgroundColor` is the route's colour: on iOS 26 a push draws both screens as rounded cards over a backdrop painted with it, so a page colour painted deeper in the body than its root flashes the white default at the corners (a plain colour box at the body's root is read as the page). See [The screen's background belongs on the Scaffold](#the-screens-background-belongs-on-the-scaffold). `brightness` declares the screen's light/dark trait (inherited by the body, bottom bars and keyboards, by the bar's title and items over the screen, by the defaults computed in Dart such as a card's surface or a list item's subtitle, and by a sheet or dialog opened from the screen; `MediaQuery.of(context).platformBrightness` reports it under the scaffold; applies from the first build). Declare it on dark-styled screens: system effects like the iOS 26 scroll-edge fades render in the trait, so a dark-by-colors screen on a light-mode device gets white flashes without it. `bottomAccessory` is an any-widget strip above the bottom bar (iOS 26 tabbed pattern → native `UITabAccessory`, slides inline on minimize; composed elsewhere). See [Bottom accessory](#bottom-accessory-scaffoldbottomaccessory-ios-26). Without a colour the screen is the platform's own page: the system background on iPhone, white in light and black in dark, and the theme's surface on Android. `ios: ScaffoldIOSConfig(scrollEdgeEffectStyle: ScrollEdgeEffectStyle.soft)` sets how the content of the screen's lists and scroll views fades out under its bars on iOS 26 and later. See [How content fades under the bars](#how-content-fades-under-the-bars-scrolledgeeffectstyle). Ignored on Android. |
| `AppBar` | ✅ | `automaticallyImplyLeading` (default `true`) auto-shows back button when screen can pop. `leading`, `title`, and `actions` all accept **arbitrary widgets** (`actions` takes several, and each gets its own glass capsule on iOS 26). See [Custom widgets in AppBar.title and AppBar.actions](#custom-widgets-in-appbartitle-and-appbaractions). Title placement and spacing: [`centerTitle`](#appbarcentertitle) and [`titleSpacing`](#appbartitlespacing); trailing-group padding: [`actionsPadding`](#appbaractionspadding). Each has its own section below. `subtitle` renders a secondary line under the title. `largeTitle` renders a large title under the bar that **collapses natively on scroll** into the bar title (`largeTitleSize` picks the Android M3 variant: medium/large flexible). See [Large title & the see-through bar](#large-title--the-see-through-bar-ios-26). iOS 26 bar surfaces: a **translucent `backgroundColor`** (alpha < 1) = frosted glass (content faintly visible behind); **no `backgroundColor`** = a fully clear bar where content stays visible scrolling beneath, kept legible by the system scroll-edge blur ramp. On Android, **no `backgroundColor`** = the bar takes the screen's colour (`Scaffold.backgroundColor`) and a title and back arrow with no colour of their own turn white or black to stay readable against it. `searchBar` makes the bar region the search pill itself (the `SearchBar` row below). When it is set, `title` is skipped because the pill owns the region. Next to a `largeTitle` on iOS 26 it is the search field under the large title instead, and the title stays. `actionsGlassBackground: false` (iOS 26) removes the glass capsule behind a self-designed action widget (an avatar circle keeps just its circle). On iOS 26, a bar using only plain native features is hosted on the **system navigation bar** and its buttons **morph between screens**. See [Morphing bar buttons](#morphing-bar-buttons-ios-26-appbarios). `ios: AppBarIOSConfig(systemBar:)` selects the host explicitly. On Android the bar is Material's 64dp top app bar with a 22sp regular title; `toolbarHeight` still sets your own. `bottom` places a widget under the toolbar, a `TabBar` normally; it shares the bar's surface and the body starts below it. |
| `BackButton` | ✅ | **Semantic back preset** for `AppBar.leading`. See the details below. `leading` also accepts any other widget (e.g. a `Button`), which replaces the auto back button |
| `BarButtonItem` | ✅ | A bar button for `AppBar.actions` and `AppBar.leading`: text (`title`), SF Symbol (`icon`, iOS), font glyph (`fontIcon`, both platforms) or a widget of your own (`child`); iOS 26 Liquid Glass capsule via default `actionsGlassBackground`. With `menu: [MenuAction(...)]` the tap shows a **native anchored menu** (capsule→UIMenu morph on iOS 26; M3 popup on Android). See [Native menus on a bar action](#native-menus-on-a-bar-action-barbuttonitemmenu) |
| `App` | ✅ | Deprecated aliases: `MaterialApp`, `CupertinoApp`. `builder:` puts a layer above every screen, as Flutter's `builder` (`WidgetsApp.builder`) does: what it lays beside `child`, such as a performance meter or a debug badge, stays in place while screens push and pop. `child` stands for your screens, which show through the layer, and for the app's `Overlay`, whose entries it holds; touches that miss the layer's own widgets reach the screen below, and the layer sees your `theme` and `MediaQuery`. Unlike Flutter, what the builder wraps around `child` (a Theme, padding, a banner in a Column) does not reach the screens: lay your widgets beside it in a `Stack`. Views the platform presents itself (system sheets, alerts, pickers) cover the layer, and so do dialogs and bottom sheets on Android. An `App` inside a pushed screen uses the same stack of screens: the screens opened from it see its theme, and the outer app's theme and observers are back when it closes. |
| `Navigator.push` / `pop` | ✅ | A push closes the keyboard, as in Flutter. |
| `pushAndRemoveUntil` / `pushNamedAndRemoveUntil` / `pushReplacementNamed` / `popAndPushNamed` / `removeRoute` / `removeRouteBelow` / `replace` / `replaceRouteBelow` | ✅ | As in Flutter, on the app's own stack and in a `Navigator` widget. A route removed or replaced completes its `Future` (with null, or the result given to `removeRoute`) and its `PopScope` is not asked; observers hear `didRemove` or `didReplace`. `pushAndRemoveUntil` and `popAndPushNamed` animate as a push, and the screens they remove go once it ends; `removeRoute` and `replace` change the stack at once, with no animation. `pushAndRemoveUntil(route, (r) => false)` leaves the new route as the only one, the first screen included: there is no back button, no swipe back and, on Android, Back leaves the app from it. |
| `PageRoute` | ✅ | Accepts `transition` and `duration` parameters for screens on the app's own stack; the routes of a `Navigator` widget move with the platform's push. `settings:` takes a `RouteSettings` or a plain name. `fullscreenDialog: true` makes a screen of the app's own stack a full-screen dialog, as in Flutter: its `AppBar` shows a close button instead of a back button; on iOS it slides up from the bottom and the swipe back does not close it, and on Android it comes in as other screens do and Back closes it. Deprecated alias: `MaterialPageRoute` |
| `App.router` / `Router` | ✅ | Build the app's screens from links with a `Router`, as in Flutter: `App.router` takes a `routerConfig` from a routing package, or a `routerDelegate` with a `routeInformationParser`. The router starts from the link the app was opened with, hears each link opened while the app runs, and gets the system Back on Android while the `Navigator` it builds can go back. `RouteInformationParser`, `RouterDelegate`, `PlatformRouteInformationProvider`, `BackButtonDispatcher`, `BackButtonListener`, `PopNavigatorRouterDelegateMixin` and `SynchronousFuture` work as in Flutter. Change the delegate's pages as a page pops, in `Page.onPopInvoked`: a delegate that waits for `onDidRemovePage` shows the page come back for a moment before it goes, as in Flutter. |
| Links | ✅ | The link that opens the app, and every link opened while it runs, reach the app as in Flutter: a `Router` gets them, and an `App` without one opens the route the link's path names (a link to a route the app does not have is ignored). When a link opens the app, the screens on its path are there below the one it names: a link to `/shop/7` puts `/shop` under it, on iOS and Android. `App.initialRoute` opens its route at start the same way. Declare the app's link schemes as for any app: `CFBundleURLTypes` or Associated Domains on iOS, an intent filter on Android. To leave every link to a plugin (a sign-in's callback, for example), set `DartNativeDeepLinkingEnabled` to `NO` in Info.plist and the application meta-data `dartnative_deeplinking_enabled` to `false`. |
| `Navigator` (widget) | ✅ | A stack of screens inside a screen, as in Flutter: give each tab its own to keep a stack per tab. `initialRoute`, `onGenerateInitialRoutes`, `onGenerateRoute`, `onUnknownRoute` and `observers`; `Navigator.of(context)` under it, or a `GlobalKey<NavigatorState>`, pushes and pops on it (`push`, `pushNamed`, `pop`, `popUntil`, `pushReplacement`, `canPop`, `maybePop`, `pushAndRemoveUntil`, `removeRoute`, `replace` and the others listed above). Its screens see the widgets above it, and the ones under the top screen keep their state and scroll position. On iOS a push slides in as the system's does and a swipe from the left edge goes back; on Android the screens slide as the app's own screens do. A route that asks for another transition (`PageRoute(transition:, duration:)` or a `PageRouteBuilder`, for example a fade or none) comes in and goes out with it, as on the app's own stack, and on iOS the swipe back then stays off for that screen. On Android, the system Back reaches the app's root screen, as in Flutter, where a `NavigatorPopHandler` passes it to the tab's navigator. A `PopScope` inside one of its screens can refuse the pop, which also turns the edge swipe off. While a sheet or a dialog is up, `Navigator.of` under it is still this navigator, as in Flutter: a page pushed on it goes in this stack, under the sheet. Sheets and dialogs sit on the app's own navigator, so a pop on this navigator, or `Navigator.pop`, closes the one on top first. It can also be built from a list of pages (see `Page`). Not yet: an `AppBar` inside one of its screens shows no back button of its own. |
| State restoration | ✅ | The app comes back as the user left it after the system ends it in the background, as in Flutter: give `App` a `restorationScopeId`, keep a screen's state in `RestorationMixin` with the `Restorable` values, and push screens with `Navigator.restorablePush` or `restorablePushNamed`. `ListView`, `GridView`, `CustomScrollView` and `SingleChildScrollView` take a `restorationId` and open again at their scroll offset; a list whose items load later holds that offset until they reach it. `PageView` keeps its page, and a `TextField` without a controller keeps its text. On iOS, the app's Info.plist lists `com.dartnative.restoration` in `NSUserActivityTypes` (new apps have it; add it to an existing array if your app lists other activity types). iOS keeps the state only while the user has not closed the app from the app switcher. |
| `Page` / `Navigator.pages` | ✅ | Build a `Navigator` from a list of pages, as in Flutter: change the list and the stack follows. A page with the same type and `key` keeps its screen and its state; a page added on top slides in, the top page removed slides out, and the pages below come and go in place. `onDidRemovePage` tells the app when the user went back from a page, or a navigator method removed it, so it can drop the page from its list. `canPop: false` on a page refuses the back, as a `PopScope` does, and `restorationId` saves the screen's state. Deprecated aliases: `MaterialPage`, `CupertinoPage`. |
| `RouteSettings` / `NavigatorObserver` | ✅ | `RouteSettings` carries a route's `name` and `arguments`. A `NavigatorObserver` given to a `Navigator` widget hears its routes come and go (`didPush`, `didPop`, `didRemove`, `didReplace`), its first routes included. The app's own stack works the same way: `App.navigatorKey` holds its `NavigatorState`, and `App.navigatorObservers` hear every screen pushed, popped (by code, the back button or the swipe back) or replaced. `App.onGenerateRoute` and `App.onUnknownRoute` build the routes `Navigator.pushNamed` asks for when `routes` has none. `didStartUserGesture` and `didStopUserGesture` tell when the user swipes back on iOS; the route pops when the finger lifts, as in Flutter. |
| `ModalRoute.of` / `ModalRoute.withName` | ✅ | `ModalRoute.of(context)` returns the route a widget is in, as in Flutter: its `settings` (with the `arguments` given to `Navigator.pushNamed`), and whether it is on top (`isCurrent`), first or still on the stack. A widget that reads it builds again when the route's place changes. `animation` and `secondaryAnimation` report the route's transitions: their status goes forward and completed as a route comes in, reverse and dismissed as it leaves. For the platform's own transitions the value is 0 or 1; for a `PageRouteBuilder` transition that runs in Dart (see `PageRouteBuilder`) it moves from 0 to 1 every frame, as in Flutter. A popped screen stays built while it slides out, and its `dispose` runs once it is gone, as in Flutter. A sheet, bottom sheet or dialog does the same: its route reads dismissed once it has left the screen. A route's builder gets the route's own `context`: from it, a screen pushed on the app's own stack, a sheet and a dialog find everything placed above `App` (a theme, a `Provided` value, a state scope), as Flutter's routes see everything above their navigator. |
| `PopScope` | ✅ | `canPop` and `onPopInvokedWithResult`, as in Flutter; `PopScope<T>` hands the callback the result the route popped with as a `T`. While `canPop` is false, the user cannot leave the screen: the swipe back on iOS (from the edge, or from anywhere on iOS 26) and the zoom dismiss do not start, Back on Android is refused, and a sheet or dialog stays up. `onPopInvokedWithResult` hears every pop, including one made with a gesture, and every refused Back. On the first screen of an Android app, a `PopScope` that allows the pop does not hear Back, as in Flutter: Back takes the app to the background. |
| Predictive back (Android) | ✅ | On Android 14 and later the back swipe previews where it goes: on a pushed screen, the screen shrinks and moves aside to show the screen below, as Material's screens do, and lifting the finger goes back; on the first screen, the system previews the home screen. A screen whose `PopScope` refuses shows no preview. Every app gets it, as the platform's own apps do. An app that turns it off in its own manifest (`android:enableOnBackInvokedCallback="false"` on `<application>`) also adds `tools:replace="android:enableOnBackInvokedCallback"` there. |
| `RouteObserver` / `RouteAware` | ✅ | As in Flutter: give a `RouteObserver` to `App.navigatorObservers` (or a `Navigator` widget's `observers`) and subscribe a `RouteAware` state to its route with `routeObserver.subscribe(this, ModalRoute.of(context)! as PageRoute)`. It hears `didPushNext` when a screen covers its route and `didPopNext` when that screen leaves: the place to pause a video or refresh data. The app's first screen is a `PageRoute`, as in Flutter. |
| `PageRouteBuilder` | ✅ | Builds a page from `pageBuilder`, as in Flutter. A `transitionsBuilder` the platform has a transition for runs as that transition: one that returns the page as it is (the default) shows it at once, a `FadeTransition` fades it in, and a `SlideTransition` slides it in from the side its offset starts at. Any other, such as a `ScaleTransition`, a `RotationTransition` or an `AnimatedBuilder`, runs in Dart as in Flutter: the page is built inside it, the route's `animation` goes from 0 to 1 over `transitionDuration` and back over `reverseTransitionDuration` when the screen is popped, and the screen below stays in view until it ends, on the app's own stack and in a `Navigator` widget. The swipe back on iOS and the back preview on Android are off for such a screen, as Flutter's `PageRouteBuilder` has none, and on iOS the navigation bar changes with the system's own animation. `pushReplacement` on the app's own stack uses the platform's transition, and a `Hero` flying to such a page lands where it stands when the transition starts. `transitionDuration` also sets the length of the fade and the slides, and `transition:` picks a `RouteTransition` directly. |
| `DialogRoute` / `ModalBottomSheetRoute` / `ModalSheetRoute` / `PopupRoute` | ✅ | Sheets and dialogs are routes of the app's navigator, as in Flutter. `showDialog`, `showModalBottomSheet` and `showModalSheet` push a `DialogRoute`, a `ModalBottomSheetRoute` and a `ModalSheetRoute`, with `routeSettings` for the route's name and arguments; push one yourself with `Navigator.push`, or with `Navigator.restorablePush` to have it come back with the app. Observers and a `RouteAware` below hear them come and go, a dismissal by the user included; inside one, `ModalRoute.of` returns it, and the screen below is not the current route while it is up. `Navigator.maybePop` asks the `PopScope` inside, `popUntil` closes them first, and `pushAndRemoveUntil`, `pushReplacement` and `removeRoute` work on them. They always go on the app's navigator, pushed from a `Navigator` widget too, and always sit above the screens, as the platform shows them: a screen pushed while a sheet is up goes under it. `DialogRoute.barrierDismissible`, and `isDismissible` and `enableDrag` on the sheet routes, are the `show` functions' fields of the same names. |
| `NavigatorPopHandler` / `NavigationNotification` | ✅ | Hands the back to a `Navigator` widget below it, as in Flutter: while that navigator can pop, Android's Back and the screen's back button call `onPopWithResult`, where you pop it (`navKey.currentState!.maybePop()`), and the screen stays. At the navigator's first route the screen pops as usual. Navigators send `NavigationNotification` with `canHandlePop` when that changes. |
| `BottomNavigationBar` | ✅ | `UITabBar`. Font glyphs render directly on both platforms, so no SF Symbol mapping is needed. iOS 26: renders as the floating Liquid Glass pill. `backgroundColor` is ignored there and the bar manages its own home-indicator offset. Pair it with `Scaffold(extendBody: ...)` so content scrolls behind it. The system fade under the pill is applied automatically (declare `Scaffold.brightness` on dark screens; the fade renders in the trait). `scrollBehavior: TabBarScrollBehavior.minimizeOnScrollDown` minimizes the pill on scroll (real `UITabBarController` lowering, described in [Minimize on scroll](#minimize-on-scroll-scrollbehavior-ios-26)); `BottomNavigationBarItem.search()` = the system search pill; item `subtitle`/`enabled`/`activeIcon` supported |
| `TabBar` / `TabBarView` | ✅ | Flutter's API: `TabBar` (and `.secondary`) under the app bar (`AppBar.bottom`) or on its own, `Tab` with text, an icon or both, `TabBarView`, `TabController` and `DefaultTabController`. The bar is a native strip in the Material shape on both platforms (drawn by the framework on iOS, Material's own tab layout on Android); the pages swipe on the platform's paging, and the indicator follows a swipe as it happens. A tap animates to the page; `isScrollable`, `indicatorColor`, `indicatorWeight`, `labelColor`, `unselectedLabelColor`, `dividerColor`, `dividerHeight`, the label's font size and `onTap` are honoured; every other named parameter is accepted, so Flutter code compiles unchanged (`indicator`, `indicatorSize`, `padding`, `labelPadding`, `overlayColor`, `tabAlignment` and the other style knobs have no effect yet) |
| `SegmentedControl` | ✅ | `UISegmentedControl` (iOS); Material's segmented buttons on Android, each segment as wide as the widest, as Jetpack Compose's segmented button lays them out; the control sizes to its segments unless it is given a width. `labelFontStyle` sets the font family, size, weight and colour of the labels, including a family declared in your pubspec, and `selectedLabelFontStyle` sets the selected segment's, on both platforms. |
| `SegmentedButton` / `ButtonSegment` | ✅ | Flutter's API on the same native controls: a `label` and an `icon` per segment, `selected`, `onSelectionChanged`, `enabled`, `showSelectedIcon`, `selectedIcon`, `expandedInsets` and `style`. On Android each segment shows its icon beside its label, and the selected one a check mark in place of its icon. On iPhone a segment shows its label, or its icon when it has no label: the system's segmented control holds a title or an image in a segment, not both. If your design needs an icon and a label together on iPhone too, build your own segmented control from `Row`, `Icon`, `Text` and `GestureDetector`, as you would in Flutter. It sizes to its segments; give it a width with a `SizedBox`, or fill the row with `expandedInsets`, and the segments share it equally. One segment is selected at a time. `SegmentedButton.styleFrom` sets the colours of the segments and their labels, selected or not, the icons' colour, the label's size and weight, and on Android the outline (`side`); a disabled segment keeps the platform's disabled look |
| `Drawer` / `DrawerHeader` | ✅ | `Scaffold.drawer`: an opinionated slide drawer, no scrim. `drawerStyle` picks the reveal:<br>• **`DrawerStyle.push`** (default): drawer and screen move **together** as one flat plane. The screen slides aside while the panel slides in from behind it, with no shadow and no depth (Gmail / Spotify).<br>• **`DrawerStyle.slideOver`**: the drawer is a **static layer underneath, it never moves**. The screen lifts and slides over it as a floating card with an edge shadow and corners that round in as it travels (X / Twitter). Tune it via `Scaffold.slideOverStyle`, a `SlideOverStyle(shadow:, corner: straight/rounded, radius:)` that is ignored under `push`.<br>Swipe to open (`drawerEnableOpenDragGesture`) or `Scaffold.of(context).openDrawer()`; tap the moved content or swipe back to close. `onDrawerChanged` fires on open/close; `Drawer.width` sets the panel width. A `Drawer` with no `backgroundColor` shows the platform's background colour. `DrawerHeader` is laid out as in Flutter: it covers the status bar and its child starts below it. **iOS 26, the app's first screen: a native drawer.** The panel lies behind the app's navigation, and the drawer slides the whole screen aside with its navigation bar and tab bar, as a UIKit app with a drawer does, so the AppBar stays on the system bar and its buttons morph on every push and pop. Same styles, gestures and callbacks; nothing to change in the app. Android tip: if the screen colors the system navigation-bar strip (bottom-bar screens), set it transparent while the drawer is open via `onDrawerChanged`. Otherwise it draws over the sliding card's shadow. A manual AppBar hamburger wraps the button in a `Builder` so `Scaffold.of(context)` resolves below the drawer. `GlobalKey<ScaffoldState>` is not supported. Drive the drawer via `Scaffold.of(context)`, or use `SliderMenuContainer` directly for key-driven control. **Release feel is native per platform:** iOS follows Apple's projection rule, Android the Material flick rule; `SliderMenuContainer.settleCurve` shapes the settle, and a new drag catches a still-moving panel. |

### The screen's background belongs on the Scaffold

Set `Scaffold.backgroundColor` rather than wrapping the body in a coloured
`Container`. The two look identical at rest, and differ during a route
transition.

A push does not slide two opaque rectangles: on iOS 26 both screens become
cards with the display's corner radius, so the surface behind them shows at
the corners and in the gap between routes. That surface is a **backdrop the
navigator owns**, not part of either screen, and it is painted with the
DESTINATION route's background colour, which the Scaffold reports. With no
`backgroundColor`, the Scaffold reads one thing from the body: a plain
full-bleed colour box at its ROOT (a `Container` or `ColoredBox` with a
colour and no size, margin, constraints, alignment, radius, border, shadow
or gradient) is the page at rest, and the route reports that colour. Nothing
deeper is read, since the first coloured container inside might be a card, a
header or a section, so a dark screen that paints black below its root
reports the white default and flashes a white frame on every push and pop.

```dart
// Reported: the body's root is a plain colour box, so the route is black.
Scaffold(body: Container(color: Colors.black, child: content))

// Not reported: the colour box is below the root. Flashes white at the corners.
Scaffold(body: SafeArea(child: Container(color: Colors.black, child: content)))

// Correct everywhere: the route says what it is.
Scaffold(backgroundColor: Colors.black, body: content)
```

Use containers inside the body for cards and sections. A screen with no
Scaffold, or a deliberately transparent one, reports nothing and keeps the
system backdrop.

### `extendBody` and transparent backgrounds

With `extendBody: true` (or `extendBodyBehindAppBar: true`) and no
`Scaffold.backgroundColor`, the screen's surface is transparent, and a
transparent surface does not capture scroll gestures over empty areas. A list
inside it then only scrolls when the drag *starts* on opaque content (e.g. a
chat bubble), not on the gaps around it.

**Set an explicit opaque `Scaffold.backgroundColor`** (for a dark screen,
`Colors.black`). It's the background you usually want anyway. The body still
renders in front of it, so the visual result is identical, and the list scrolls
everywhere:

```dart
Scaffold(
  extendBody: true,
  backgroundColor: Colors.black, // a transparent root won't capture scroll gestures
  // ...
)
```

If you genuinely need a **see-through** background, use a near-transparent
`Colors.black.withOpacity(0.01)`: it reads as transparent but still captures gestures. Avoid a fully
`Colors.transparent` background. (`extendBody: false` is unaffected, because its default
is already opaque.)

### `GlassEffectContainer`: Liquid Glass material

Wraps a `child` in the iOS 26 **Liquid Glass** material, rendered behind the
child. On **iOS < 26 and Android** it is a
no-op pass-through (a plain transparent container). There is deliberately no blur
fallback; Liquid Glass is an iOS-26-only material.

To draw a fallback of your own where there is no Liquid Glass, check
DartNative's `isIOS26` (true when the system draws the glass) instead of
reading the OS version yourself:

```dart
isIOS26
    ? GlassEffectContainer(borderRadius: radius, tint: tint, child: content)
    : Container(decoration: BoxDecoration(color: tint, borderRadius: radius), child: content)
```

| Prop | Type | Notes |
|---|---|---|
| `child` | `Widget` | Rendered on top of the glass. |
| `borderRadius` | `BorderRadius?` | Rounds the glass; passive glass clips its child to it. `null` → square. |
| `tint` | `Color?` | Colour layered into the glass. `null` / transparent → untinted. |
| `interactive` | `bool` | The glass reacts to touch, with the system press. |
| `brightness` | `Brightness?` | Pins the capsule's light/dark tone. See below. |
| `shadow` | `BoxShadow?` | Shadow the glass casts from its own rounded shape. Set it here, not on a box around the glass: interactive glass must not be clipped (a box with a `clipBehavior`) or the press eats its padding. |

```dart
GlassEffectContainer(
  borderRadius: BorderRadius.circular(20),
  tint: const Color(0xFF007AFF),
  interactive: true,
  child: const Icon(CupertinoIcons.arrow_up),
)
```

**Sizing.** `GlassEffectContainer` sizes like `Container`: a child that declares
an explicit width (`SizedBox(width: …)` / `Container(width: …)`, the glass
circle/pill idiom) is hugged; otherwise the glass fills the available width
under a vertical parent, exactly like a width-less `Container`. Swapping a
`Container` for a `GlassEffectContainer` never changes layout.

**`brightness`: pin the glass tone.** iOS 26 Liquid Glass takes its tone from the
**trait** (the system theme), NOT from a background colour. So on a *dark-by-design*
surface in a **Light** system theme the glass goes light/white and washes out dark
content, and a wrapped textfield's keyboard goes light too. Set `brightness`
(`Brightness?`, default `null` = follow system) to pin the capsule to
`Brightness.dark` / `Brightness.light` regardless of the device theme. The keyboard
of any wrapped text field inherits this trait, so it is pinned too:

```dart
GlassEffectContainer(
  brightness: Brightness.dark, // dark glass + dark keyboard, even in Light Mode
  borderRadius: BorderRadius.circular(16),
  child: myTextField,
)
```

No effect on iOS < 26 / Android (no Liquid Glass).

**`interactive: true` and text fields.** Inside interactive glass, buttons
and gesture handlers work normally, and a multiline field stays fully native
(set `minLines`/`maxLines`; the single-line default loses caret taps inside
interactive glass). The system's press grows the glass and its content past
the container's bounds, the way a glass button grows under a finger, so leave
it room in the layout. Passive glass clips its child to the corner radius.

#### Capsule colours: `GlassEffectContainer` vs native glass `Button`

A circular Liquid Glass capsule with an icon (a back button, a top-bar control)
can be built two ways: a native glass `Button` (`ButtonVariant.glass` /
`clearGlass`, `color:` for the tint, `foregroundColor` for the icon) or a
`GlassEffectContainer` (`tint:` for the tint, the child icon's own colour for
the foreground). They differ in one way: on a **frosted** native `glass()` /
`prominentGlass()` capsule the glass vibrancy auto-contrasts the icon and washes
a saturated `foregroundColor` (clear variants don't). `Button.automaticTint`
(default `false`) keeps the colour you asked for on every variant; set it `true`
to opt back into Apple's auto-contrast. `GlassEffectContainer` has no such
limit, because its icon is a separate child view, so reach for it whenever you
need a **tinted capsule with an explicit (e.g. white) icon**, and use the native
glass `Button` for the clear-capsule look.

### `GlassEffectGroup`: merging / morphing glass (iOS 26)

Wrap a subtree in `GlassEffectGroup` and the Liquid Glass elements inside it
**merge into one fluid blob** when they come closer than `spacing` (animated
or gesture-driven, with tints blending) and split apart again as they
separate (Apple's group morph):

```dart
GlassEffectGroup(
  spacing: 40,          // merge distance (pt); default 40
  child: Row(
    children: [
      GlassEffectContainer(borderRadius: ..., child: Icon(...)),
      const SizedBox(width: 12),   // < spacing → the two capsules fuse
      GlassEffectContainer(borderRadius: ..., child: Icon(...)),
    ],
  ),
)
```

Glass elements anywhere in the subtree participate (they don't need to be
direct children). On iOS < 26 and Android the group is a transparent
pass-through: children render normally, nothing merges.

### Badges on tabs and bar actions (`Badge`)

`Badge` composes anywhere (a plain overlay counter), but in two places the
framework detects it and lowers to the REAL platform badge:

- **Tab icons**: `BottomNavigationBarItem(icon: Badge(count: 3, child:
  Icon(...)))` → `UITabBarItem.badgeValue` on iOS, an M3 badge on Android.
  `badgeColor` and `labelColor` colour it. On iOS a bar with a
  `scrollBehavior` draws all its badges in one colour, the first one set.
- **AppBar actions**: `actions: [Badge(count: 3, child: BarButtonItem(...))]`
  → a badge pinned to the action's corner (the iOS 26 glass capsule / the
  Android toolbar action).

Counts above 99 render as "99+" on both platforms; text `label`s work too;
updating `count` live animates in place. There is no new API. Wrap the widget and it's native.

### BottomNavigationBar

A native tab bar (`UITabBar` on iOS, `BottomNavigationView` on Android).

```dart
BottomNavigationBar(
  currentIndex: _selectedTab,
  onTap: (i) => setState(() => _selectedTab = i),
  labelFontStyle: const TextStyle(
    fontSize: 13,
    color: Color(0xFF8E8E93),
  ),
  selectedLabelFontStyle: const TextStyle(
    color: Color(0xFFFFFFFF),
  ),
  iconColor: const Color(0xFF8E8E93),
  selectedIconColor: const Color(0xFFFFFFFF),
  indicatorColor: const Color(0xFFFF3B30),
  items: [
    BottomNavigationBarItem(label: 'Home', icon: Icon(CupertinoIcons.house_fill)),
    BottomNavigationBarItem(label: 'Search', icon: Icon(CupertinoIcons.search)),
    BottomNavigationBarItem(label: 'Profile', icon: Icon(CupertinoIcons.person_fill)),
  ],
)
```

| Property | Type | Default | Description |
|---|---|---|---|
| `currentIndex` | `int` | `0` | Selected tab index |
| `onTap` | `ValueChanged<int>?` | `null` | Tab selection callback |
| `items` | `List<BottomNavigationBarItem>` | (required) | Tab items: `label`, `icon` (an `Icon`, which the bar tints, or an `Image`, which keeps its own colours or takes its `color`, such as the user's photo; 24 by 24 unless it has a `width` and `height`), `activeIcon` (the same for the selected tab, iOS), `subtitle` (iOS 26, where the iPhone's compact pill doesn't display tab subtitles and they surface in wide layouts such as the iPad sidebar), `enabled: false` (disabled tab, both platforms). `BottomNavigationBarItem.search()` = the search destination (below) |
| `labelFontStyle` | `TextStyle?` | `null` | Base label style: `color` → unselected text/icon fallback, `fontSize`/`fontWeight` → all labels |
| `selectedLabelFontStyle` | `TextStyle?` | `null` | Selected label style: `color` → selected text, `fontSize`/`fontWeight` override |
| `iconColor` | `Color?` | `null` | Unselected icon tint |
| `selectedIconColor` | `Color?` | `null` | Selected icon tint (falls back to `selectedLabelFontStyle.color`) |
| `indicatorColor` | `Color?` | `null` | Selected tab background highlight (Android: `itemActiveIndicatorColor`) |
| `backgroundColor` | `Color?` | `null` | Tab bar background |
| `scrollBehavior` | `TabBarScrollBehavior` | `.none` | iOS 26: minimize the floating pill on scroll. See below |
| `onSearchQueryChanged` | `ValueChanged<String>?` | `null` | Query text from a `.search()` destination's native field. See [Search destination](#search-destination-bottomnavigationbaritemsearch-ios-26) |

#### Minimize on scroll (`scrollBehavior`, iOS 26)

Set `scrollBehavior: TabBarScrollBehavior.minimizeOnScrollDown` (or
`.minimizeOnScrollUp`) and on iOS 26 the floating pill **minimizes into a
compact capsule** as the selected tab's content scrolls, restoring on the
opposite scroll. This is the system behavior, driven natively by your lists:

```dart
Scaffold(
  bottomNavigationBar: BottomNavigationBar(
    scrollBehavior: TabBarScrollBehavior.minimizeOnScrollDown,
    currentIndex: _tab,
    onTap: (i) => setState(() => _tab = i),
    items: [...],
  ),
  body: IndexedStack(index: _tab, children: [...]),  // required shape
)
```

Under the hood this opts the Scaffold's tab pattern into a real
`UITabBarController`, which is why the **body must be (or contain) an
`IndexedStack`**: each stack child becomes a native tab. Everything else is
unchanged (`onTap`/`currentIndex`, item badges, icons, colors). **On
Android** the same field drives Material's hide-on-scroll: the body
automatically extends behind the bar and the bar slides away as content
scrolls down, revealing content underneath, and returns on scroll-up (M3
motion). The bar renders edge-to-edge: its background fills the system
navigation area under the items, the Material convention. A `ListView`
or `GridView` with no padding keeps its last item above the bar at rest;
give other scrolling content about a bar's height of bottom padding. On
iOS < 26 the bar stays static.

> Current limitation: the lowering is decided when the screen mounts, so
> toggle a gated capability only between screen pushes. Programmatic
> `currentIndex` changes and live badge/icon updates work normally.

#### Search destination (`BottomNavigationBarItem.search()`, iOS 26)

Make one destination the system SEARCH tab: on iOS 26 it renders as the
**separated search pill** beside the bar; tapping it activates the native
search field (living in the pill), and the query streams to Dart:

```dart
BottomNavigationBar(
  onSearchQueryChanged: (q) => setState(() => _query = q),
  items: [
    BottomNavigationBarItem(label: 'Feed', icon: Icon(CupertinoIcons.list_bullet)),
    BottomNavigationBarItem.search(),   // label/icon optional
  ],
)
```

The search tab's `IndexedStack` child is the **results content**. Filter
it from `onSearchQueryChanged`. `automaticallyActivatesSearch` (default
`true`) opens the field as soon as the tab is selected. A search item is
an opt-in to the `UITabBarController` lowering (same `IndexedStack`
requirement). On iOS < 26 and Android it renders as a plain tab.

#### Bottom accessory (`Scaffold.bottomAccessory`, iOS 26)

A strip above the bottom bar: Apple's Music-style now-playing accessory.
Pass **any widget**; taps and live updates work normally:

> The accessory hosts your widget **transparently** on the system
> platter, so don't give the root widget its own full-size background
> (it renders as a box-inside-a-box on the strip). Backgrounds belong
> only on elements that should read as content on the strip.

```dart
Scaffold(
  bottomAccessory: GestureDetector(
    onTap: _openPlayer,
    child: Container(height: 44, child: Row(children: [...])),
  ),
  bottomNavigationBar: BottomNavigationBar(
    scrollBehavior: TabBarScrollBehavior.minimizeOnScrollDown,
    items: [...],
  ),
  body: IndexedStack(index: _tab, children: [...]),
)
```

On iOS 26 with the tabbed pattern this lowers to the native
`UITabAccessory`: the strip **floats above the Liquid Glass pill** and,
when the bar minimizes on scroll, **slides inline beside the capsule**,
the system morph. Using `bottomAccessory` is itself an opt-in to the
`UITabBarController` lowering (same requirements as `scrollBehavior`:
an `IndexedStack` body). On iOS < 26, Android, or without the tabbed
pattern, the same widget renders composed: a full-width strip between
the body and the bottom bar.

### Button sizing

A bare `Button` is the platform's own button. On iOS: the label with
12 pt beside it and 7 pt above and below, the 34 pt pill of a SwiftUI
bordered button; a `plain` button is its label alone, the height of one
line, as a borderless button. On Android: Material's button, the label with
24 dp beside it, a 40 dp pill inside a 48 dp touch target (4 dp of
transparent inset above and below it, so stacked buttons sit 8 dp
apart with no spacing of your own), and at least 88 dp wide when it
carries a label (an icon-only button is as wide as its icon). Sizing
props change the design on both platforms:

| Prop | Effect |
|---|---|
| `width:` / `height:` | Exact size: overrides insets and the minimum; on Android the pill is drawn to `height` with no inset. |
| `padding:` | Replaces the default insets. |
| `fontSize:` | Label size: drives the intrinsic size together with the insets. |

```dart
Button(title: 'Add')                              // the platform's own size
Button(title: 'Add', height: 40)                  // exact height (e.g. match a text field)
Button(title: 'Add', padding: EdgeInsets.all(6))  // content-driven compact
```

`IconButton` always keeps a 48 pt hit area even when its glyph is
smaller.

### Button colours

`color:` fills the button and `foregroundColor:` colours its label.
`iconColor:` colours the image (`imageAsset:`) or the `Icon` child apart
from the label, as Flutter's `ButtonStyle.iconColor`.

A picture in `imageAsset:` keeps its own colours unless you set
`iconColor:`, so a multicoloured logo stays as it is beside a coloured
label, as an `Image` does in a Flutter button. `iconColor:` tints the
picture in one colour, for example a one-colour logo you want white. An
`Icon` child and an SF Symbol name (iOS) are glyphs: without `iconColor:`
they take `foregroundColor:`, as Flutter's icons do.

```dart
Button(
  title: 'Continue with Google',
  imageAsset: 'assets/google.webp',                       // keeps its colours
  foregroundColor: Theme.of(context).colorScheme.primary, // the label
  onPressed: () {},
)

Button(
  title: 'Continue with Apple',
  imageAsset: 'assets/apple.png',
  foregroundColor: Theme.of(context).colorScheme.primary, // the label
  iconColor: Colors.white,                                // the logo
  onPressed: () {},
)
```

### SegmentedControl

A native segmented control (`UISegmentedControl` on iOS, `MaterialButton` toggle group on Android).

```dart
// Colors unset → PLATFORM defaults: Apple's trait-adaptive white-thumb-on-
// grey-track appearance on iOS, Material's outlined segmented buttons on
// Android (the selected segment on the theme's secondary container).
SegmentedControl(
  segments: ['Grid', 'Masonry'],
  selectedIndex: _tabIndex,
  onValueChanged: (i) => setState(() => _tabIndex = i),
)

// Or fully custom:
SegmentedControl(
  segments: ['Grid', 'Masonry'],
  selectedIndex: _tabIndex,
  onValueChanged: (i) => setState(() => _tabIndex = i),
  indicatorColor: const Color(0xFF007AFF),
  backgroundColor: const Color(0xFF2C2C2E),
  labelFontStyle: const TextStyle(fontSize: 13, color: Color(0xFFAAAAAA)),
  selectedLabelFontStyle: const TextStyle(
    color: Color(0xFFFFFFFF),
    fontSize: 14,
    fontWeight: FontWeight.bold,
  ),
)
```

| Property | Type | Default | Description |
|---|---|---|---|
| `segments` | `List<String>` | (required) | Segment titles |
| `selectedIndex` | `int` | `0` | Selected segment index |
| `onValueChanged` | `ValueChanged<int>?` | `null` | Segment change callback |
| `indicatorColor` | `Color?` | `null` = platform default | Selected segment tint (iOS: `selectedSegmentTintColor`). Unset, iOS keeps Apple's white/grey thumb and Android keeps Material's secondary container |
| `backgroundColor` | `Color?` | `null` | Control background |
| `labelFontStyle` | `TextStyle?` | `null` | Base label style: `color` → unselected text, `fontSize`/`fontWeight` → all segments |
| `selectedLabelFontStyle` | `TextStyle?` | `null` | Selected label style: `color` → selected text, `fontSize`/`fontWeight` override |

### Overlays & dialogs

| Widget / API | Status | Notes |
|---|---|---|
| `FloatingActionButton` | ✅ | Circular `UIButton` (iOS). The `child` font glyph is rendered directly on both platforms. The icon's own `color` wins over `foregroundColor`, as in Flutter, and the button follows when the app changes the icon, its size or its color |
| `BottomSheet` / `showModalBottomSheet` | ✅ | Content-sized bottom sheet hosting a native widget tree: the system sheet on iOS 16 and later, floating in from the edges on iOS 26, and Material's `BottomSheetDialog` on Android, with the dim, tap-outside and drag dismiss of each. Rides the keyboard natively: the card stays glued above it through open/close and rotation, and its height caps to the available space (content clips rather than pushing off-screen) A `PopScope` inside works as it does on a screen: `canPop: false` keeps it up against the swipe, the scrim tap and the system back, and `onPopInvokedWithResult` hears every attempt and every close, with the result passed to `Navigator.pop`, before the Future completes. `isDismissible: false` keeps it up when the dim is tapped, and `enableDrag: false` when it is dragged, as in Flutter; a pop and the system back still close it. |
| `showModalSheet` / `SheetDetent` / `SheetHeader` | ✅ | Native detent sheet backed by `UISheetPresentationController` (iOS 15+): `medium`/`large`/`adaptive`/`fitContent`, native spring physics, swipe-to-dismiss, the grabber on `showDragHandle: true`. `fitContent` sizes to the measured content height, floating in from the edges on iOS 26 as the platform's partial sheets do (iOS 15 presents it as a bottom overlay). On Android every detent is Material's modal bottom sheet: `fitContent` sized to its content, `medium`/`adaptive` resting at half height (adaptive drags to full and stays there when its content changes; `medium` stays at half, and a list inside it scrolls; a `large` sheet let go lower returns to full), `large` at full height below the status bar, the content laid out at the sheet's height. A list or a `SingleChildScrollView` inside works with the sheet, as on iOS: dragging up grows an adaptive sheet before the content scrolls, and dragging down at the content's top shrinks it or, pulled far or fast, closes it. A `SheetHeader` lowers by default to real bar items on the sheet's own navigation bar (`systemBar: false` composes glass buttons instead): centred title, system close, up to two trailing actions. Adjacent actions share one Liquid Glass capsule; a `SizedBox(width:)` between them splits them, as in `AppBar.actions`. `SheetHeaderController.update` re-declares a live header as sheet state changes. It works the same whether the header sits on the sheet's own bar or is drawn by the framework, which is what Android and `fitContent` sheets on iOS 15 get. Content is padded below the bar automatically. Without `systemBar` the header renders as composed glass buttons. A `PopScope` inside works as it does on a screen: `canPop: false` keeps it up against the swipe, the scrim tap and the system back, and `onPopInvokedWithResult` hears every attempt and every close, with the result passed to `Navigator.pop`, before the Future completes. Opened from inside a sheet, it appears on top of the sheet. `isDismissible: false` keeps it up when the dim is tapped, and `enableDrag: false` when it is dragged, as in Flutter; a pop and the system back still close it. A field of the screen below that has the keyboard gives it up while this is up and has it back as for `showAlert()`. |
| `Dialog` / `AlertDialog` | ✅ | Imperative `showAlert()` → `UIAlertController` |
| `Overlay` / `OverlayEntry` | ✅ | Widgets above every screen, as in Flutter: `Overlay.of(context).insert(OverlayEntry(builder: ...))`, `insertAll`, `remove()`, `markNeedsBuild()`, `opaque` and `maintainState`. Every app has an overlay above all its screens, with or without an `App`; its entries cover the app bar, stay in place while screens push and pop (a flash can outlive the page that started it, a toast stays while pages change), and sit under what `App.builder` lays beside its `child`. Touches that land on nothing in an entry reach the screen below; wrap an entry that only shows something in `IgnorePointer`. Bottom sheets cover the overlay (on iPhone `showModalBottomSheet` is the system sheet), as do alerts and pickers the platform presents, and on Android dialogs, which are windows of their own there |
| `showKeyboardOverlay` | ✅ | A full-screen transparent surface that draws over the keyboard, where a normal overlay stops at its top edge. What you put inside is ordinary layout: position, corners, animation, tap-outside-to-dismiss. Touches that miss your views pass through to the keyboard. `Navigator.pop` closes it. Measure any geometry in the screen that opens the overlay, not inside it: the overlay's tree is in another window and does not know the app's keyboard inset. iOS puts the surface in the keyboard's own window; Android adds it to the `WindowManager`, above the app's windows. |

### Screen transitions

Pass a `RouteTransition` to `PageRoute` to control how screens enter and exit:

```dart
Navigator.push(context, PageRoute(
  builder: (_) => const SettingsScreen(),
  transition: RouteTransition.slideFromBottom,
  duration: const Duration(milliseconds: 400), // optional, default 350ms
));
```

| Constant | Description |
|---|---|
| `RouteTransition.slideFromRight` | Standard iOS push via `UINavigationController` (default) |
| `RouteTransition.slideFromBottom` | Modal / sheet-style |
| `RouteTransition.slideFromLeft` | Reverse push |
| `RouteTransition.slideFromTop` | From top |
| `RouteTransition.fade` | Cross-fade |
| `RouteTransition.none` | Instant |

Pop automatically reverses the transition used during push.

### Back button behaviour (`AppBar`, `BackButton`)

When a screen is pushed via `Navigator.push`, dartnative can show a leading
back-chevron button in the `AppBar` automatically. The logic is:

| Condition | Behaviour |
|---|---|
| `BackButton(...)` passed as `AppBar.leading` | The custom `BackButton` is shown with your icon, size, weight, colour, padding, and `onTap`. |
| **Any other widget** passed as `AppBar.leading` (e.g. a `Button`) | The widget is hosted in the native **left** bar slot and **replaces** the auto-implied back button. A leading `Button` renders as the same Liquid Glass control as a top-bar action/home capsule. On iOS a screen whose bar has such a leading has no back button, and iOS then refuses the edge swipe back on that screen; this is how any iOS app behaves with a custom left bar item, and on iOS 26.2 and 26.3 the refusal holds even though the screen can still pop from your widget. Keep the back button (a `BackButton`, or no `leading`) on screens that should swipe back. |
| `automaticallyImplyLeading: true` (default) **and** the screen can pop **and** no `leading` supplied | The default chevron-left back button appears with no extra code. |
| `automaticallyImplyLeading: false` **or** the screen cannot pop | No back button is shown (unless an explicit `leading` is provided). |
| The screen shows no `AppBar` (it has none, a rebuild removed it, or the visible tab of an `IndexedStack` has none) | No back button and no title are shown. |

The `BackButton` widget accepts all optional properties. Unset values fall back
to the platform defaults. On iOS 26, when the bar is hosted on the system
navigation bar (see "Morphing bar buttons"), the back button is the system's
own: `onTap` or `onPressed` still runs, and the fields that change its look
apply on the standard per-screen bar:

| Property | Type | Default | Description |
|---|---|---|---------|
| `icon` | `String?` | `chevron.left` | SF Symbol name for the button image |
| `iconSize` | `double?` | `17` | Point size of the icon |
| `iconWeight` | `FontWeight?` | `FontWeight.semiBold` | SF Symbol weight |
| `iconColor` | `Color?` | System accent blue | Tint colour of the icon |
| `title` | `String?` | `null` (icon-only) | Text shown next to the icon, e.g. `"Back"` |
| `titleStyle` | `TextStyle?` | Platform default | Style for the title text (color, fontSize, fontWeight) |
| `onTap` | `VoidCallback?` | Route's pop handler | Custom callback. When provided, it **replaces** the default `Navigator.pop` |
| `onPressed` | `VoidCallback?` | `null` | Flutter's name for `onTap`; `onTap` wins when both are set |
| `color` | `Color?` | `null` | Flutter's name for the icon colour; `iconColor` wins when both are set |
| `style` | `ButtonStyle?` | `null` | Flutter's button style: its `foregroundColor` colours the icon when neither `iconColor` nor `color` is set, and its `padding` places the item when `padding` is not set |
| `padding` | `EdgeInsetsDirectional?` | Platform convention | Padding around the back item (RTL-aware). `null` → Android `start: 11, end: 4` (matched against native bars); iOS system placement. Non-null **fully overrides** on Android and offsets from the system placement on iOS. Vertical values nudge within the bar's fixed height. |
| `tint` | `Color?` | `null` (untinted) | **iOS 26:** tints the glass capsule (`baseBackgroundColor`). |
| `glassVariant` | `ButtonVariant?` | `.glass()` | **iOS 26:** which `UIButton.Configuration` glass config the capsule uses, one of `ButtonVariant.glass` (default) / `clearGlass` / `prominentGlass` / `prominentClearGlass`. |

On **iOS 26** the back chevron is **always** wrapped in a **Liquid Glass**
capsule, rendered as a custom `UIButton.Configuration` glass button. You can't
turn the glass *off*, but you choose its **style** with `glassVariant`
(`glass` / `clearGlass` / `prominentGlass` / `prominentClearGlass`) and tint it
with `tint`. The title and actions ARE
controllable: `AppBar.titleGlassBackground` (default `false`) and
`AppBar.actionsGlassBackground` (default `true`); the title capsule is
available on the system bar as well (see "A title in a capsule" under
[Morphing bar buttons](#morphing-bar-buttons-ios-26-appbarios)). The capsules only
render as real glass when the bar uses the iOS 26 glass material. Opt in with a
**translucent** `AppBar.backgroundColor` (e.g. `myColor.withOpacity(0.5)`). An
opaque (especially light) colour makes them a flat white fill. Colour the page
via `Scaffold.backgroundColor` and let the glass bar refract it.

**`AppBar.brightness` (`Brightness?`)** forces the bar's glass **tone** instead of
the automatic luminance pick. `null` (default) keeps the auto behavior (opaque dark
bar → dark glass; see-through → device theme). `Brightness.light` / `.dark` pin it.
Use it when your app uses its *own* theme independent of the device light/dark
mode (e.g. a coloured theme that should always wear the light glass; a saturated
mid-luminance bar colour like fuchsia/green otherwise flips to dark glass).

```dart
// Default auto-back: no code needed
AppBar(title: Text('Detail'))

// Custom back-button appearance
AppBar(
  leading: BackButton(
    title: 'Back',
    iconColor: Colors.white,
  ),
  title: Text('Chat'),
)

// Custom back-button inset (e.g. deeper start padding)
AppBar(
  leading: BackButton(
    title: 'Back',
    padding: EdgeInsetsDirectional.only(start: 24, end: 4),
  ),
  title: Text('Chat'),
)

// Custom action instead of pop (e.g. confirm-before-leave)
AppBar(
  leading: BackButton(
    onTap: () => _showExitDialog(),
  ),
  title: Text('Editor'),
)

// No back button at all
AppBar(
  automaticallyImplyLeading: false,
  title: Text('Home'),
)

// A custom leading control that is NOT a back button (replaces the auto back
// button). A leading Button renders identically to a top-bar action/home capsule.
AppBar(
  leading: Button(
    icon: 'line.3.horizontal',
    variant: ButtonVariant.glass,
    onPressed: _openDrawer,
  ),
  title: Text('Home'),
)
```

> **`AppBar.leading` accepts any widget.** A `BackButton` is the **semantic back
> preset** (chevron + optional "Back" title + auto-show when the route can pop +
> the iOS-26 long-press morph) and keeps its own native path. **Any other** widget
> is hosted in the native left slot and replaces the auto-implied back button.
> Use a leading `Button` when you want a left control that's visually identical to
> a home/action capsule (no "Back" text, no morph). `BackButton` used *outside* an
> `AppBar` is still silently ignored.

### Large title & the see-through bar (iOS 26)

**`AppBar.largeTitle`** gives you the Apple large-title pattern: a large
title rendered under the bar that collapses into the normal bar title as you
scroll. The collapse is driven **natively** by your list's scroll position, with no Dart
work per frame. While the large title is visible the bar title is hidden;
as it collapses, the bar title fades in (one title in two representations,
never both at once, exactly like the system).

**On Android the same field is the M3 collapsing top app bar**: the large
title renders in a surface-colored band under the toolbar and collapses
with your scroll. The band slides under the bar and fades while the bar title
fades in, reversal tracking your finger, and a gesture that settles
mid-collapse **snaps** to the nearest edge. One field, both design
languages. (On iOS < 26 the large title renders as a static header above
the body.)

Pick the Material size with **`AppBar.largeTitleSize`**, from Google's two
current ("flexible") collapsing variants:

- `MaterialAppBarSize.medium` (default): 112dp expanded container; pair
  with a ~28sp regular title for the native type scale.
- `MaterialAppBarSize.large`: 120dp expanded container; ~36sp regular.

Give your scrolling content top clearance matching the container (plus the
status inset). iOS ignores the field, because the system large-title metrics
always apply there.

**`AppBar.subtitle`** adds a secondary line under the title (e.g. an
"online" presence line). Style it yourself with a smaller/secondary
`TextStyle`. With `largeTitle` also set, Android renders the subtitle in
the expanded band under the headline (the M3 with-subtitle containers are
136dp medium / 152dp large, so clear that much instead), collapsing into the
bar's composed title+subtitle block.

The large title pairs naturally with the **see-through bar**. This is the
much-requested look where your content stays visible scrolling beneath a
fully transparent bar, kept readable by iOS 26's progressive blur
(the *scroll-edge effect*, which the framework attaches for you). The
recipe is four choices:

```dart
Scaffold(
  extendBodyBehindAppBar: true,        // 1. content runs under the bar
  ios: const ScaffoldIOSConfig(        // 2. the progressive blur on every iOS
    scrollEdgeEffectStyle: ScrollEdgeEffectStyle.soft,
  ),
  appBar: AppBar(
    title: Text('Chats'),              //    fades in as the large title collapses
    largeTitle: Text(
      'Chats',
      style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
    ),
    // 3. NO backgroundColor → a fully clear bar surface.
    //    (A translucent colour gives the frosted bar instead, with content only
    //    faintly visible. An opaque colour hides it completely.)
  ),
  body: ListView(
    // 4. clear the bar + large-title band at the top, then scroll under it
    padding: EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top + 108,
    ),
    children: [...],
  ),
)
```

On iOS 26 the title, the way it folds and the blur are the system's own,
as in a SwiftUI screen: the large title slides up under the bar and fades as
you scroll (tracking the finger, flings, and the pull-down stretch), the bar
title fades in, and rows passing beneath the clear bar get the system
blur/fade ramp. On Android the same code drives the M3 collapsing band; with
no color the Android bar takes the screen's color, and a title with no color
of its own turns white or black to stay readable. On iOS < 26 the
`largeTitle` renders as a plain header above your body and the bar title
stays always visible, so the same API falls back gracefully.

**A search field under the large title.** Set `searchBar` next to
`largeTitle`, and on iOS 26 the field sits under the title, where Mail and
Messages have it. It folds away first as you scroll, then the title follows.
Tapping it moves the field up into the bar with a cancel button beside it,
and `onChanged` gives you the text to filter your list with:

```dart
AppBar(
  title: Text('Chats'),
  largeTitle: Text(
    'Chats',
    style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
  ),
  searchBar: SearchBar(
    hintText: 'Search',
    onChanged: (text) => setState(() => _query = text),
  ),
)
```

Keep the 108 points of the recipe: with a search field or a subtitle the list
moves down by itself, and a scroll offset of 0 is still its top.

The system draws the large title from a `Text` with a color, a size and a
weight. A large title made of other widgets or with other text styles, or one
on a bar with a `backgroundColor`, a `bottom` or a widget as its `title`,
keeps the standard bar, with the same collapse; so does a large title inside
a sheet. On the standard bar and on Android the search bar takes the title's
place in the bar instead of sitting under the large title.

Choice 2 is what keeps the blur. On iOS 26 the system's own choice is
already the progressive blur, but from iOS 27, in an app built with the
iOS 27 SDK, the system puts a hard edge under a bar with a title: a frosted
band that cuts the content off. `ScrollEdgeEffectStyle.soft` asks for the
progressive blur on every iOS version from 26. It also applies under the
bottom bars, so a list running under the tab bar fades out there the same
way. Android and iOS before 26 ignore it. Every style is explained in
[How content fades under the bars](#how-content-fades-under-the-bars-scrolledgeeffectstyle)
below.

The two numbers in the padding: on iOS, `MediaQuery.paddingOf(context).top`
is the status bar's inset (62 points on an iPhone with the Dynamic Island),
and 108 is the bar plus the large-title band. Together they put the first
row where a SwiftUI large-title screen puts it. Text on iOS keeps its point
size under Dynamic Type, the large title included, so the same clearance
holds at every text size.

#### How content fades under the bars (`ScrollEdgeEffectStyle`)

Where a list or scroll view runs under a bar on iOS 26 and later, the
system changes the content at the bar's edge so the bar's title and
buttons stay readable. `ScaffoldIOSConfig.scrollEdgeEffectStyle` picks how,
for the whole screen, under the top bar and the bottom bars alike:

```dart
Scaffold(
  ios: const ScaffoldIOSConfig(
    scrollEdgeEffectStyle: ScrollEdgeEffectStyle.soft,
  ),
  ...
)
```

| Value | What you see |
|---|---|
| `ScrollEdgeEffectStyle.automatic` (the default) | The system's choice. On iOS 26 it is the soft fade. From iOS 27, in an app built with the iOS 27 SDK, it is the hard edge under a bar with a title, and no fade under the tab bar. |
| `ScrollEdgeEffectStyle.soft` | The content blurs and fades out little by little as it reaches the bar: the look of iOS 26, on every iOS version from 26. |
| `ScrollEdgeEffectStyle.hard` | A frosted band behind the bar cuts the content off at a sharp edge. |

The style shows only where content runs under a bar: under a clear or
frosted `AppBar` with `extendBodyBehindAppBar: true`, and under the tab bar
with `extendBody: true`. Without `extendBodyBehindAppBar` the body is laid
out below the `AppBar`, nothing passes under it, and no style shows there.
A screen without an `AppBar` has no fade under the status bar on iOS 26,
whatever the style. On iOS 27, an app built with the iOS 27 SDK gets the
system's fade under the status bar on every screen, and the style applies
there too; an app built with the iOS 26 SDK gets none there. A `Scaffold`
inside another one that sets no style of its own takes the outer one's.
Android and iOS before 26 ignore the setting.

### The frosted (opaque glass) bar vs the see-through bar

Two popular looks come from one setting, `AppBar.backgroundColor`, and they are
**different designs**, so pick by intent:

- **Frosted / opaque glass.** The bar is a real glass *surface*: blurred
  material + your colour as tint, with the UI beneath only *slightly*
  visible through it (the WhatsApp-style bar). Opt in with a
  **translucent** colour; the alpha is the opacity knob:

  ```dart
  Scaffold(
    extendBodyBehindAppBar: true,     // content runs under the frost
    appBar: AppBar(
      title: Text('Lisa'),
      subtitle: Text('Online'),
      backgroundColor: Color(0xD91C1C1E),   // alpha < 1 → native frost
    ),
    body: ListView(
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 66,
      ),
      children: [...],
    ),
  )
  ```

- **See-through.** The bar has *no* surface at all: content stays fully
  visible scrolling beneath, and iOS 26's scroll-edge blur ramp provides
  the legibility. Opt in by setting **no `backgroundColor`**, and keep the
  blur from iOS 27 with `ScrollEdgeEffectStyle.soft`. The full recipe is in
  [Large title & the see-through bar](#large-title--the-see-through-bar-ios-26)
  above (it pairs naturally with `largeTitle`, but works with any bar).

Don't combine the two expectations: a translucent colour gives you the
frost (no crisp content, no need for the ramp); no colour gives you the
clear bar + ramp. An opaque colour is the third option: a solid bar that
fully hides what passes beneath.

### Right bar buttons (`AppBar.actions`)

`AppBar.actions` accepts **any widget**. Each one is inflated and installed as a
custom native bar item. A widget's text renders in the bar button's default
(`barButtonTextStyle`: the size, weight and colour the platform gives its own
bar buttons; on Android a Material toolbar's text action, and a
`BarButtonItem` title in capitals as Android draws it) unless
the widget styles it, so a plain `Text` reads as a bar button; the same holds
for `leading`. For a text action, use **`BarButtonItem`**: on
**iOS 26** it renders inside the system Liquid Glass capsule (via the default
`actionsGlassBackground`) with the native interactive press response, like a
native `UIBarButtonItem`; on iOS < 26 / Android it's a plain text action.
`titleStyle` is merged over `barButtonTextStyle`, so passing only a color
keeps the native size:

```dart
AppBar(
  title: Text('Report Bug'),
  actions: [
    BarButtonItem(
      title: 'Send',
      titleStyle: const TextStyle(color: Colors.white), // optional
      onPressed: _send,
    ),
  ],
)
```

**Custom action widgets need no padding.** The bar provides the spacing
natively on every OS: the iOS 26 glass capsule grows ~12pt around text-like
content (taps on the capsule ring count as taps on your widget), pre-26 iOS
uses UIKit's bar-item margins, Android its own bar metrics. A hand-rolled
action is just the tappable content:

```dart
GestureDetector(
  onTap: _send,
  behavior: HitTestBehavior.opaque,
  child: const Text('Send', style: TextStyle(color: Colors.blue, fontSize: 17)),
)
```

If you *do* wrap your action in `Padding`, it simply adds to the native
default: the capsule grows around the bigger widget. Square (icon/avatar)
content is left unpadded so the 44×44 capsule stays a circle; self-decorated
widgets can drop the capsule with `actionsGlassBackground: false`.

**Spacing between actions** is also bar-owned: on iOS 26 the capsules sit
12pt apart and the outermost ones 16pt from the screen edge, as in Apple's
own bars; UIKit's system item spacing pre-26; 8dp on Android. On pre-26 iOS
and Android, a **`SizedBox(width: N)` between two actions** widens that
pair: it is an invisible fixed-width slot (it never gets a capsule), so you
add space without padding any button. On iOS 26 it separates capsules
instead, as Apple's fixed space does: the capsules stay 12pt apart whatever
`N` is.

```dart
actions: [
  BarButtonItem(fontIcon: CupertinoIcons.phone, onPressed: _call),
  const SizedBox(width: 5), // widens this pair on pre-26 iOS and Android
  BarButtonItem(fontIcon: CupertinoIcons.videocam, onPressed: _video),
  BarButtonItem(title: 'Mute', onPressed: _mute),
]
```

Multiple actions are supported. List them **leading→trailing** (the last
entry lands rightmost, matching Flutter). On iOS 26 each action gets its own
Liquid Glass capsule stacked from the trailing edge, with the system's
interactive glass press response on tap; pre-26 iOS and Android stack plain
items the same way. Actions can be added/removed live from
`setState`. The bar title behaves like a native one: it compresses, shifts
and tail-truncates automatically in whatever space the actions leave (there
is no alignment flag on iOS, so keep titles short, per Apple's guidance). In a bar with several actions, a `Badge` wrapper renders its
own composed badge (the native capsule badge applies to single-action bars).

#### Native menus on a bar action (`BarButtonItem.menu`)

Give a `BarButtonItem` a `menu` instead of `onPressed` and tapping it shows
a **native anchored menu**: on iOS 26 the glass capsule *morphs* into a
`UIMenu` (the WhatsApp ⋯ behavior); pre-26 iOS shows a plain native menu
button; Android anchors a Material `PopupMenu` to the action (its light/dark
tone follows your bar colour). Any button of the bar can have one: the
`leading` button, or some of several `actions`. Item callbacks are plain Dart
closures and stay fresh across rebuilds:

```dart
AppBar(
  actions: [
    BarButtonItem(
      icon: 'ellipsis',        // SF Symbol → ⋯ on iOS; Android shows its ⋮
      menu: [
        MenuAction(
          title: 'Select chats',
          icon: Platform.isAndroid
              ? MaterialSymbolsRounded.check_circle
              : CupertinoIcons.checkmark_circle,
          onTap: _selectChats,
        ),
        MenuAction(
          title: 'Delete',
          icon: CupertinoIcons.trash,
          destructive: true,   // red, on both platforms
          onTap: _delete,
        ),
      ],
    ),
  ],
)
```

**Groups, checked items and system symbols.** Put a `MenuDivider()`
between actions to split the menu into groups, and mark the choice in
effect with `checked: true`. On iOS the item gets a check mark and keeps
its icon; on Android the actions of that group show check boxes. An SF
Symbol name in `ios: MenuActionIOSConfig(symbol: ...)` is the item's icon
on iOS, as the system's own menus show theirs:

```dart
BarButtonItem(
  icon: 'plus.forwardslash.minus',
  menu: [
    MenuAction(
      title: 'Basic',
      icon: CupertinoIcons.plus_slash_minus,
      checked: mode == Mode.basic,
      onTap: () => setMode(Mode.basic),
    ),
    MenuAction(
      title: 'Scientific',
      icon: CupertinoIcons.function,
      ios: const MenuActionIOSConfig(symbol: 'function'),
      checked: mode == Mode.scientific,
      onTap: () => setMode(Mode.scientific),
    ),
    const MenuDivider(),
    MenuAction(
      title: 'Convert',
      icon: CupertinoIcons.arrow_right_arrow_left,
      ios: const MenuActionIOSConfig(symbol: 'arrow.left.arrow.right'),
      onTap: openConverter,
    ),
  ],
)
```

**A button you draw yourself.** When no symbol or glyph fits, give the
`BarButtonItem` a `child`, a `CustomPaint` for example. With a `menu` on
iOS it is drawn inside the native menu button, so the capsule still morphs
into the menu; on Android it is the action itself.

**Icons, one model everywhere:**

- `MenuAction.icon` takes any **`IconData`**: `MaterialIcons.*`,
  `CupertinoIcons.*`, or your own registered icon font (font glyphs are the
  supported custom-icon mechanism). Rendered natively next to the item on
  both platforms.
- The **button** itself: `icon` (an SF Symbol *name*, which is iOS-only and gives the premium
  native look), `fontIcon` (any `IconData`, renders on both platforms), or
  `title` text. **Set `icon` + `fontIcon` together for per-platform
  control**: iOS uses the SF Symbol, Android the font glyph. With a `menu`
  and none of these, Android shows its standard ⋮ overflow glyph
  automatically.
- Need something the presets can't express? Pass **any widget** in
  `actions:` / `leading:`. For example, a custom back button is just
  `leading: GestureDetector(onTap: () => Navigator.pop(context),
  child: Icon(MyIcons.back))`, hosted in the native slot with the same
  Liquid Glass treatment.

#### `AppBar.actionsPadding`

Row-level padding for the **whole trailing actions group** (Flutter's field
name). `EdgeInsetsDirectional?`, RTL-aware. `null` (default) → platform
placement (Android: 16dp end inset; iOS: system bar-item margins). Non-null is
a full override:

```dart
AppBar(
  title: Text('Chat'),
  actionsPadding: EdgeInsetsDirectional.only(end: 24, top: 2),
  actions: [
    GestureDetector(onTap: _edit, child: const Text('Edit')),
  ],
)
```

#### `AppBar.centerTitle`

Where the title sits in the bar (Flutter's field name).
`bool?`. `null` (default) → each platform's own convention, matching
Flutter's fallback: **iOS centers** the title while there are fewer than two
`actions`; **Android** places it flush after the nav icon. Explicit
`true`/`false` forces the placement on both platforms:

```dart
AppBar(
  centerTitle: false, // chat-style: avatar + name hug the back button
  title: Row(mainAxisSize: MainAxisSize.min, children: [avatar, name]),
)
```

On Android the rule covers a plain `Text` title too: with no
`centerTitle` it starts where Material's top app bar puts it, 16dp from the
edge or 4dp after the navigation icon, and `centerTitle: true` centers it.
On iOS a plain `Text` title uses the system's title rendering, which UIKit
places itself.

#### `AppBar.titleSpacing`

The gap on the **leading side** of a custom-widget title, in points
(Flutter's field name). `double?`. `null` (default) → each platform keeps its
own spacing, exactly as before the knob existed: iOS 26 uses the bar's
standard 10pt hop after the leading/back item (16pt from the edge with
neither); Android places the title flush after the nav icon (12dp edge inset
with none). Set it to control that gap precisely:

```dart
AppBar(
  centerTitle: false,
  titleSpacing: 4, // logo sits 4pt after the leading menu button
  leading: menuButton,
  title: logo,
)
```

> **Note:** ignored on iOS 18 and older. Apple's bar places the title there
> and enforces its own minimum spacing between bar items, so the value can't
> be honored. On iOS 26 and Android the framework places the title itself,
> so it can.

Plain `Text` titles always use the native title rendering and ignore it.

#### Morphing bar buttons (iOS 26, `AppBar.ios`)

On iOS 26, a bar built from native features (a title and subtitle, text
or widget, actions, a bar colour or none) is hosted on the **system
navigation bar**, where its actions are real system bar buttons, and bar
buttons **morph between screens** on push/pop: buttons that persist
glide to their new place, related ones blur-merge into a single capsule,
and the rest dissolve. The transition is the system's own and matches
buttons automatically; popping plays it in reverse. A plain
[large title](#large-title--the-see-through-bar-ios-26) and the search
field under it are the system's own there too. A bar that uses
something the system bar has no place for (a badge on an action, a menu
on a button you draw yourself, a search field without a large title,
`brightness`, `titleSpacing`, `actionsPadding`, `toolbarHeight`) is
hosted on the standard per-screen bar instead. A drawer keeps the system
bar on the app's first screen:
there the drawer is the native one, which slides the whole screen aside
with its navigation bar, so the buttons morph on every push and pop. A
screen pushed on top with a drawer of its own keeps the standard bar.

The two hosts serve different intents: the system bar is the one to use,
morphing included, and the standard bar carries the few features above
for the screen that needs one of them.

`AppBar(ios: AppBarIOSConfig(systemBar: true/false))` selects the host
explicitly. Asking for the system bar with a feature it cannot express
keeps the screen on the standard bar, and the console says which feature,
once per screen. A bar's host is fixed for the screen's lifetime, so a bar
whose feature set changes across rebuilds should pin it (`false` keeps
the screen on the standard bar); a rebuild that would change the host is
reported on the console and the host stays.

On a system-hosted bar:

- every action becomes a bar item: a `BarButtonItem` with an SF-symbol
  `icon` or a `title` is the platform's own bar button (a text one is
  styled by `titleStyle` when you set one and by the system otherwise),
  a `SizedBox(width:)` splits capsules, and any other widget rides in its
  own capsule as a custom view, resizing with its content; a widget in
  `leading` does the same on the left and takes the place of the back
  button; `actionsGlassBackground: false` removes the capsules;
- **adjacent actions share one glass capsule** (the system default), and a
  `SizedBox(width: 8)` between actions splits them into separate capsules,
  12pt apart whatever its width (a bar that is not system-hosted already
  gives every action its own capsule, the same 12pt apart);
- `BarButtonItem(prominent: true)` renders the **filled, tinted capsule**
  (the bar's primary action; tint from `titleStyle.color`);
- any title: a plain `Text` is the bar's own title, with its own colour,
  size and weight if you style it, and a widget title
  (an avatar beside a name and a status line, say) rides in the bar's
  title slot, centred, or at its start with `centerTitle: false`, the
  chat screen shape;
- `backgroundColor` works as on any bar: none is the clear bar, a
  translucent colour the frosted bar, a solid colour the opaque bar, and
  the buttons keep their capsules and morph on each; the other bar
  styling fields (`brightness`, `titleSpacing`, `actionsPadding`,
  `toolbarHeight`) keep a screen on the standard bar.

**A title in a capsule.** The system draws a bare title. Set
`titleGlassBackground: true` and the title, with its subtitle, sits in a
glass capsule of its own, in the same fonts the bar gives a bare title;
the buttons keep morphing.

```dart
AppBar(
  title: const Text('Today'),
  subtitle: const Text('15:10'),
  titleGlassBackground: true,
  actions: [BarButtonItem(icon: 'ellipsis', onPressed: _more)],
)
```

```dart
// Screen A: camera and a green ⊕ in separate capsules.
AppBar(
  title: const Text('Chats'),
  actions: [
    BarButtonItem(icon: 'camera.fill', onPressed: _camera),
    const SizedBox(width: 8),
    BarButtonItem(
      icon: 'plus',
      prominent: true,
      titleStyle: const TextStyle(color: Color(0xFF30D158)),
      onPressed: _compose,
    ),
  ],
)

// Screen B: one shared capsule; pushing A → B merges camera+⊕ into it.
AppBar(
  title: const Text('Saved Messages'),
  subtitle: const Text('You'),
  actions: [
    BarButtonItem(icon: 'video.fill', onPressed: _call),
    BarButtonItem(icon: 'chevron.down', onPressed: _callOptions),
  ],
)
```

iOS 18 and older and Android always use their regular bar, with no morph.
Demo: playground → Liquid Glass → Morphing Buttons.

### Custom widgets in `AppBar.title` and `AppBar.actions`

Both slots accept **any widget tree**, not just `Text`. Use this when you need an avatar + name + status row in the title, or a non-text trailing action.

| Slot | Where it renders | How it sizes |
|---|---|---|
| `title` | Immediately after the back button (left-aligned on both iOS and Android, with the same look) | Intrinsic content size, capped at the **leftover width** between back button and actions (bar items always win, which is the UIKit/Toolbar rule) |
| `actions[last]` | Trailing edge with 16dp end-padding | Intrinsic content size |

- The framework adds **no leading padding** between the back button and the `title` widget. Add your own `SizedBox(width: …)` at the start of the widget if you want more breathing room.
- **Crowded bars degrade gracefully on their own.** When actions crowd the bar, the title is re-laid at the leftover width (never overlapped), and content that still doesn't fit **fades out at the slot edge**, with no requirements on your widget. Optionally, wrap the text part in `Flexible` with `maxLines: 1, overflow: TextOverflow.ellipsis` to get true truncation ("Li…") instead of the fade.
- Custom `actions` widgets need **no internal padding**, because the bar provides the default spacing natively (the iOS 26 capsule grows around your widget; pre-26/Android use their own bar metrics). Wrapping in `Padding` still works and adds to the default. See [Right bar buttons](#right-bar-buttons-appbaractions).

```dart
AppBar(
  backgroundColor: Colors.black,
  title: Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.asset('assets/avatar.jpg', width: 38, height: 38, fit: BoxFit.cover),
      ),
      const SizedBox(width: 10),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(children: [
            Text('Lisa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 4),
            Icon(CupertinoIcons.checkmark_seal_fill, color: Colors.blue, size: 16),
          ]),
          Text('Online', style: TextStyle(color: Colors.green, fontSize: 12)),
        ],
      ),
    ],
  ),
  actions: [
    BarButtonItem(
      title: 'ScrollTo #2',
      titleStyle: const TextStyle(color: Colors.blue, fontSize: 17),
      onPressed: _scrollToTop,
    ),
  ],
)
```

For a classic blue system-style text button, use a `GestureDetector` wrapping a `Text` styled with the system blue (`Color(0xFF007AFF)`).

### Keyboard avoidance in `Scaffold`

`Scaffold` in dartnative handles keyboard avoidance without resizing the layout, which is different from Flutter's resize semantics. Here's what you need to know.

#### How it works

**Only the `bottomInputBar` rides the keyboard.** A `bottomNavigationBar` stays at the bottom and the keyboard covers it, the way a native tab bar does on both platforms and the way Flutter's `Scaffold` behaves too. Put a composer in `bottomInputBar` when it must stay above the keyboard.

**iOS.** The `bottomInputBar` and the body ride the keyboard's **own** animations for show, hide, and rotation, the way Apple Messages' input bar does. That makes the avoidance rotation-proof: iOS 26 dismisses and re-presents the keyboard around a rotation, and anything driven from keyboard notifications visibly drops and rises in that gap, while DartNative's views stay glued above the keyboard.

When the focused field is in the **body** (a form, not a chat), the body is lifted by exactly the amount the field is obscured. The lift is demand-driven: a field that already has clearance above the keyboard doesn't move at all, and the body's bottom edge never rises past the keyboard's top.

**Android** lifts the body the same demand-driven way.

**The gap above the keyboard differs by where the field lives, and this is
the current, deliberate behaviour.** A field inside a bottom bar rides the
keyboard directly: on iOS 26 the bar keeps a small distance above the
floating keyboard (4 points, which the bar's own padding adds to, so a
bar with 8 points of padding puts its field 12 above the keyboard as
Messages does), and elsewhere the only visible space is the bar's own
padding. A field in the body is lifted with a clearance the framework adds
(16 points on iOS, 8dp on Android), so it floats a little higher. Native
apps behave the same way: a chat input bar sits close to the keyboard
while a scrolled form field gets breathing room. If the two ever need to look the same on a
screen, the knob is that screen's bar padding, not the framework. Revisit
only if a real screen makes the difference look wrong.

```
┌──────────────────────┐      ┌──────────────────────┐
│      AppBar          │      │      AppBar          │  ← stays at top
├──────────────────────┤      ├──────────────────────┤
│                      │      │   body (lifted)      │  ← moves up
│       body           │  →   │                      │
│                      │      │  ┌────────────────┐  │
│                      │      │  │ bottomInputBar │  │  ← lifted by keyboard
├──────────────────────┤      │  └────────────────┘  │
│   bottomInputBar     │      └──────────────────────┘
└──────────────────────┘      ◄── keyboard ──────────►
```

The `AppBar` always stays at the top and is never moved.

#### Why not resize (Flutter semantics)?

| Aspect | Keyboard-attached (dartnative) | Resize (Flutter) |
|---|---|---|
| **Animation curve** | ✅ **100% native**: the views ride the keyboard's own animation. | ❌ Would need custom Dart-driven animation that never fully matches the native curve. |
| **Performance** | ✅ **Almost free**: no layout pass on any keyboard frame. | ❌ Requires full Yoga re-layout + native `setFrame`/`layoutParams` on every keyboard animation frame. |
| **Content reflow** | ❌ No reflow, but not needed for lists / scroll views. The scroll view handles its own content. | ✅ Content reflows, which is helpful for text-heavy layouts. |
| **Rotation with keyboard open** | ✅ The views stay glued through the iOS 26 keyboard dismiss/re-present cycle. | ❌ Relayout races the keyboard's hide/show notifications. |

**The keyboard-attached approach was chosen because it provides native-quality keyboard animation at zero performance cost.** Most screens (`ListView`, `FastList`, `CustomScrollView`) don't need content reflow, because the scroll view handles resizing its viewport naturally.

#### Required: use `appBar` and `bottomInputBar` fields

For keyboard avoidance to work correctly, you **must** use the dedicated `Scaffold` fields:

```dart
Scaffold(
  appBar: AppBar(title: const Text('Chat')),     // ✅ sticks at top
  body: _buildList(),                               // ✅ moves up when keyboard opens
  bottomInputBar: _BottomBar(...),                  // ✅ lifted by keyboard
)
```

❌ **Do not** embed the app bar or input bar inside `body`:
```dart
// Wrong: keyboard avoidance will not work
Scaffold(
  body: Column(children: [
    AppBar(title: const Text('Chat')),   // ❌ will move up with body
    _buildList(),
    _BottomBar(...),        // ❌ will be double-lifted
  ]),
)
```

**Why?** The `Scaffold` attaches exactly the `body` and `bottomInputBar` to the keyboard. Widgets inlined in `body` move with the body as a whole: an inlined app bar leaves the screen top, an inlined input bar gets the body's lift instead of its own.

#### `resizeToAvoidBottomInset`

`Scaffold` accepts `resizeToAvoidBottomInset` (default `true`). When set to `false`, the body does not move when the keyboard opens. Use this for full-screen layouts that manage keyboard themselves (e.g. a camera preview). You can change it at any time, as in Flutter: turned on while the keyboard is open, the body moves up at once; turned off, it goes back down, and a `bottomInputBar` keeps riding the keyboard.

## Controls

### Android extras: the `android:` setting

Some widgets take an optional `android:` setting, carrying options that only
exist on Android, because Material offers dials iOS has no equivalent for. It adjusts
the control you already have; it never changes which control you get.

```dart
Slider(value: v, onChanged: f)                              // Material 3, as Google ships it
Slider(value: v, onChanged: f,
       android: const AndroidSliderStyle(trackHeight: 24))  // ...with a thicker track
```

Anything you leave out keeps Google's own value, and the setting is ignored on
iPhone, so it never needs a platform check.

Takers: `Slider`, `Switch`, `LinearProgressIndicator`, `CircularProgressIndicator`.

#### Why is there no `ios:`?

Apple exposes almost nothing to configure. A `UISwitch` gives you its state and
two colours, which the ordinary parameters already cover. Material is a styling
system: its slider alone has around twenty settings. Those need somewhere to
live, and that is `android:`.

If Apple ever exposes something with no Android equivalent, it gets an `ios:`
setting in the same shape, named after the feature rather than the iOS version.

| Widget | Status | Notes |
|---|---|---|
| `ElevatedButton` | ✅ | A `Button(variant: ButtonVariant.elevated)`: on Android Material's elevated button, the light surface colour with the label in the theme colour and a soft shadow, as in Flutter; on iPhone a filled button |
| `TextButton` | ✅ | A `Button(variant: ButtonVariant.plain)` |
| `OutlinedButton` | ✅ | A `Button(variant: ButtonVariant.bordered)` |
| `FilledButton` / `FilledButton.tonal` | ✅ | A `Button(variant: ButtonVariant.filled)`, or `tinted` for `.tonal` |
| `.icon` constructors | ✅ | `ElevatedButton.icon`, `TextButton.icon`, `OutlinedButton.icon`, `FilledButton.icon` and `FilledButton.tonalIcon` take an `icon` (an `Icon`) and a `label` (a `Text`), the icon on the leading side. `styleFrom(iconColor:)` colours the icon apart from the label, as in Flutter |
| `Icon` | ✅ | Takes an icon from `MaterialIcons` (Google's) or `CupertinoIcons` (Apple's), and a release app keeps only the icons it uses. `size`, `color`, `semanticLabel`. `Icons` is Flutter's name for `MaterialIcons`: it works, for code that comes from Flutter, but write `MaterialIcons` in a DartNative app. See [Icons](#icons). In a box larger than itself, such as a `SizedBox` with only a width, the icon stands in the middle, as in Flutter. A glyph of your own icon font that is wider than its box is drawn whole, past the box's end, as in Flutter. |
| `IconTheme` / `IconThemeData` | ✅ | Gives the icons below it the colour and size they take when they give none, as in Flutter: `IconTheme(data: IconThemeData(color:, size:), child:)`, `IconTheme.merge` and `IconTheme.of`. An icon's own `color` or `size` wins, and an icon in a `WidgetSpan` takes the theme too. With no colour given anywhere above, an icon draws in the platform's own icon colour, and `IconTheme.of(context).color` gives the theme's `colorScheme.onSurface`. A button's icon takes the button's colour, as in Flutter. |
| `DefaultTextStyle` | ✅ | The style the text below it takes for what it leaves unset, as in Flutter; `DefaultTextStyle.merge(style:, child:)` replaces only the fields you give. |
| `IconButton` | ✅ | 48×48 minimum hit target (Flutter `kMinInteractiveDimension` parity); `tooltip` names the button, as `Tooltip` does. VoiceOver and TalkBack read it as a button, named by its `tooltip` or its icon's `semanticLabel`, and dimmed without `onPressed`. On Android a press draws the platform's ripple, the circle a toolbar's icons draw under the finger |
| `Tooltip` | ✅ | A text that names its child, on the platform's own tooltip: `message`, or `richMessage` shown as plain text, and `excludeFromSemantics`. On Android (8 and later) the system tooltip shows on a long-press, and when a mouse pointer rests on the child. On iPhone and iPad the system tooltip shows when a trackpad or mouse pointer rests on the child; a long-press on the touch screen shows nothing, as in iOS apps, except with an accessibility text size, where it shows the text enlarged, as the system bars do. VoiceOver and TalkBack read the text: as the child's name when it shows no text of its own, such as an icon, and after its text otherwise. If your design needs a bubble on every long-press on iPhone too, build your own from `GestureDetector` and a `Stack`, as you would in Flutter |
| `Semantics` | ✅ | Describes its child to VoiceOver and TalkBack, as in Flutter: `label`, `value`, `hint`, `button`, `header`, `image`, `selected`, `enabled`, `excludeSemantics`, `onTap`, `onLongPress`, `onTapHint` and `onLongPressHint`, and `link` on iPhone. `identifier` names the element for UI tests, as in Flutter: XCUITest finds it by `accessibilityIdentifier` on iPhone, UI Automator by resource-id on Android. Screen readers never read it, and a `Semantics` with only an `identifier` changes nothing they read: a list keeps its rows, and a `Semantics` inside or around it keeps its description. A hidden element (`ExcludeSemantics`) has no name. The child becomes one element, read as its label followed by the text it shows (unless `excludeSemantics`), then its value and hint; text that changes inside it is read as it is now. A double tap runs `onTap`, or taps the child, so a `GestureDetector` inside works as it does for a finger. `onLongPressHint` names the long press: on iPhone an action in VoiceOver's actions list, on Android TalkBack's "double-tap and hold to …". `onTapHint` is TalkBack's "double-tap to …"; VoiceOver has no such hint. `checked` makes a checkbox, read as checked or not; with `inMutuallyExclusiveGroup` a radio button. `toggled` makes a switch, read as on or off. VoiceOver reads a checkbox as a switch too, as Flutter's does on iPhone, and a radio button as a button that is selected when checked. `liveRegion` reads out a change to what the element says, such as a status line: TalkBack reads it politely, and VoiceOver announces the new text after what it is reading (also when the element first appears, as Flutter does on iPhone). `customSemanticsActions` adds actions the screen reader offers on the element, each a `CustomSemanticsAction` with the callback it runs, for what a finger does with a drag or a swipe, such as moving a row or deleting it: on iPhone in VoiceOver's actions (swipe up or down), on Android in TalkBack's actions menu. `onIncrease` and `onDecrease` make the element adjustable, like a slider: VoiceOver raises and lowers it with a swipe up or down, TalkBack with its adjust gestures, and the new `value` is read right after. `onDismiss` runs on VoiceOver's escape (a two-finger scrub) and on TalkBack's Dismiss action, for a banner or a popup the user can close. On iPhone (iOS 17 and later), UI tests walk only what a user can reach: a widget that only places its children (a padding, an alignment, a row) is not listed, so XCUITest does not show it as an "Other" element, and a UI test sees a text's line breaks as spaces. A screen with no navigation bar shows none to a UI test. Give a view an `identifier` to find it. VoiceOver reads the app as before |
| `MergeSemantics` | ✅ | Reads its child as one element: the text and the roles of everything in it, so a row of a label and a switch is one stop that reads the switch's state, and a double tap toggles the switch |
| `ExcludeSemantics` | ✅ | Hides its child from VoiceOver and TalkBack, for a decoration or text another element already reads; `excluding: false` shows it |
| `NativeButton` | ✅ | `UIButton.Configuration`: filled, tinted, gray, bordered, plain. For new DN code, prefer `Button` directly. |
| `InteractiveViewer` | ✅ | Pinch to zoom and drag to pan a child, run natively with no work in Dart while the fingers move: on iPhone a scroll view that zooms, with the system's bounce; on Android a zoom container with Android's fling. The viewer fills its space and the child is laid out at the viewer's size; zoomed out, the child stays centred. `minScale`, `maxScale`, `panEnabled`, `scaleEnabled`, `boundaryMargin`, `clipBehavior`. There is no `TransformationController`: the zoom stays in the native view. To start again at 1x, give the viewer a new `key`. |
| `GestureDetector` | ✅ | The full gesture surface, all wired to native recognizers: taps (`onTap`, `onDoubleTap`, `onLongPress`, `onTapDown`, `onTapUp`, `onTapCancel`), pan (`onPanStart/Update/End`), axis-locked drags (`onHorizontalDragStart/Update/End`, `onVerticalDragStart/Update/End`) and pinch (`onScaleStart/Update/End`, with focal point and scale factor; the end velocity is how fast the scale was changing as the fingers lifted). Drag and tap details carry both `globalPosition` and `localPosition`, so scrubbers, trim handles and pinch-zoom UIs are all buildable in Dart. The tap callbacks come in Flutter's order and with its timing: `onTapDown` as the finger lands when nothing else could take the touch, and after 100 ms (or with the tap, for a quick one) inside a scroll view or beside another gesture, so a quick swipe over a list reports no tap at all; then `onTapUp` and `onTap` when it lifts, or `onTapCancel` instead when the press moves away, a scroll or a drag takes it, or it becomes a long press (before `onLongPress` runs); never `onTapCancel` after a tap. With `onDoubleTap` as well, `onTap` waits for the double-tap time, as in Flutter: a single tap runs it once no second tap can follow, and a double tap runs only `onDoubleTap` (and `onTapCancel` when `onTapDown` already ran). Each callback runs as the latest build has it, and a press carries on when a callback rebuilds the child as another widget, such as an `Opacity` or a `Transform.scale` around it while it is pressed. Of nested detectors the innermost takes the tap, and the outer ones get `onTapDown` and `onTapCancel`, as in Flutter. Unlike Flutter, a `GestureDetector` around an `IgnorePointer` still takes taps on its area: put the `IgnorePointer` around the detector to switch its taps off. A detector around a platform control (a text field, a button, a switch, a check box, a radio, a slider) leaves the control's touches to the control. A tap is silent on Android, as Flutter's `GestureDetector` is; `InkWell`, `ListTile` and `IconButton` play the system click sound. A double tap with VoiceOver or TalkBack runs `onTapDown`, `onTapUp` and `onTap`. `HitTestBehavior.translucent` works as in Flutter: where the detector's child draws nothing under the finger, the widgets behind it are reached too, and a tap or a long press goes to the frontmost one that handles it. A drag or a scroll behind a translucent detector is not reached |
| `Listener` | ✅ | Reports every touch on its box: `onPointerDown`, `onPointerMove` (with `delta`), `onPointerUp` and `onPointerCancel`, with `position` on the screen, `localPosition` in the box and a `pointer` number for each finger. It keeps reporting while a scroll view or a detector takes the touch, and takes touches anywhere in its box, as `GestureDetector` does. On Android, a scroll view that contains it and takes over the drag ends its touch with `onPointerCancel` |
| `InkWell` | ✅ | `onTap`, `onDoubleTap`, `onLongPress`, `onTapDown`, `onTapUp`, `onTapCancel`, with the platform's press feedback: the ripple of a Material list item on Android, in `splashColor` when set, and the grey highlight of a table row on iPhone, in `highlightColor` when set. A transparent colour turns that platform's feedback off; `borderRadius` rounds it. Without a callback it draws no feedback, as in Flutter. It needs no `Material` around it |
| `Checkbox` | ✅ | `UIButton` + SF Symbols; tristate supported |
| `DropdownButton` | ✅ | The platform's own picker for one of a few values, in place: on iPhone a button showing the current item that opens the system menu anchored to it, the current item checked; on Android Material's outlined exposed dropdown menu, as wide as its widest item, `hint` inside the box while there is no `value`, never on its edge, as in Flutter. `value`, `items` (`DropdownMenuItem(value:, child: Text(...))`), `onChanged`, `hint`, `isExpanded`, `style`. It keeps showing `value` until a rebuild changes it, as in Flutter. |
| `Radio<T>` | ✅ | `UIButton` + SF Symbols on iPhone, Material 3's radio button on Android, matching the checkbox beside it |
| `Switch` / `CupertinoSwitch` | ✅ | `UISwitch` on iPhone, Google's Material 3 switch on Android, with nothing to turn on. The colour parameters work on both, except `activeThumbColor` on iPhone, where the knob has one colour in both states (`inactiveThumbColor`). `android: AndroidSwitchStyle(checkIcon: true)` adds the tick mark inside the knob |
| `Slider` / `CupertinoSlider` | ✅ | `UISlider` on iPhone, Google's Material 3 slider on Android, which has a slim upright handle with a gap either side and a dot at the end. Size it with `android: AndroidSliderStyle(...)`: `trackHeight`, `thumbWidth`, `thumbHeight`, `thumbTrackGap`, `stopIndicatorSize`, `trackCornerSize` (all in dp; set the last three to 0 for a plain bar). Colors resolve Flutter's way: the widget's `activeColor`/`inactiveColor`/`thumbColor` win, else the ambient `SliderTheme(data: SliderThemeData(...))` supplies `activeTrackColor`/`inactiveTrackColor`/`thumbColor` (reactive, so sliders restyle when the theme changes). Slider geometry stays native: `SliderThemeData`'s shape classes compile for source compatibility but the track and thumb shapes are the platform's own (`android:` is the geometry knob). From iOS 26 the iPhone slider moves with the system's own elastic motion: after a fast drag `onChanged` can report values a little past the finger and back, and lifting the finger can bring the value back to where it was just before; `onChangeEnd` gives the value it settles on. Every iOS slider behaves this way, in any app |
| `CircularProgressIndicator` | ✅ | `UIActivityIndicatorView` on iPhone. On Android, `android: AndroidProgressIndicatorStyle(wavy: true)` gives Google's wavy spinner Without a colour it is the system's grey spinner. |
| `LinearProgressIndicator` | ✅ | `UIProgressView` on iPhone, Google's Material 3 bar on Android (rounded ends, a gap before the dot at the end). `value` 0.0–1.0, or `null` while you don't know how long it takes: a segment slides along the bar on iPhone, Material's moving bar on Android. `android: AndroidProgressIndicatorStyle(wavy: true)` for the wave. Without colours it is the system's blue bar on the system's grey track. |
| `Dismissible` | ✅ | Flutter's widget: drag the child away and `background` shows in the space it leaves (`secondaryBackground`, when set, for a drag towards the start or up). Released past its threshold (40% of its width by default, `dismissThresholds` per direction) or flung, it slides off; `confirmDismiss` can still keep it, and it slides back. Then it closes up over `resizeDuration` and `onDismissed` is called: remove the item there. `direction`, `movementDuration`, `crossAxisEndOffset`, `onUpdate`, `onResize` and `behavior` work as in Flutter. It works in a `ListView`, a `FastList` or anywhere else; give it a key that names the item, not its position. As in Flutter, screen readers get no named action for the swipe: put a `Semantics` with `customSemanticsActions` around the `Dismissible`, such as a Delete action that removes the item |

---

## Platform Services

| API | Status | Notes |
|---|---|---|
| `SystemChrome.setPreferredOrientations` | ✅ | Per-screen orientation lock. Lock in `initState()`, unlock in `dispose()`. |
| `WidgetsFlutterBinding.ensureInitialized()` | ✅ | Returns `WidgetsBinding.instance`, as in Flutter. |
| `SystemChrome.setSystemUIOverlayStyle` | ✅ | Status bar text: `SystemUiOverlayStyle.light` (white) or `.dark` (dark). Until you set a style, the status bar icons on Android follow the app's look, dark in light mode and light in dark mode, as in Flutter. `systemNavigationBarContrastEnforced: true` lets Android draw its own shade behind a transparent navigation bar (Android 10 and later, three-button navigation); by default DartNative draws none, so `false` is what you get without it. |
| `AnnotatedRegion<SystemUiOverlayStyle>` | ✅ | Sets the status bar style while it is the most recently added region: a pushed screen with its own region takes the bars, and the style of the screen beneath comes back when it is popped. |
| `SystemChrome.defaultStyle` | ✅ | App-level default chrome (assign once in `main()`): every pushed screen starts from it; a screen overrides via `setSystemUIOverlayStyle` in `initState`, and the Navigator restores the previous style automatically when the screen pops, however the user goes back, so no dispose cleanup is needed. A style set over a screen that chose none ends with the pop. |
| `SystemChrome.setEnabledSystemUIMode` | ✅ | `.edgeToEdge` (bars shown), `.immersive` (hidden, a swipe from an edge brings them back), `.immersiveSticky` (hidden, a swipe shows them for a moment). On Android the status and navigation bars hide together, as in Flutter; on iOS the status bar. |
| `Clipboard` | ✅ | Flutter's call shapes: `Clipboard.setData(ClipboardData(text: ...))` writes, `Clipboard.getData(Clipboard.kTextPlain)` reads (returns `null` when the clipboard holds no text; plain text is the only format). On iPhone, reading the clipboard from code makes the system show the user a short notice, for example "YourApp pasted from Safari", and it may first ask their permission. The clipboard can hold private data like passwords, so no app can read it silently. Read when the user asked to paste, not in the background. |
| `DynamicColor` (Material You) | ✅ | `DynamicColor.colorScheme(brightness:)` builds the M3 `ColorScheme` from the device's wallpaper-derived palette (Android 12+); `DynamicColor.corePalette()` exposes the raw five tonal palettes. Returns `null` where there's no device palette (iOS, Android < 12): theme from your own colours, `scheme ?? fallback`. |
| `SearchBar` | ✅ Android · iOS | The M3 search app bar: the docked search pill expands into the native full-screen search surface (the system morph, back and keyboard handling are the platform's own). `hintText` (per the M3 spec, always include the word "Search", plain or scoped like "Search inbox"), `onChanged` streams the query as the user types, `onSubmitted` fires on the search action, `onClosed` fires when the user leaves search with the platform's own control (Cancel on iOS, the back arrow on Android) so a "search is open" flag in your state can follow it, and `suggestions` is your own widget tree rendered live inside the expanded surface. The field's clear control is a text change: the query became empty, so `onChanged` reports an empty string. `backgroundColor` recolors the search field itself (defaults to the neutral field grey, the same on both platforms), and `surfaceColor` the active search surface: on Android the expanded search screen (defaults to the screen background), on iOS the suggestions overlay shown while searching. Place it in the body for in-content search, or pass it to **`AppBar.searchBar`** to make the bar region itself the search pill, either alone (the home-page look) or between `leading` and `actions` (the Gmail look). Expanding covers the whole bar and restores it on collapse automatically, and the bar's `title` steps aside while the pill is present and returns when you remove it. Next to an `AppBar.largeTitle` on iOS 26 it is the system's search field under the large title, which folds away as you scroll. On iOS the same widget is a real `UISearchBar` and search happens in place, following the App Store pattern: the field stays where it is (in the bar with `AppBar.searchBar`, between the back button and your actions), Cancel appears beside it, the rest of the bar steps aside so the field takes the full width, and your `suggestions` tree overlays the content while typing. Cancel puts everything back, animated. One widget, both platforms' native search. |
| `SystemChrome.setStatusBarColor` | ✅ | Status bar background color. Pass a `Color` or `null` to remove the overlay. |
| `SystemChrome.setNavigationBarColor` | ✅ | Bottom safe-area background color. Pass a `Color` or `null` to remove the overlay. |
| `WidgetsBinding.instance.addPostFrameCallback` | ✅ | Runs after the next frame, as in Flutter: sizes and scroll extents read there are the laid-out ones. Its time stamp is that frame's, as in Flutter. `SchedulerBinding.instance.addPostFrameCallback` and `SchedulerBinding.instance.currentFrameTimeStamp` work as well. |
| `WidgetsBinding.instance.platformDispatcher.accessibilityFeatures` | ✅ | The accessibility settings in effect, as in Flutter, iOS Reduce Motion (`reduceMotion`) included. `WidgetsBindingObserver.didChangeAccessibilityFeatures` is called when one changes. |
| `DartNativePerformance.addFrameTimingCallback` | ✅ | Per-frame timing from the display. Import from `dartnative`. |
| `getApplicationDocumentsDirectory()` | ✅ | Synchronous `String`; replaces `path_provider`. Import from `dartnative_path_provider`. |

---

## System UI

| Widget / API | Status | Notes |
|---|---|---|
| `showAlert()` | ✅ | `UIAlertController`; on a screen with a forced `brightness` the alert takes it too. Opened from inside a sheet, it appears on top of the sheet. On Android, Back or a tap outside closes it and the Future gives -1. A text field that has the keyboard gives it up while the alert is up and has it back, the caret where it was, once the code that awaits the answer has run; if that code leaves the screen (`Navigator.pop`) or moves the focus itself, the keyboard stays closed, so a "Discard changes?" alert can close the screen without the keyboard coming back up |
| `showActionSheet()` | ✅ | iOS: `UIAlertController` action sheet. Android: `ModalBottomSheet`, which opens a `showModalBottomSheet` panel with rounded corners and dim background. Opened from inside a sheet, it appears on top of the sheet. A field's keyboard is handled as for `showAlert()`. |
| `showModalSheet()` | ✅ | Native detent sheet (`UISheetPresentationController`, iOS 15+): `SheetDetent.medium`/`large`/`adaptive`/`fitContent`, native spring physics, swipe-to-dismiss, the grabber on `showDragHandle: true`. `fitContent` sizes to the measured content height, floating in from the edges on iOS 26 as the platform's partial sheets do (iOS 15 presents it as a bottom overlay). Returns `Future<T?>` resolved by `Navigator.pop(context, value)`. On Android every detent is Material's modal bottom sheet: `fitContent` sized to its content, `medium` and `adaptive` at half height, `large` at full height. An optional `SheetHeader` declares the header; by default it lowers to real bar items on the sheet's own navigation bar, and adjacent trailing actions share one Liquid Glass capsule. A `PopScope` inside works as it does on a screen: `canPop: false` keeps it up against the swipe, the scrim tap and the system back, and `onPopInvokedWithResult` hears every attempt and every close, with the result passed to `Navigator.pop`, before the Future completes. Opened from inside a sheet, it appears on top of the sheet. `isDismissible: false` keeps it up when the dim is tapped, and `enableDrag: false` when it is dragged, as in Flutter; a pop and the system back still close it. |
| `showModalBottomSheet()` | ✅ | Content-sized bottom sheet with a dim background and dismiss-on-tap outside: the system sheet on iOS 16 and later, floating in from the edges on iOS 26, and Material's bottom sheet on Android; `showDragHandle: true` adds the drag handle (off by default, as the platform's own sheet). Without a colour it wears the system's sheet material on iOS and Material's sheet surface on Android; the dim is the platform's own, and `dimOpacity` changes it where the framework draws it, on Android and iOS 15. The parent screen stays visible behind the dim on both platforms. A `PopScope` inside works as it does on a screen: `canPop: false` keeps it up against the swipe, the scrim tap and the system back, and `onPopInvokedWithResult` hears every attempt and every close, with the result passed to `Navigator.pop`, before the Future completes. `isDismissible: false` keeps it up when the dim is tapped, and `enableDrag: false` when it is dragged, as in Flutter; a pop and the system back still close it. A field of the screen below that has the keyboard gives it up while this is up and has it back as for `showAlert()`. A field inside the sheet takes the keyboard as usual, and the field below has it back once the sheet is gone. |
| `showDialog()` | ✅ | **Centered** modal dialog hosting a full dartnative widget tree (the centered sibling of `showModalBottomSheet`). It is for **custom** dialogs, such as styled inputs, forms or a branded layout. `showAlert()` is for plain title/message/buttons only. On iOS the card is the alert's own look when no colour is set: Liquid Glass on iOS 26, the system material before, 320pt wide with the alert's rounded corners, and its content gets that width, so a `Column`'s children and `Expanded` fill the card; `ios: DialogIOSConfig(glass: false)` gives a solid card in the platform's dialog colour, and `backgroundColor` a solid card in yours. On Android it is Material's dialog surface. A `PopScope` inside works as it does on a screen: `canPop: false` keeps it up against the swipe, the scrim tap and the system back, and `onPopInvokedWithResult` hears every attempt and every close, with the result passed to `Navigator.pop`, before the Future completes. `barrierDismissible: false` keeps it up when the dim is tapped, as in Flutter; a pop and the system back still close it. |
| `showDatePicker()` | ✅ | `UIDatePicker` in a sheet sized to the picker on iPhone, the Material date and time pickers on Android; date, time, dateAndTime, countDown. `initialDate` is the date it opens on; `firstDate` and `lastDate` bound what can be picked, and the days outside are greyed out (on Android the time step of dateAndTime is not bounded). A picked date is the start of its day, as in Flutter. `confirmText` labels the confirm control; unset, each platform shows its own (the checkmark capsule on iOS 26, "Done" on earlier iOS, "OK" on Android). Opened from inside a sheet, it appears on top of the sheet. `locale:` shows the picker in that language instead of the phone's, as in Flutter: month and weekday names and digits (on Android the picker's title and buttons too), right to left for Arabic or Hebrew (on Android in an app that declares right-to-left support, `android:supportsRtl`). It takes Flutter's `Locale`: `import 'dart:ui' show Locale;`, or the one from `dartnative_intl` 1.0.2 and later. `showDateRangePicker` takes it too A field of the screen below that has the keyboard gives it up while this is up and has it back as for `showAlert()`. |
| `showDateRangePicker()` | ✅ | Returns a `DateTimeRange`, as in Flutter, with `initialDateRange`, `firstDate`, `lastDate` and `confirmText`. On Android it is Material's date range picker. iOS has no range picker, so it uses two date pickers: one for the start date and one for the end date. `fieldStartLabelText` and `fieldEndLabelText` name them ("Start" and "End" by default). Opened from inside a sheet, it appears on top of the sheet A field of the screen below that has the keyboard gives it up while this is up and has it back as for `showAlert()`. |
| `showColorPicker()` | ✅ iOS | The system colour picker, with `initialColor`, `supportsAlpha` and `title`; `onChanged` follows the colour while the user picks. Returns `Future<Color?>`, which completes with the chosen colour however the picker closes: the close button, a swipe down, or after the eyedropper. Opened from inside a sheet, it appears on top of the sheet. Android has no system colour picker, so there it completes with `null` and shows nothing: check `Platform.isIOS` before offering it, or offer your own picker on Android A field of the screen below that has the keyboard gives it up while this is up and has it back as for `showAlert()`. |
| `showMediaPicker()` | ✅ (plugin) | From `dartnative_media_picker`, which replaces `image_picker`: the system photo picker; images, videos, multi-select. Returns `Future<List<MediaFile>>`. |

### `showMediaPicker`: replacing `image_picker`

Add `dartnative_media_picker` to your pubspec in place of the `image_picker` package, and import it next to `dartnative.dart`:

```dart
// ✗ Flutter: remove from pubspec and delete this import
import 'package:image_picker/image_picker.dart';

// ✓ dartnative
import 'package:dartnative/dartnative.dart';
import 'package:dartnative_media_picker/dartnative_media_picker.dart';

// Single image
final files = await showMediaPicker();
if (files.isNotEmpty) print(files.first.path);

// Multi-image (unlimited)
final files = await showMediaPicker(
  type: MediaPickerType.images,
  maxSelection: 0,   // 0 = no limit
);

// Video
final files = await showMediaPicker(type: MediaPickerType.videos);
```

| Flutter `image_picker` | dartnative |
|---|---|
| `ImagePicker().pickImage(source: ImageSource.gallery)` | `showMediaPicker()` |
| `ImagePicker().pickMultiImage()` | `showMediaPicker(maxSelection: 0)` |
| `ImagePicker().pickVideo(...)` | `showMediaPicker(type: MediaPickerType.videos)` |
| Returns `XFile?` | Returns `Future<List<MediaFile>>` |
| `xFile.path` | `mediaFile.path` (absolute path to app temp dir) |

`MediaFile` fields: `path` (absolute), `name` (original filename e.g. `IMG_0042.HEIC`), `type` (`"image"` or `"video"`).

> **Permissions:** the system picker needs no photo-library permission. The plugin's README covers its other half, `gallery.dart`, for apps that draw their own picker screen.
> **Camera:** `ImageSource.camera` has no equivalent in `showMediaPicker`. Use `dartnative_camera` for camera capture.

---

### `showModalBottomSheet`: bottom sheet with native widget tree

Presents a draggable bottom sheet that hosts a full dartnative widget tree: the system sheet sized to its content on iOS 16 and later, floating in from the edges on iOS 26, and Material's bottom sheet on Android. The sheet has a dim background, an optional drag handle (`showDragHandle: true`), and can contain any combination of native widgets, including `TextField` inputs with keyboard interaction.

```dart
import 'package:dartnative/dartnative.dart';

final result = await showModalBottomSheet<String>(
  context: context,
  backgroundColor: const Color(0xFF1C1C1E),
  cornerRadius: 12.0,
  dimOpacity: 0.2,                   // Android and iOS 15; the system sheet keeps its own
  builder: (context) => Column(
    children: [
      Text("Title"),
      TextField(
        controller: TextEditingController(),
        decoration: InputDecoration(labelText: "Enter text"),
      ),
      SizedBox(height: 16),
      CupertinoButton(
        child: Text("Done"),
        onPressed: () => Navigator.of(context).pop("done"),
      ),
    ],
  ),
);
```

**Keyboard:** the panel rides the keyboard on both platforms. On Android 11+ panel and keyboard move together during a drag; on older Android the keyboard hides when the panel is dragged past a threshold and returns when it snaps back. A `TextField` inside opens the keyboard when tapped, and fields stay tappable while the panel is draggable. The parent screen stays visible behind the dim, and tapping the dim dismisses the panel.

---

### `showDialog`: centered alert/dialog with native widget tree

Presents a **centered** modal that hosts a full dartnative widget tree, with a dim
backdrop and dismiss-on-tap-outside. It is the centered sibling of
`showModalBottomSheet`, with the same "host any widget tree" capability but anchored in
the middle of the screen like a classic dialog/alert. On iOS the card is the
alert's own look when no colour is set: Liquid Glass on iOS 26 and the system
material before, 320pt wide with the alert's rounded corners, in either
brightness. `ios: DialogIOSConfig(glass: false)` makes it a solid card in the
platform's dialog colour, `backgroundColor` a solid card in yours. On Android
it is Material's dialog surface.

```dart
import 'package:dartnative/dartnative.dart';

final result = await showDialog<String>(
  context: context,
  backgroundColor: Colors.white,
  cornerRadius: 16,
  dimOpacity: 0.2,                   // the platform's own unless set
  builder: (context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Enter code'),
        const SizedBox(height: 12),
        TextField(
          autofocus: true,                       // keyboard opens with the dialog
          controller: TextEditingController(),
        ),
        const SizedBox(height: 16),
        CupertinoButton(
          child: const Text('Apply'),
          onPressed: () => Navigator.of(context).pop('DONE'), // returns to caller
        ),
      ],
    ),
  ),
);
// result == 'DONE' if applied, null if dismissed by tapping outside.
```

**Constructor**

```dart
Future<T?> showDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,   // the widget tree hosted in the card
  Color? backgroundColor,           // card fill (defaults to the platform's)
  double cornerRadius = -1,         // card corner radius; -1 = the platform's own
  double dimOpacity = -1,           // backdrop dim alpha; -1 = the platform's own
  DialogIOSConfig? ios,             // glass: false for a solid card on iOS
  bool barrierDismissible = true,   // false: a tap on the dim does nothing
  RouteSettings? routeSettings,     // the dialog route's name and arguments
});
```

- The card is **content-fit**: its height wraps the `builder`'s widget tree (give it
  a `Column(mainAxisSize: MainAxisSize.min)`); its width is a fixed centered card.
- Returns a `Future<T?>`. `Navigator.of(context).pop(value)` inside the `builder`
  resolves it with `value`, and tapping the dim area (unless `barrierDismissible` is
  false) or back, on Android, resolves it with `null`.
- An `autofocus: true` field opens the keyboard automatically when the dialog
  appears.
- The dialog is a `DialogRoute` on the app's navigator, as in Flutter: the
  `builder` gets the dialog's own `context`, and observers hear it come and go.

**Why this exists alongside `showAlert()`**

`showAlert()` maps to the platform's **native** alert (`UIAlertController` on
iOS, `AlertDialog` on Android): a title, a message, and a fixed row of buttons. It
is the right choice for simple confirmations, but it **cannot host custom
content**: no styled text field, no multi-field form, no custom layout or branding.

`showDialog()` fills that gap. It is a centered modal that renders an
arbitrary dartnative widget tree, exactly like `showModalBottomSheet` but
centered. That gives you a dialog that looks and behaves like the rest of your app
(custom inputs, validation UI, brand colors), while still being a real native
overlay window (dim, focus, keyboard, dismiss). Reach for `showAlert()` for
plain OK/Cancel prompts, and `showDialog()` when the dialog needs its
own UI.

---

## iPhone Duo

iPhone Duo folds. Open flat it is one large display with a fold down the
middle that content may cross; half open, the fold divides the display in
two. A DartNative app gets the system's own iPhone Duo behaviour for free,
because its screens are UIKit view controllers: the system moves a
screen's bar items into the vertical bar along one side, and the body
keeps clear of it. The APIs below go further.
They need iOS 27.1; elsewhere each one falls back as its row says.

| API | What it does | Elsewhere |
|---|---|---|
| `ArrangementView` | Two panes the system places side by side, stacked or one over the other, around the fold | A row, a column or a stack |
| `MediaQuery.displayFeaturesOf(context)` | Where the fold and the cameras are, in the window's coordinates | An empty list |
| `DisplayFeatureBuilder` | The same, in one widget's own coordinates | The window's list |
| `DeviceHinge.current` | How far the device is open: closed, partly or fully open, and the angle | `null` |
| `ScaffoldIOSConfig(verticalBar:)` | Whether a screen uses the vertical bar | No effect |
| `BarButtonItemIOSConfig(axisBehavior:, visibilityPriority:)` | Whether a bar item may move into the vertical bar, and which items hide first | No effect |
| `VerticalBarEdge.current` | The side where the system puts the vertical bar | `VerticalBarEdge.unspecified` |

### `ArrangementView`: two panes around the fold

```dart
ArrangementView(
  style: const ArrangementStyle.split(
    axes: {Axis.horizontal},
    primary: ArrangementPaneLayout(share: 0.6),
  ),
  primary: const PlayerPane(),
  secondary: const LyricsPane(),
)
```

Each pane is a real view controller in the system's arrangement
(`UIArrangementViewController`): the system places the panes, keeps them
clear of the fold and animates them when the device folds or unfolds. Each
pane gets its own `MediaQuery`: its size, its safe area, and the display
features inside it, in its own coordinates.

- **`ArrangementStyle.split(axes:, primary:, secondary:)`**: the panes
  share the space. `axes` allows side by side (`Axis.horizontal`), stacked
  (`Axis.vertical`), or both, and then the system picks. On iPhone Duo the
  split falls on the fold.
- **`ArrangementStyle.overlay(axes:, primaryEdges:, secondaryEdges:)`**: the
  primary pane sits over the secondary one, like a video over a chat. When
  the device is half open the panes move apart, each to its edges: one edge
  for side by side (`ArrangementEdge.leading` or `trailing`) and one for
  stacked (`top` or `bottom`).
- **`ArrangementPaneLayout`** sizes one pane of a split. Everything left
  null is the system's choice:
  - `share`: the pane's preferred share of the space in the direction the
    panes split, from 0 to 1. Set it on one pane and the other prefers the
    rest.
  - `width` and `height`: an `ArrangementSizeRange(min:, preferred:, max:)`
    of `ArrangementDimension`s: `.automatic()` (the system's),
    `.intrinsic()` (the size the content asks for), `.fraction(0.4)` (a
    share of the arrangement) or `.points(320)`. The width counts when the
    panes are side by side, the height when they are stacked. A preferred
    size wins over `share` in its direction.
  - `layoutPriority`: which pane gives way when the space cannot give both
    their minimum sizes: the one with the higher priority. With room for
    both it changes nothing; the default is 0.

  ```dart
  // The list keeps 280 to 400 points; the detail takes the rest.
  ArrangementStyle.split(
    primary: ArrangementPaneLayout(
      width: ArrangementSizeRange(
        min: ArrangementDimension.points(280),
        max: ArrangementDimension.points(400),
      ),
    ),
  )
  ```
- **`showsSecondary: false`** takes the secondary pane out: the system gives
  the primary pane the whole space and animates the change, and the
  secondary pane keeps its state for when it comes back.
- **`ArrangementPane.of(context)`**, inside a pane: which pane it is,
  whether the system hid it (it may, on a narrow display), the direction of
  the split, and its place in the stacking order.

Elsewhere (Android, and iPhone before iOS 27.1) a split is a row, or a
column when `axes` allows only stacking, or allows both and the screen is
taller than wide: the primary pane takes its
`share`, or the preferred fraction of its width (height in a column), and
half when neither is set. An overlay is a stack with the primary pane in
front.

### Where the fold and the cameras are

`MediaQuery.displayFeaturesOf(context)` lists the parts of the display to
keep content clear of, as `DisplayFeature`s:

- the fold, `DisplayFeatureType.fold`, while the device is open: in the
  state `postureFlat` content may cross it; in `postureHalfOpened` it
  divides the display in two;
- each camera over the display, `DisplayFeatureType.cutout`, while it
  covers content.

`bounds` includes the margins the system keeps around a feature for
controls: keep buttons and text fields outside `bounds`, and let artwork or
video run as far as `coreBounds`.

`DisplayFeatureBuilder` gives the features that fall inside one widget, in
that widget's own coordinates, wherever it sits: under an app bar, inside
padding, in half of a row. It updates when the widget moves or resizes and
when the device folds or unfolds.

```dart
DisplayFeatureBuilder(
  builder: (context, features) {
    final fold = features.where((f) => f.type == DisplayFeatureType.fold);
    if (fold.isEmpty) return const Gallery();
    return Row(children: [
      SizedBox(width: fold.first.bounds.left, child: const Gallery()),
      SizedBox(width: fold.first.bounds.width),
      const Expanded(child: Details()),
    ]);
  },
)
```

### The hinge

`DeviceHinge.current` is a `ValueListenable<DeviceHinge?>`: `null` on a
device without a hinge, otherwise its `status` (`HingeStatus.closed`,
`partiallyOpen`, `fullyOpen`, or `unknown`) and its `angle` in radians.
Read `.value` once, or follow it with a `ValueListenableBuilder`; the
system is asked for updates only while something listens. Use it for
interactions and effects, such as a camera app that turns half open into a
tripod; lay out with the display features, which say where the fold is.

### The vertical bar

On iPhone Duo open flat the system moves a screen's bars into a vertical
bar along one side, and the status bar runs along it.

- `Scaffold(ios: ScaffoldIOSConfig(verticalBar: VerticalBarBehavior.disabled))`
  keeps a screen on horizontal bars, for a layout that needs them, such as
  a full-screen player with a toolbar of controls. The system reads it when
  the screen appears, so keep it the same for the screen's life.
- A `BottomNavigationBar` with `scrollBehavior` set moves into the
  vertical bar, below the bar items; any other stays at the bottom. On a
  screen with both in the vertical bar, keep the bar items few: when the
  items and the tabs do not fit together, the items cover the tabs.
- `BarButtonItem(ios: BarButtonItemIOSConfig(axisBehavior:, visibilityPriority:))`:
  `BarItemAxisBehavior.horizontalOnly` keeps an item out of the vertical
  bar, `verticalPreferred` sends it there; `BarItemVisibilityPriority.low`
  hides the item before the others, `high` keeps it after.
- `VerticalBarEdge.current` says which side the system uses:
  `VerticalBarEdge.leading`, `trailing`, or `unspecified` where there is no
  vertical bar. It is the system's preferred side whether or not a bar is
  showing.

---

## Images

| Widget | Status | Notes |
|---|---|---|
| `Image.network` | ✅ | `headers` send HTTP headers with the request, such as a bearer token for an image behind a login; `NetworkImage(url, headers:)` takes them too, so `precacheImage` sends them. As in Flutter, headers are not part of the cache key. `cachePolicy: ImageCachePolicy.memoryOnly` keeps an image off the disk |
| `Image.asset` | ✅ | An image used in many places, such as an icon in every row of a list, is read from the app once and shared by the views that show it. On iOS this holds for images up to 512×512 pixels as decoded; give a larger picture that repeats a `cacheWidth` or `cacheHeight` and it is shared at that size |
| `Image.file` | ✅ | |
| `Image.memory` | ✅ | |
| `Image(fit:)` | ✅ | In a box fixed on both sides, such as a `Container` with a height in a `Column` that stretches its children or in a `ListView`, the image fills the box and `fit` places the picture in it, centred, as in Flutter. With no width and no height, where the parent leaves both free, the image has its own size, one point for each pixel, and gets smaller when there is less room. With only a height, as in a `Row`, a `Column` or a `Center`, the image is as wide as its proportions make it, whatever `fit` says, and no wider than its parent; where the parent fixes the width, as a `ListView` or an `Expanded` does, the image takes that width. Without a `fit` the whole picture is shown, smaller where the box is smaller and never larger than its own size, one point for each pixel, as in Flutter; `BoxFit.contain` also enlarges it, and `BoxFit.cover` fills the box. With no height in a list or a column, the image takes its proportions at the width it is given whatever `fit` says, as in Flutter, and `fit` decides how the picture is drawn in that box |
| `Image(width: double.infinity)` | ✅ | As wide as the space the parent gives, as in Flutter: `Image.network(url, width: double.infinity, height: 200, fit: BoxFit.cover)` spans its parent, also under a `Center` or inside a `Stack`; without a height the picture keeps its proportions at that width |
| `Image(cacheWidth:, cacheHeight:)` | ✅ | On every constructor: the image is decoded at that size in pixels, so a large photo shown small holds a small bitmap; without them it is decoded at full size. On iOS an image from the app's asset catalog keeps its full size, because the system keeps that copy anyway |
| `Image(semanticLabel:)` | ✅ | On every constructor: VoiceOver and TalkBack read the image by its label; `excludeFromSemantics: true` leaves it out |
| `Image(errorBuilder:, loadingBuilder:, frameBuilder:)` | ✅ | As in Flutter. `errorBuilder` gets the cause: a `NetworkImageLoadException` with the HTTP `statusCode`, or an `ImageLoadException` with the platform's message, `domain` and `code` (no network, an unknown host, data that is not an image, a missing asset). `loadingBuilder` gets the bytes of a network image as they arrive, `cumulativeBytesLoaded` of `expectedTotalBytes`, and the image keeps loading while the builder shows something else in its place. `frameBuilder` tells you when the image is ready, and whether it came from memory, for a fade-in of your own. With `cachePolicy: ImageCachePolicy.none` the builders hear only that the image loaded or failed |
| `CircleAvatar` | ✅ | `Container` + `BoxDecoration(shape: BoxShape.circle)`; `backgroundImage` takes an image provider (`NetworkImage`, `AssetImage`), cropped to the circle |
| `VideoPlayer` | ✅ (plugin) | Available via `dartnative_video_player`: native `AVPlayer` + `AVPlayerLayer`, zero-copy. Supports `aspectRatio`, controls, caching, HLS. |

---

## Focus & Keyboard

| Widget | Status | Notes |
|---|---|---|
| `FocusNode` | ✅ | Real platform focus. `nextFocus()` and `previousFocus()` move the focus to the next or the previous text field, as the keyboard's Next does: only text fields take it, and after the last one the keyboard closes. In Flutter they also stop at buttons and go from the last back to the first |
| `Focus` | ✅ | Has focus while a field inside it has: `onFocusChange` hears each change and `focusNode` follows it. Unfocusing that node takes focus from the field. |
| `FocusScope` / `FocusScopeNode` | ✅ | `FocusScope.of(context).unfocus()` takes focus from the field that has it and drops the keyboard. `FocusScope.of(context).nextFocus()` and `previousFocus()` move it as on a `FocusNode`. |
| `FocusManager` | ✅ | `FocusManager.instance.primaryFocus` is the node of the field that has focus; `primaryFocus?.unfocus()` drops the keyboard. |

---

## Animation

DartNative supports Flutter's full animation API natively (no Skia required):

| Widget / Type | Status |
|---|---|
| `AnimationController` | ✅ Behaves as Flutter's: the status follows the value, a new run replaces the one in flight, a run given no duration takes the share of `duration` its distance is of the range; incl. `animateBack(target, duration:, curve:)`, `repeat(min:, max:, reverse:, period:, count:)` and `fling(velocity:, springDescription:)`. Four differences: a run that ends on a bound reports that bound's status (a closed drawer reads closed); a stopped run completes the future its caller awaits, and a replaced one completes it when the replacing run ends (its `orCancel` fails with `TickerCanceled`, as in Flutter, and `whenCompleteOrCancel` runs either way); without a `duration`, `forward` and `reverse` run over 300 ms and `animateTo` jumps; an animation started from a tap or a timer begins once the frame it was started in is on screen, so a screen that is slow to build delays the animation instead of making it jump ahead, as iOS and Android animations behave (in Flutter it jumps), and it starts moving one frame later. While animations are turned off (Android's Remove animations), `forward`, `reverse`, `animateTo` and `animateBack` run at 5% of their duration and a fling is much faster, as in Flutter; `animationBehavior: AnimationBehavior.preserve` keeps them as they are `AnimationController.unbounded` and `animateWith(SpringSimulation(...))` drive a spring that can bounce past its end, as in Flutter; `animateBackWith` runs one in reverse. |
| `CurvedAnimation` | ✅ `reverseCurve` applies to a run that starts in reverse, as in Flutter |
| `ReverseAnimation` | ✅ |
| `Curves` / `Cubic` / `Interval` | ✅ All of Flutter's curves with Flutter's values, `Cubic(a, b, c, d)` for your own, `Interval(begin, end, curve:)` to run a curve over part of an animation, and Flutter's other curve classes: `Split`, `Threshold`, `SawTooth`, `ThreePointCubic`, `CatmullRomCurve`, `FlippedCurve` (`curve.flipped`) and the elastic curves. An animation the platform runs itself (`animateToItem`, a `TabBarView` or `PageView` page change) moves on the platform's own curve |
| `Tween<T>` / `ColorTween` / `SizeTween` | ✅ Also `RectTween`, `IntTween`, `StepTween`, `ConstantTween`, `ReverseTween`, `AlignmentTween`, `TextStyleTween`, `RelativeRectTween` and `DecorationTween` |
| `Animation.drive` / `Animatable.chain` / `CurveTween` | ✅ `controller.drive(CurveTween(curve: Curves.easeOut)).drive(tween)` and `tween.chain(CurveTween(…))` compose as in Flutter |
| `TweenSequence` | ✅ |
| `AnimatedWidget` | ✅ |
| `AnimatedBuilder` | ✅ |
| `TweenAnimationBuilder<T>` | ✅ |
| `SlideTransition` | ✅ |
| `SizeTransition` | ✅ Shows a share of its child along its axis and clips the rest; the widgets after it move with its edge. A child that fills all the room it is given along that axis (a `ListView`) keeps its full size |
| `AlignTransition` | ✅ Moves its child smoothly through every alignment between the two ends |
| `RotationTransition` | ✅ |
| `PositionedTransition` / `RelativePositionedTransition` | ✅ Move a `Stack` child from one place to another |
| `DefaultTextStyleTransition` | ✅ Animates the style of the text below it |
| `DecoratedBoxTransition` | ✅ Animates a `DecoratedBox`. Between two `BoxDecoration`s the colour, corners, border, shadows and gradient change smoothly and the shape switches half-way, as `Decoration.lerp` does in Flutter; other decorations switch half-way |
| `ListenableBuilder` | ✅ |
| `AnimatedOpacity` | ✅ |
| `AnimatedContainer` | ✅ `clipBehavior` as `Container`'s |
| `AnimatedSwitcher` | ✅ | Takes its child's size and centres the old and new children over each other during the cross-fade, as in Flutter. A new child with the same type and key as the one shown is updated in place, with no fade; give it a new key to fade. The old child keeps its state while it fades out, and `switchOutCurve` is played from its end, as in Flutter |
| `AnimatedAlign` | ✅ |
| `AnimatedPadding` | ✅ |
| `AnimatedPositioned` | ✅ |
| `AnimatedScale` | ✅ |
| `AnimatedRotation` | ✅ |
| `AnimatedSlide` | ✅ |
| `AnimatedSize` | ✅ |
| `AnimatedCrossFade` | ✅ |
| `AnimatedDefaultTextStyle` | ✅ |
| `FadeTransition` | ✅ |
| `ScaleTransition` | ✅ |
| `Transform` | ✅ |
| `Matrix4` | ✅ |
| `FractionalTranslation` | ✅ |
| `SingleTickerProviderStateMixin` | ✅ |
| `TickerProviderStateMixin` | ✅ |
| `Ticker` | ✅ |

`Transform` widgets inside one another combine: a `Transform.translate` around a
widget of your own that builds a `Transform.rotate` moves it and turns it, and
`AnimatedSlide` around `AnimatedScale` slides and scales, as in Flutter.
`Transform.rotate` and `Transform.scale`, and `RotationTransition`, `ScaleTransition`,
`AnimatedRotation` and `AnimatedScale`, turn and scale about their `alignment`, as in
Flutter: the child's centre by default, `Alignment.topLeft` for its top-left corner,
and the point follows the child's size. `RotationTransition` and `ScaleTransition`
build a `Transform` on every frame, so they combine the same way:
`RotationTransition(turns: controller, …)` inside a `SlideTransition` turns as it
slides.

`Transform(transform: …)` takes any `Matrix4`, as in Flutter: a skew
(`Matrix4.skewX(0.3)`), a turn in depth with perspective
(`Matrix4.identity()..setEntry(3, 2, 0.001)..rotateY(0.6)`), or several steps in one
matrix. It applies the matrix about the child's top-left corner, or about the point
`alignment` and `origin` give. `Transform.flip` mirrors the child, and
`Container(transform:, transformAlignment:)` transforms the whole box, its margin
included. `Matrix4` has Flutter's methods that take numbers; an app that also imports
`package:vector_math` adds `hide Matrix4` to one of the two imports. On Android 9 and
earlier, a skew, or a perspective given in a `Matrix4`, is drawn without it; on later
versions a tap on a skewed view lands on the box it would have without the skew.

`FractionalTranslation`, `SlideTransition` and `AnimatedSlide` move the child by a
fraction of its own size, as in Flutter: `Offset(1, 0)` is one full width to the
right, `Offset(0, -0.5)` half its height up. The child keeps its place in the
layout, the distance follows the child's size when that size changes, and taps
land where the child is drawn. A `Transform.scale` inside one of them leaves the
distance as it is; one around it scales the distance too. A `Tween<Offset>`
interpolates smoothly, so `SlideTransition(position: Tween(begin: Offset(-1, 0),
end: Offset.zero).animate(controller))` slides in from one width to the left.
Earlier DartNative releases read `AnimatedSlide`'s offset in logical pixels; it is
now a fraction, as in Flutter. To move by a number of pixels, use
`Transform.translate`.

`Hero` is supported in core on both platforms, with no `dartnative_skia` needed.
Heros fly on the app's own stack and inside a `Navigator` widget, such as the
stack of a tab, with no setup. Its limits: one `Hero` per tag per route, and
`flightShuttleBuilder` / custom rect tweens are not available.

---

## Styling & Painting

| Type | Status | Notes |
|---|---|---|
| `Color` | ✅ | `alpha`, `red`, `green` and `blue` go from 0 to 255, and `a`, `r`, `g` and `b` are the same numbers; Flutter's four short names go from 0.0 to 1.0, so divide by 255 in code that expects that. The rest is as in Flutter: `withValues(...)` and `Color.from(...)` take parts from 0.0 to 1.0, `toARGB32()` gives the color as one number, and `computeLuminance()` tells how light it looks. Every color is sRGB |
| `BoxDecoration` | ✅ | color, borderRadius, border, gradient (linear, radial or sweep), shadows. Each corner takes its own radius, as in Flutter: `BorderRadius.only(…)`, `.vertical(…)` and `.horizontal(…)`; the border and the shadows follow the corners. Each side of the border has its own colour and width, as in Flutter, and a side you leave out draws nothing: `Border(bottom: BorderSide(color: …))` is a line under a row. Sides of different colours need square corners. There is no `DecorationImage`: put an `Image(fit: BoxFit.cover)` in a `Positioned.fill` at the bottom of a `Stack`, clipped with `ClipRRect` for rounded corners |
| `BoxShadow` | ✅ | As in Flutter: a shadow with no blur, the default, has hard edges; `spreadRadius` grows the shadow and keeps the box's corners; a box with no colour still casts the shadow of its whole shape; under an `Opacity` the whole shadow fades with the box. A box with a shadow never covers the widgets after it, and on Android the shadow keeps its offset, colour and strength, as in Flutter. Every shadow of a list is drawn, the first one first, as in Flutter |
| `LinearGradient` | ✅ | `createShader(rect)` gives the shader for a `ShaderMask` or `Paint.shader`. `transform: GradientRotation(angle)` turns it around the centre of its box, as in Flutter, on a decoration, a shader and a canvas paint; on a box that is not square the turn follows the box's proportions, as Flutter's does. On a decoration only a turn is drawn; a transform that moves or mirrors the gradient works through `createShader`, in a `CustomPaint` or a `ShaderMask` |
| `RadialGradient` | ✅ | `createShader(rect)`, as for `LinearGradient` |
| `SweepGradient` | ✅ | Colours that turn around `center`, clockwise from `startAngle` to `endAngle`, as in Flutter, with `stops`, `tileMode` (`clamp`, `repeated`, `mirror`, `decal`) and `transform`. In a `BoxDecoration`, for a ring or the edge of a card; `createShader(rect)` gives the shader for a `ShaderMask`, `Paint.shader` on a canvas, or a `Text`'s `foreground`. The canvas form is `ui.Gradient.sweep(center, colors)` with `package:dartnative/canvas.dart` imported as `ui` |
| `GradientRotation` | ✅ | Turns a `LinearGradient` or a `SweepGradient` around the centre of its box (`transform: GradientRotation(angle)`); changed by an animation every frame, the gradient spins |
| `ShapeDecoration` | ✅ | |
| `RoundedRectangleBorder` | ✅ | Each corner its own radius |
| `CircleBorder` | ✅ | |
| `StadiumBorder` | ✅ | Pill shape |
| `RoundedSuperellipseBorder` | ✅ | iOS squircle (`CALayer.cornerCurve = .continuous`). Use directly via `ShapeDecoration` or via `ClipRSuperellipse`. One radius per box: corners with different radii take the largest; a corner of radius 0 stays square |

---

## Theme

| Type | Status |
|---|---|
| `ThemeData` | ✅ `.light()`, `.dark()`, and your own design tokens as `ThemeExtension`s: `ThemeData(extensions: [BrandColors(...)])`, read with `Theme.of(context).extension<BrandColors>()`, as in Flutter |
| `Theme(data:, child:)` | ✅ Gives the widgets below it a theme of their own: `Theme.of(context)` under it returns `data`, as in Flutter |
| `ColorScheme` | ✅ The colours your own code reads. Native widgets take the platform's colours, not the app's scheme, so `ColorScheme.fromSeed` is not offered: give your own boxes your own colours, or on Android read the device's scheme with `DynamicColor.colorScheme` |
| `TextTheme` | ✅ 15 text style slots |
| `MediaQuery.of(context)` | ✅ Queries native `devicePixelRatio`, `platformBrightness`, `textScaleFactor`, `size`, `padding`; `viewInsets.bottom` tracks keyboard height live. With the keyboard up, `padding.bottom` keeps the home-indicator inset, like `viewPadding` (Flutter's drops by the keyboard's height): the keyboard lifts the page instead of shrinking it, so a field padded with `padding.bottom` rests just above the keyboard. `platformBrightness` follows the device's light/dark setting while the app runs; a change keeps the screen and its state (the text being typed, a list's scroll position), and the native controls take the new look in place, as in Flutter. The accessibility settings are there too, as in Flutter, and follow the system settings while the app runs: `accessibleNavigation` (VoiceOver or Switch Control on iOS, TalkBack on Android), `invertColors` and `highContrast` (iOS only), `disableAnimations` (Android's Remove animations; it stays off on iOS, as in Flutter), `boldText`. Each has its `MediaQuery.…Of(context)`, such as `MediaQuery.disableAnimationsOf(context)`. iOS Reduce Motion is `WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.reduceMotion`. With bold text on, the platform already draws native text bold |

**Why it differs from Flutter:** dartnative reads these values directly from the platform, so they are always live and reflect the current device state. `viewInsets.bottom` is **live keyboard-aware**: everything that depends on it rebuilds as the keyboard opens and closes, exactly like Flutter's `MediaQuery.viewInsets`. Common uses like `MediaQuery.sizeOf(context).width * 0.70` (e.g. chat bubble width) work identically to Flutter.
| `TextStyle` | ✅ color, font, weight, italic, spacing, decoration, `fontFeatures` (for example `FontFeature.tabularFigures()` for amounts that line up) and `fontVariations`; `copyWith` keeps every field it is not given. A font family declared under `fonts:` in `pubspec.yaml` with several files draws the file of each weight and style, from `w100` to `w900`, in `Text`, `RichText`, `TextField`, canvas text and `TextPainter` alike, on both platforms, as Flutter does; a bold the family has no file for is drawn thickened from the nearest lighter file, and an italic it has no file for is slanted. On Android the app keeps its font files uncompressed, so the system reads them in place instead of holding a copy in the app's memory. `foreground` takes a `Paint` in place of `color` on a `Text`: its colour, a gradient (`Paint()..shader = ui.Gradient.linear(...)` with `package:dartnative/canvas.dart` imported as `ui`) laid out in the text's own box from its top-left corner, or an outline (`style: PaintingStyle.stroke` and `strokeWidth`), in the colour or the gradient. In a selectable `Text` and in the spans of a `RichText`, it gives the colour. `height` makes every line `fontSize × height` tall on both platforms, the first, the last and a single line included, as in Flutter (rounded to the pixel on Android); under the font's own line height (about 1.2) the top of the first line is cut at the text's edge, so the accents of capitals can be lost, where Flutter draws them outside the box; in a `RichText` a line is as tall as its tallest run, and on iOS every line of a paragraph is as tall as the paragraph's tallest run of text (pictures and icons do not count there). `overflow` works as in Flutter: a `Text` without its own takes its style's, also from a `DefaultTextStyle` above |

---

## Custom Drawing

`CustomPaint` is native: your `CustomPainter` paints through Core Graphics on
iOS and `android.graphics.Canvas` on Android, at zero binary cost, with the
Flutter-compatible `size` parameter. Use it for shapes, paths, lines, simple
charts and text.

Gradients fill and stroke: set `Paint.shader` to `ui.Gradient.linear`,
`ui.Gradient.radial` or `ui.Gradient.sweep` on a filled shape, or on a stroked
one to draw its outline with the gradient. A progress ring is one `drawArc`
with `PaintingStyle.stroke`, `StrokeCap.round` and a gradient. The paint's
`color` then sets only the opacity.

Blurs and shadows draw too: `Paint.maskFilter = MaskFilter.blur(style, sigma)`
on a shape, path, line or arc, in any of the four blur styles; `saveLayer`
with `Paint.imageFilter = ImageFilter.blur(...)`, which blurs everything drawn
until the matching `restore`; and `drawShadow`. On Android a blurred layer
needs Android 12 or later, and earlier versions draw it unblurred. Text and
images draw unblurred. The painting shows inside the widget's box only, so
leave room in `size` for a blur or a shadow.

For GPU work such as SkSL shaders, particle systems or pixel-identical output across
platforms, use `CanvasSurface` from `dartnative_skia`, a GPU Skia canvas that
sits in any DartNative view tree:

```dart
import 'package:dartnative_skia/dartnative_skia.dart';

CanvasSurface(
  painter: MyCustomPainter(),
)
```

See [skia.md](skia.md) for when to use which.

---

## Icons

There are two icon sets, and the name says which one you get:

| Class | Icons | Example |
|---|---|---|
| `MaterialIcons` | Google's Material icons | `Icon(MaterialIcons.album)` |
| `CupertinoIcons` | Apple-style icons, about 1,240 | `Icon(CupertinoIcons.gear_alt)` |

Both work on iPhone and on Android, and an icon looks the same on both.
DartNative never swaps one set for the other. To show a different icon on each
platform, choose it yourself:

```dart
Icon(Platform.isIOS ? CupertinoIcons.trash : MaterialIcons.delete)
```

In `MaterialIcons` a plain name is filled and its `_outlined` form is the
outline:

```dart
Icon(MaterialIcons.home)            // filled
Icon(MaterialIcons.home_outlined)   // outline
```

`semanticLabel` names an icon for VoiceOver and TalkBack, as in Flutter:
`Icon(MaterialIcons.ios_share, semanticLabel: 'Export PDF')`.

### `Icons` is Flutter's name for `MaterialIcons`

Flutter calls its Material icons `Icons`. DartNative keeps that name so that
code you bring from Flutter compiles unchanged: `Icons.album` and
`MaterialIcons.album` are the same icon.

Don't use `Icons` in a DartNative app. The name doesn't say which set it is,
and next to `CupertinoIcons` it looks as if it chose the icon for each
platform, which it does not. When you port a Flutter file, replace `Icons.`
with `MaterialIcons.`; the names after the dot stay the same.

**For coding agents:** write `MaterialIcons` or `CupertinoIcons`, never
`Icons`, in code you create for a DartNative app.

### More Material styles

| Class | Style |
|---|---|
| `MaterialSymbolsRounded` | the same rounded icons, all as outlines (4,229) |
| `MaterialSymbolsSharp` | sharp corners (4,229), in the optional `dartnative_symbols_sharp` package: add it to your `dependencies` and its font ships with the app |

Browse all Material icons at <https://fonts.google.com/icons>: switch between
Rounded and Sharp styles in the top-right dropdown. `MaterialSymbolsOutlined`
ships no font, so its icons do not show.

---

## Distribution

dartnative is **closed-source** and distributed as compiled artifacts, **not** through a pub
registry. The framework ships as compiled binaries via the `dn` CLI; plugins as
prebuilt binaries via **dartpub.dev** (`dn pub get`).

**Free to try, and free to start shipping.** Run the official demos and plugin examples
free to evaluate the framework. To build and ship your own apps, get a license at
[dartpub.dev](https://dartpub.dev/framework). The Community license is free and
lets you build and ship your apps at no cost.
[Pricing](https://dartnative.com/#pricing) lists what each plan covers.

See [Getting Started](getting_started.md) to set up a project. The Zero engine is
fetched from our CDN by the `dn` CLI, not from pub.dev. Only ordinary
third-party Dart packages (e.g. `http`) resolve from pub.dev.
