## 1.1.0

- `Crop` takes `shape: BoxShape.circle`, for profile pictures: a round crop as
  wide as the screen, with a picture that can be zoomed out until it just
  covers the circle and slides back when it is let go beside it.
- The plugin writes to the log only with DartNative's verbose log on.

## 1.0.1

- On Android, a crop that finishes during a hot restart no longer reaches
  the restarted app.

## 1.0.0

- First release: crop images on iOS and Android, with an interactive `Crop`
  widget or from code.
