// The four things this app shipped wrong, each as a small function.
//
// This is the only file you edit in the tutorial. Every function here
// returns a plain value that the screen (checkout_screen.dart) reads while it
// draws. Correct one of these and run `dn patch`, and phones that already have
// the app get the corrected value from this same call, everywhere it is made,
// the next time the app starts.
//
// The four mistakes are in one small file only to keep the tutorial short. In
// your own app a fix can change any Dart code: screens, classes, types, new
// files.

/// The total for something that costs [cents], with 8% tax added.
///
/// Shipped wrong: it forgets the tax, so 100 comes back as 100.
/// The fix:
///   return cents + (cents * 8) ~/ 100;
int priceWithTax(int cents) {
  return cents;
}

/// The title at the top of the screen.
///
/// Shipped wrong: a typo.
/// The fix:
///   return 'Checkout';
String screenTitle() {
  return 'Chekout';
}

/// How large the total is drawn, in points.
///
/// Shipped wrong: far too small to read.
/// The fix:
///   return 40;
double totalFontSize() {
  return 12;
}

/// Which icon sits next to the word "Paid": 'check' or 'cart'.
///
/// Shipped wrong: a shopping cart, as if the order were still open. The
/// screen turns this word into an icon (iconNamed in checkout_screen.dart).
/// That function names both icons, so the released app has both: a fix cannot
/// add an icon that the release does not use.
/// The fix:
///   return 'check';
String paidIcon() {
  return 'cart';
}
