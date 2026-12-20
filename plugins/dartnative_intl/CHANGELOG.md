## 1.0.4

- For DartNative 1.16.0 and later, which come with Dart 3.14.4:
  `dn run-tool dartnative_intl:generate` runs on them.

## 1.0.3

- For DartNative 1.10.1 and later, which come with Dart 3.12.2:
  `dn run-tool dartnative_intl:generate` runs on them.

## 1.0.2

- `Locale` is now Flutter's own `Locale`, so a locale from your translations
  goes straight to `showDatePicker(locale:)` and `showDateRangePicker(locale:)`.

## 1.0.1

- The generator now runs with `dn run-tool dartnative_intl:generate` from your
  app's folder.

## 1.0.0

- First release: generate localisation code from your ARB files, in place of
  `intl_utils`.
