## 1.0.2

- `fit` now works. On iOS every picture was stretched to its box, whatever the
  fit. `contain` (the default) keeps the picture's shape, `cover` fills the box
  and cuts what does not fit, `none` shows the picture at its own size, and
  `fill` stretches it. The picture is centred in its box.
- On Android, an SVG that states its own `width` and `height` no longer shrinks
  into a corner, and `none` shows it at its own size on every screen.
- On iOS, an SVG whose `viewBox` does not start at 0 is no longer drawn out of
  place.

## 1.0.1

- On iOS, an SVG without `xmlns` now shows, as it does on Android.
- On iOS, a `<use>` that links with a plain `href` now shows.
- SVGs now show in debug runs on the iOS simulator of an Apple silicon Mac.

## 1.0.0

- First release: show SVG images, sharp at any size, from an asset, a file, a
  string or the network, on iOS and Android.
