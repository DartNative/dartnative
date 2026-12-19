// The screen this app shows once a fix is downloaded and waits for the next
// start.
//
// An app cannot close itself, and a store app must not try. So the screen
// shows the person how to do it: a small phone plays the gesture in a loop.
// The app is swiped up and away, then opened again from its icon, and comes
// back updated. The close button in the bar lets them carry on and update
// later.
//
// No fix touches this file. It is a screen like any other: copy it into your
// own app and push it when CodePush.nextStartChanges says a fix waits (see
// checkout_screen.dart).

import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';

const Color _ink = Color(0xFF111111);
const Color _grey = Color(0xFF6B6B70);
const Color _frame = Color(0xFF1C1C1E);
const Color _home = Color(0xFFE9EDF5);
const Color _line = Color(0xFFE1E3E8);
const Color _accent = Color(0xFF0A84FF);
const Color _green = Color(0xFF1E8E3E);
const Color _white = Color(0xFFFFFFFF);

class ReopenScreen extends StatelessWidget {
  const ReopenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String how = Platform.isIOS
        ? 'Swipe up from the bottom edge and pause, swipe the app up to '
            'close it, then tap its icon.'
        : 'Open your recent apps, swipe this app up to close it, then tap '
            'its icon.';
    return Scaffold(
      brightness: Brightness.light,
      backgroundColor: _white,
      appBar: AppBar(title: const Text('')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Update ready',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Close the app and open it again to finish the update.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _grey, fontSize: 17, height: 1.35),
              ),
              const SizedBox(height: 36),
              const ReopenGesture(),
              const SizedBox(height: 32),
              Text(
                how,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _grey, fontSize: 15, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small phone that plays, in a loop, how to close the app and open it
/// again: the swipe up into the app switcher, the flick that closes the app,
/// and the tap on its icon that opens it updated.
class ReopenGesture extends StatefulWidget {
  const ReopenGesture({super.key});

  @override
  State<ReopenGesture> createState() => _ReopenGestureState();
}

class _ReopenGestureState extends State<ReopenGesture>
    with SingleTickerProviderStateMixin {
  // The phone's outside size, and the screen inside its frame.
  static const double _width = 168;
  static const double _height = 336;
  static const double _border = 6;
  static const double _innerWidth = _width - 2 * _border;
  static const double _innerHeight = _height - 2 * _border;

  // The home screen's icons: four columns, the app's own in the middle row.
  static const double _icon = 26;
  static const int _appColumn = 1;
  static const int _appRow = 1;

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4600),
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  /// How far [t] is through the part of the loop from [from] to [to], from 0
  /// to 1, eased by [curve].
  static double _part(double t, double from, double to,
      [Curve curve = Curves.easeInOut]) {
    final double x = ((t - from) / (to - from)).clamp(0.0, 1.0);
    return curve.transform(x);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static Offset _iconCentre(int column, int row) {
    const double gap = (_innerWidth - 4 * _icon) / 5;
    return Offset(
      gap + column * (_icon + gap) + _icon / 2,
      56 + row * (_icon + 22) + _icon / 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _loop,
      builder: (BuildContext context, Widget? child) {
        final double t = _loop.value;

        // 1. The finger swipes up from the bottom edge and the app shrinks
        //    into the app switcher. 2. A pause. 3. A flick: the app flies up
        //    and away. 4. The home screen. 5. A tap on the app's icon, and
        //    the app opens again from it, updated. 6. A rest, then again.
        // The last frame is the first one, so the loop has no seam: the
        // "Updated" check shows after the reopen and is gone again before
        // the loop starts over.
        final double drag = _part(t, 0.08, 0.30);
        final double flick = _part(t, 0.38, 0.50, Curves.easeIn);
        final double open = _part(t, 0.70, 0.84, Curves.easeOutCubic);
        final bool reopened = t >= 0.70;
        final double updated =
            reopened ? _part(t, 0.80, 0.86) * (1 - _part(t, 0.93, 1.0)) : 0;

        // The app, as a card over the home screen.
        double cardScale;
        double cardDx = 0;
        double cardDy;
        double cardOpacity;
        if (!reopened) {
          cardScale = _lerp(1.0, 0.62, drag);
          cardDy = _lerp(0, -26, drag) - flick * _innerHeight;
          cardOpacity = 1 - _part(t, 0.42, 0.50);
        } else {
          final Offset from = _iconCentre(_appColumn, _appRow) -
              const Offset(_innerWidth / 2, _innerHeight / 2);
          cardScale = _lerp(_icon / _innerWidth, 1.0, open);
          cardDx = from.dx * (1 - open);
          cardDy = from.dy * (1 - open);
          cardOpacity = _part(t, 0.70, 0.74);
        }

        // The finger: it holds the app near its lower edge and moves with it,
        // up from the home indicator, a pause, a flick; then a tap on the
        // icon.
        double dotX = _innerWidth / 2;
        double dotY;
        double dotOpacity;
        double dotScale = 1;
        if (t < 0.55) {
          dotY = _innerHeight / 2 + (_innerHeight / 2 - 14) * cardScale + cardDy;
          dotOpacity = _part(t, 0.02, 0.08) * (1 - _part(t, 0.46, 0.52));
        } else {
          final Offset icon = _iconCentre(_appColumn, _appRow);
          dotX = icon.dx;
          dotY = icon.dy;
          dotOpacity =
              _part(t, 0.58, 0.62) * (1 - _part(t, 0.70, 0.74));
          dotScale = 1 - 0.25 * _part(t, 0.64, 0.68) +
              0.25 * _part(t, 0.68, 0.71);
        }

        // A ring that spreads from the icon when it is tapped.
        final double ring = _part(t, 0.66, 0.76, Curves.easeOut);

        // The home screen's icons show only once the app is gone, as behind
        // the app switcher there is only the wallpaper.
        final double icons = reopened ? 1 : _part(t, 0.42, 0.54);

        return Container(
          width: _width,
          height: _height,
          decoration: BoxDecoration(
            color: _home,
            borderRadius: BorderRadius.circular(38),
            border: Border.all(color: _frame, width: _border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: icons,
                    child: Stack(
                      children: [
                        for (int row = 0; row < 3; row++)
                          for (int column = 0; column < 4; column++)
                            _homeIcon(column, row),
                      ],
                    ),
                  ),
                ),
                if (ring > 0 && ring < 1)
                  _tapRing(_iconCentre(_appColumn, _appRow), ring),
                Positioned.fill(
                  child: Opacity(
                    opacity: cardOpacity,
                    child: Transform.translate(
                      offset: Offset(cardDx, cardDy),
                      child: Transform.scale(
                        scale: cardScale,
                        child: _appCard(updated: updated),
                      ),
                    ),
                  ),
                ),
                // The home indicator, where the swipe starts.
                Positioned(
                  left: (_innerWidth - 52) / 2,
                  bottom: 7,
                  child: Container(
                    width: 52,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _frame,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Positioned(
                  left: dotX - 15,
                  top: dotY - 15,
                  child: Opacity(
                    opacity: dotOpacity,
                    child: Transform.scale(
                      scale: dotScale,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: const Color(0x66111111),
                          shape: BoxShape.circle,
                          border: Border.all(color: _white, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _homeIcon(int column, int row) {
    final Offset centre = _iconCentre(column, row);
    final bool app = column == _appColumn && row == _appRow;
    const List<Color> others = [
      Color(0xFFFFB340),
      Color(0xFF34C759),
      Color(0xFFFF6482),
      Color(0xFF8E8CF8),
      Color(0xFF5AC8FA),
      Color(0xFFFF9F0A),
    ];
    return Positioned(
      left: centre.dx - _icon / 2,
      top: centre.dy - _icon / 2,
      child: Container(
        width: _icon,
        height: _icon,
        decoration: BoxDecoration(
          color: app ? _accent : others[(row * 4 + column) % others.length],
          borderRadius: BorderRadius.circular(7),
        ),
      ),
    );
  }

  Widget _tapRing(Offset centre, double progress) {
    final double size = _icon + 26 * progress;
    return Positioned(
      left: centre.dx - size / 2,
      top: centre.dy - size / 2,
      child: Opacity(
        opacity: 1 - progress,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _accent, width: 2),
          ),
        ),
      ),
    );
  }

  /// The app in miniature: a bar, a few lines, a coloured block, and a check
  /// that says it runs the update, shown as much as [updated] says (0 to 1).
  Widget _appCard({required double updated}) {
    return Container(
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(32),
      ),
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _bar(width: 70, height: 10, color: _ink),
          const SizedBox(height: 18),
          Container(
            height: 64,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: 16),
          _bar(width: 118, height: 7, color: _line),
          const SizedBox(height: 9),
          _bar(width: 96, height: 7, color: _line),
          const SizedBox(height: 9),
          _bar(width: 108, height: 7, color: _line),
          const SizedBox(height: 18),
          Opacity(
            opacity: updated,
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: _green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.checkmark,
                    size: 11,
                    color: _white,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Updated',
                  style: TextStyle(
                    color: _green,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar({
    required double width,
    required double height,
    required Color color,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
  }
}
