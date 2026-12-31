/// WhatsApp, two of its screens: the list of chats and a chat.
///
/// On iPhone the bars are the system's own. The large title and the search
/// field under it close as the list goes up, the buttons of the top bar turn
/// into the chat's when one opens, the "…" button grows into its menu, and the
/// bottom bar takes the photo of the You tab as it takes an icon. Android has
/// WhatsApp's own look there (whatsapp_android.dart).
library;

import 'dart:async' show Timer;
import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';

import '../home/demo_ui.dart';
import 'whatsapp_android.dart';
import 'whatsapp_chat.dart';
import 'whatsapp_data.dart';

class WhatsAppDemo extends StatefulWidget {
  const WhatsAppDemo({super.key});

  @override
  State<WhatsAppDemo> createState() => _WhatsAppDemoState();
}

class _WhatsAppDemoState extends State<WhatsAppDemo> {
  static const _chatsTab = 3;

  /// Chats with something new that the demo's short list does not reach.
  static const _unreadBelow = 41;

  final _chats = waChats();
  int _tab = _chatsTab;

  /// What the search field holds.
  String _query = '';

  /// True while the "Ask Meta AI" button shows its label.
  final _assistantLabel = ValueNotifier(true);

  /// Hides the label 3 seconds after the screen opens, as WhatsApp does. If it
  /// were hidden on the first scroll, the button would shrink while the list
  /// moves.
  Timer? _assistantTimer;

  int get _unread => _unreadBelow + _chats.where((c) => c.unread > 0).length;

  /// The white page needs dark status bar icons, whatever the app's theme is.
  void _styleSystemBars() =>
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarBrightness: Brightness.light,
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ));

  @override
  void initState() {
    super.initState();
    _styleSystemBars();
    _assistantTimer =
        Timer(const Duration(seconds: 3), () => _assistantLabel.value = false);
  }

  @override
  void dispose() {
    _assistantTimer?.cancel();
    _assistantLabel.dispose();
    SystemChrome.setSystemUIOverlayStyle(playgroundOverlayStyle());
    super.dispose();
  }

  Future<void> _open(WaChat chat) async {
    if (chat.unread > 0) setState(() => chat.unread = 0);
    await Navigator.push(
      context,
      PageRoute(
        builder: (_) => WhatsAppChat(chat: chat),
        settings: '/whatsapp-chat',
      ),
    );
    if (!mounted) return;
    _styleSystemBars();
    // The chat may have a new last message.
    setState(() {});
  }

  /// The menu of the "…" button. On Android it is Material's, behind the three
  /// dots, and has no icons.
  List<MenuEntry> get _menu => [
        MenuAction(
          title: 'Select chats',
          icon: Platform.isIOS ? WaIcons.select : null,
          onTap: () {},
        ),
        MenuAction(
          title: 'Read all',
          icon: Platform.isIOS ? WaIcons.readAll : null,
          onTap: () => setState(() {
            for (final chat in _chats) {
              chat.unread = 0;
            }
          }),
        ),
        MenuAction(
          title: 'Leave demo',
          icon: Platform.isIOS ? WaIcons.leave : null,
          onTap: () => Navigator.pop(context),
        ),
      ];

  static const _titles = ['Updates', 'Calls', 'Communities', 'Chats', 'You'];

  @override
  Widget build(BuildContext context) {
    if (Platform.isAndroid) {
      return WaAndroidList(chats: _chats, onOpen: _open, menu: _menu);
    }
    return Scaffold(
      backgroundColor: Colors.white,
      brightness: Brightness.light,
      // iOS 26: the list runs under both glass bars.
      extendBody: isIOS26,
      appBar: AppBar(
        backgroundColor: isIOS26 ? null : Colors.white,
        title: Text(_titles[_tab], style: const TextStyle(color: kWaInk)),
        largeTitle: Text(
          _titles[_tab],
          style: const TextStyle(
            color: Colors.black,
            fontSize: 34,
            fontWeight: FontWeight.w700,
          ),
        ),
        searchBar: _tab == _chatsTab
            ? SearchBar(
                hintText: 'Ask Meta AI or Search',
                backgroundColor: const Color(0xFFF6F5F4),
                onChanged: (text) => setState(() => _query = text),
              )
            : null,
        leading: BarButtonItem(
          icon: 'ellipsis',
          titleStyle: const TextStyle(color: kWaInk),
          menu: _menu,
        ),
        actions: [
          BarButtonItem(
            icon: 'camera.fill',
            titleStyle: const TextStyle(color: kWaInk),
            onPressed: () {},
          ),
          // Splits the two into a capsule each.
          const SizedBox(width: 8),
          BarButtonItem(
            icon: 'plus',
            prominent: true,
            titleStyle: const TextStyle(color: kWaGreen),
            onPressed: () {},
          ),
        ],
      ),
      body: _tab == _chatsTab
          ? Stack(
              children: [
                Positioned.fill(child: _list(context)),
                Positioned(
                  right: 16,
                  bottom: isIOS26 ? 99 : 16,
                  child: ValueListenableBuilder(
                    valueListenable: _assistantLabel,
                    builder: (_, label, __) =>
                        _AssistantButton(showLabel: label),
                  ),
                ),
              ],
            )
          : const Center(
              child: Text(
                'This demo has the chats only.',
                style: TextStyle(color: kWaGray, fontSize: 15),
              ),
            ),
      bottomNavigationBar: _tabBar(),
    );
  }

  Widget _list(BuildContext context) {
    final edges = MediaQuery.paddingOf(context);
    return ListView(
      padding: EdgeInsets.only(
        // iOS 26: the list starts behind the bar, below its large title. The
        // search field makes the bar taller, and the list goes down with it.
        top: isIOS26 ? edges.top + 108 : 0,
        bottom: isIOS26 ? edges.bottom + 66 : 80,
      ),
      children: [
        if (_query.isEmpty) const _ArchivedRow(),
        for (final chat in _chats)
          if (chat.matches(_query))
            _ChatRow(
              key: ValueKey(chat.name),
              chat: chat,
              onTap: () => _open(chat),
            ),
      ],
    );
  }

  Widget _tabBar() {
    Widget badge(int count, Widget icon) => Badge(
          count: count == 0 ? null : count,
          badgeColor: kWaGreen,
          labelColor: Colors.white,
          child: icon,
        );
    return BottomNavigationBar(
      currentIndex: _tab,
      onTap: (i) => setState(() => _tab = i),
      backgroundColor: Colors.white,
      iconColor: kWaInk,
      selectedIconColor: kWaInk,
      labelFontStyle: const TextStyle(color: kWaInk),
      selectedLabelFontStyle: const TextStyle(color: kWaInk),
      items: [
        BottomNavigationBarItem(
          label: 'Updates',
          icon: Image.asset('assets/whatsapp/tab_updates.png',
              width: 26, height: 26),
        ),
        BottomNavigationBarItem(
          label: 'Calls',
          icon: badge(9, const Icon(WaIcons.phone)),
        ),
        BottomNavigationBarItem(
          label: 'Communities',
          icon: const Icon(WaIcons.communities),
        ),
        BottomNavigationBarItem(
          label: 'Chats',
          icon: badge(_unread, const Icon(WaIcons.chats)),
        ),
        BottomNavigationBarItem(
          label: 'You',
          icon: Image.asset('assets/whatsapp/tab_you.png',
              width: 32, height: 32),
        ),
      ],
    );
  }
}

// ── The archived chats ────────────────────────────────────────────────────────

class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 51,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Under the middle of the photos.
            const SizedBox(
              width: 84,
              child: Padding(
                padding: EdgeInsets.only(left: 4),
                child: Center(
                  child: Icon(CupertinoIcons.archivebox,
                      size: 20, color: kWaGray),
                ),
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.only(right: 5),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: kWaLine)),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Archived',
                        style: TextStyle(
                          color: kWaGray,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text('4', style: TextStyle(color: kWaGray, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

// ── A chat in the list ────────────────────────────────────────────────────────

class _ChatRow extends StatelessWidget {
  const _ChatRow({super.key, required this.chat, required this.onTap});

  final WaChat chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isNew = chat.unread > 0;
    final time = Text(
      chat.time,
      style: TextStyle(color: isNew ? kWaGreen : kWaGray, fontSize: 15),
    );
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 80.33,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 84,
              child: Align(
                alignment: Alignment.topLeft,
                child: _photo(),
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: kWaLine)),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // The time and the badge end a hair past the line.
                    Positioned(
                      left: 0,
                      right: -1.33,
                      top: 8.5,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        children: [
                          Expanded(
                            child: Text(
                              chat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: kWaInk,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          time,
                        ],
                      ),
                    ),
                    // Two lines at most, clear of the badge.
                    Positioned(left: 0, right: 34, top: 29.67, child: _line()),
                    if (isNew)
                      Positioned(
                        right: -1.33,
                        top: 34,
                        child: _UnreadBadge(count: chat.unread),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photo() {
    Widget round(double size) => ClipOval(
          child: Image.asset(chat.photo,
              width: size, height: size, fit: BoxFit.cover),
        );
    if (!chat.hasStatus) {
      return Padding(
        padding: const EdgeInsets.only(left: 16, top: 9),
        child: round(56),
      );
    }
    return Container(
      width: 60,
      height: 60,
      margin: const EdgeInsets.only(left: 14, top: 7),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: kWaRing, width: 2),
      ),
      child: Center(child: round(51)),
    );
  }

  Widget _line() => Text.rich(
        TextSpan(
          children: [
            // The icon is a character of the line, so a second line starts
            // under it. The space after it does not break.
            if (chat.icon case final icon?)
              TextSpan(
                text: '${String.fromCharCode(icon.codePoint)}\u00A0',
                style: TextStyle(
                    fontFamily: icon.fontFamily, fontSize: 16, height: 20 / 16),
              ),
            TextSpan(text: chat.line),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: kWaGray, fontSize: 15, height: 20 / 15),
      );
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
        width: 18,
        height: 18,
        alignment: Alignment.center,
        decoration:
            const BoxDecoration(color: kWaGreen, shape: BoxShape.circle),
        child: Text(
          '$count',
          style: const TextStyle(color: Colors.white, fontSize: 13),
        ),
      );
}

// ── The assistant's button ────────────────────────────────────────────────────

/// In WhatsApp this button opens the chat with the assistant. The demo does not
/// have that chat, so a tap does nothing.
class _AssistantButton extends StatelessWidget {
  const _AssistantButton({required this.showLabel});

  /// Shows "Ask Meta AI" next to the icon.
  final bool showLabel;

  static const double _size = 46;
  static const double _labelWidth = 155;
  static const _shadow = BoxShadow(
    color: Color(0x1F000000),
    blurRadius: 24,
    offset: Offset(0, 6),
  );

  @override
  Widget build(BuildContext context) {
    final button = AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOut,
      width: showLabel ? _labelWidth : _size,
      height: _size,
      // The Stack clips the label while the button shrinks.
      child: Stack(
        children: [
          Positioned(
            left: 7.5,
            top: 7.5,
            child: Image.asset('assets/whatsapp/assistant.png',
                width: 31, height: 31),
          ),
          const Positioned(
            left: 47,
            top: 0,
            bottom: 0,
            child: Center(
              child: Text(
                'Ask Meta AI',
                maxLines: 1,
                style: TextStyle(
                  color: kWaInk,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (isIOS26) {
      return GlassEffectContainer(
        borderRadius: BorderRadius.circular(_size / 2),
        brightness: Brightness.light,
        interactive: true,
        shadow: _shadow,
        child: button,
      );
    }
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [_shadow],
      ),
      child: button,
    );
  }
}
