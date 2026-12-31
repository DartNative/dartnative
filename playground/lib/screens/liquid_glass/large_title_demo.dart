/// Liquid Glass — the BARS, part 2: `AppBar.largeTitle` and
/// `AppBar.searchBar` on the iOS 26 see-through bar. The title, the search
/// field under it, the way both fold into the bar and the blur at its edge
/// are the system's own. Deliberately LIGHT-themed: the blur needs a light
/// surface to read.
///
/// UIKit only folds a large title over a native scroll view. The list here
/// is an ordinary Dart ListView, and that is one.
import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';

class LargeTitleDemo extends StatefulWidget {
  const LargeTitleDemo({super.key});

  @override
  State<LargeTitleDemo> createState() => _LargeTitleDemoState();
}

class _LargeTitleDemoState extends State<LargeTitleDemo> {
  bool _showSubtitle = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Fixed-LIGHT screen (white by design, both app themes): pin dark status
    // icons. The Navigator restores the previous style on pop.
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.light,
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ));
  }

  static const _chats = [
    ('Ava', 'See you at the demo tomorrow!', '17:02'),
    ('Bruno', 'The glass bar looks unreal 👌', '16:48'),
    ('Chiara', 'Push the new build when ready', '16:30'),
    ('Dario', 'Large title collapse = chef\'s kiss', '15:55'),
    ('Elena', 'Can you send the TestFlight link?', '15:21'),
    ('Fede', 'Rows stay visible under the bar 🤯', '14:47'),
    ('Gaia', 'That scroll-edge blur is native right?', '14:12'),
    ('Hugo', 'Shipping it', '13:58'),
    ('Ines', 'Reverse-tracking follows the finger', '13:20'),
    ('Luca', 'No SliverAppBar in sight', '12:44'),
    ('Marta', 'The band fades exactly like Messages', '12:10'),
    ('Nico', 'Try the pull-down stretch', '11:35'),
    ('Olga', 'Rotation mid-scroll holds up', '11:02'),
    ('Paolo', 'This is the Feed look from the article', '10:40'),
    ('Rita', 'Morning! Build is green', '09:15'),
    ('Sara', 'The small title fades in on cue', '08:50'),
    ('Tom', 'Edge ramp keeps it legible', '08:22'),
    ('Vera', 'Clear bar, zero frost — love it', '07:58'),
  ];

  @override
  Widget build(BuildContext context) {
    final padTop = MediaQuery.paddingOf(context).top;
    final query = _query.trim().toLowerCase();
    final searching = query.isNotEmpty;
    return Scaffold(
      // Body extends under the bar so the scroll-edge ramp has content to
      // act on (a body that starts below the bar clips at its own edge).
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Chats',
          style: TextStyle(
            color: Color(0xFF111111),
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        // Live-toggled bar subtitle (the ⓘ action): a second line under the
        // bar title — here fed by plain Dart state (the list length).
        subtitle: _showSubtitle
            ? Text(
                '${_chats.length} chats',
                style: const TextStyle(
                  color: Color(0xFF6B6B70),
                  fontSize: 12,
                ),
              )
            : null,
        actions: [
          // CupertinoIcons render on BOTH platforms (font glyphs) — no
          // adaptive branch needed on this deliberately iOS-styled screen.
          BarButtonItem(
            fontIcon: CupertinoIcons.info_circle,
            titleStyle: const TextStyle(color: Color(0xFF111111)),
            onPressed: () => setState(() => _showSubtitle = !_showSubtitle),
          ),
        ],
        largeTitle: const Text(
          'Chats',
          style: TextStyle(
            color: Color(0xFF111111),
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
        ),
        // Under the large title, where the system puts it. Android's search
        // bar takes the title's place instead, so this screen leaves it out.
        searchBar: isIOS26
            ? SearchBar(
                hintText: 'Search',
                onChanged: (text) => setState(() => _query = text),
              )
            : null,
        // NO backgroundColor → the fully CLEAR iOS 26 bar: glass lives on
        // the controls, the surface stays see-through, and the system
        // scroll-edge ramp (not a frost sheet) keeps the region legible.
      ),
      backgroundColor: const Color(0xFFFFFFFF),
      body: ListView(
        // Clearance handoff: with the body extended, content starts at the
        // screen top — clear the status inset + bar strip + large-title
        // band on iOS 26 (bar + composed header pre-26). The search field
        // and the subtitle need no more: the list moves down for them.
        // Android: the height of Material's open title bar under this large
        // a title, and one line more with a subtitle.
        padding: EdgeInsets.only(
          top: padTop +
              (isIOS26
                  ? 108
                  : Platform.isAndroid
                      ? (_showSubtitle ? 144 : 120)
                      : 56),
          bottom: 40,
        ),
        children: [
          if (!searching)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                isIOS26
                    ? 'Scroll: the search field folds away, then the large '
                        'title slides under the bar and the small one fades '
                        'in. Going back follows your finger. Rows stay '
                        'visible under the bar through the system\'s blur. '
                        'Tap the search field to filter the chats, and ⓘ for '
                        'a line with the chat count.'
                    : 'Scroll: the large title slides under the bar and the '
                        'small one fades in. Going back follows your finger. '
                        'Tap ⓘ for a line with the chat count.',
                style: const TextStyle(color: Color(0xFF6B6B70), fontSize: 13),
              ),
            ),
          for (final (name, preview, time) in _chats.where((chat) =>
              '${chat.$1} ${chat.$2}'.toLowerCase().contains(query)))
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F2F7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5F0FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          name.substring(0, 1),
                          style: const TextStyle(
                            color: Color(0xFF0A84FF),
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: Color(0xFF111111),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            preview,
                            style: const TextStyle(
                              color: Color(0xFF6B6B70),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: const TextStyle(
                        color: Color(0xFF6B6B70),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!searching)
            const Padding(
              padding: EdgeInsets.only(left: 28, right: 28, top: 16),
              child: Text(
                'WHY NATIVE MATTERS — this collapse is the system\'s own '
                'large-title behavior, and it\'s driven by an ordinary Dart '
                'ListView. The system only runs it when the scrolling '
                'content is a native scroll view — and here it is, so the '
                'bar and the content coordinate the way UIKit always has.',
                style: TextStyle(color: Color(0xFF9A9AA0), fontSize: 12),
              ),
            ),
          if (!isIOS26)
            const Padding(
              padding: EdgeInsets.only(left: 28, right: 28, top: 12),
              child: Text(
                'On iOS 26 and later this screen has Apple\'s large title '
                'with a search field under it, on a see-through bar.',
                style: TextStyle(color: Color(0xFF9A9AA0), fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
