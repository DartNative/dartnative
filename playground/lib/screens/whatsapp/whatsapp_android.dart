/// WhatsApp as it looks on Android: the green title, the search field and the
/// filters over the chats, the floating bottom bar, and the bubbles of a chat
/// with their tail at the top.
library;

import 'package:dartnative/dartnative.dart';

import 'whatsapp_data.dart';

const _green = Color(0xFF1DAA61);
const _darkGreen = Color(0xFF15603E);
const _tint = Color(0xFFD9FDD3);
const _gray = Color(0xFF5B6368);
const _panel = Color(0xFFF7F5F3);
const _edge = Color(0xFFD5D8D9);

/// Where the last button of a bar stands.
const _barEnd = EdgeInsetsDirectional.only(end: 10);

// ── The list of chats ─────────────────────────────────────────────────────────

class WaAndroidList extends StatefulWidget {
  const WaAndroidList({
    super.key,
    required this.chats,
    required this.onOpen,
    required this.menu,
  });

  final List<WaChat> chats;
  final ValueChanged<WaChat> onOpen;

  /// Behind the three dots.
  final List<MenuEntry> menu;

  @override
  State<WaAndroidList> createState() => _WaAndroidListState();
}

class _WaAndroidListState extends State<WaAndroidList> {
  static const _filters = ['All', 'Unread', 'Favorites', 'Groups'];

  final _search = TextEditingController();
  int _tab = 0;
  int _filter = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<WaChat> get _shown => [
        for (final chat in widget.chats)
          if (chat.matches(_search.text) &&
              switch (_filter) {
                1 => chat.unread > 0,
                2 => chat.isFavorite,
                3 => chat.isGroup,
                _ => true,
              })
            chat,
      ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    // Over the home indicator, or a little off the edge.
    final barBottom = bottom < 16 ? 16.0 : bottom;
    return Scaffold(
      backgroundColor: Colors.white,
      brightness: Brightness.light,
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        centerTitle: false,
        title: const Text(
          'WhatsApp',
          style: TextStyle(
              color: _green, fontSize: 23, fontWeight: FontWeight.w700),
        ),
        actionsPadding: _barEnd,
        actions: [
          BarButtonItem(
            fontIcon: WaIcons.cameraAndroid,
            titleStyle: const TextStyle(color: kWaInk),
            onPressed: () {},
          ),
          const SizedBox(width: 2),
          BarButtonItem(
            fontIcon: MaterialIcons.more_vert,
            titleStyle: const TextStyle(color: kWaInk),
            menu: widget.menu,
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: _tab == 0
                ? _list(barBottom)
                : const Center(
                    child: Text(
                      'This demo has the chats only.',
                      style: TextStyle(color: _gray, fontSize: 14),
                    ),
                  ),
          ),
          if (_tab == 0) ...[
            Positioned(
              right: 24,
              bottom: barBottom + _FloatingBar.height + 16 + 56 + 20,
              child: const _AssistantButton(),
            ),
            Positioned(
              right: 16,
              bottom: barBottom + _FloatingBar.height + 16,
              child: const _NewChatButton(),
            ),
          ],
          Positioned(
            left: 16,
            right: 16,
            bottom: barBottom,
            child: _FloatingBar(
              selected: _tab,
              unread: widget.chats.where((c) => c.unread > 0).length,
              onSelected: (i) => setState(() => _tab = i),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(double barBottom) {
    final shown = _shown;
    return ListView(
      padding: EdgeInsets.only(bottom: barBottom + _FloatingBar.height + 16),
      children: [
        _searchField(),
        SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _FilterChip(
              label: _filters[i],
              selected: i == _filter,
              onTap: () => setState(() => _filter = i),
            ),
          ),
        ),
        const SizedBox(height: 17),
        if (_filter == 0 && _search.text.isEmpty) const _ArchivedRow(),
        for (final chat in shown)
          _ChatRow(
            key: ValueKey(chat.name),
            chat: chat,
            onTap: () => widget.onOpen(chat),
          ),
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 48),
            child: Text(
              'No chats found',
              textAlign: TextAlign.center,
              style: TextStyle(color: _gray, fontSize: 14),
            ),
          ),
      ],
    );
  }

  Widget _searchField() => Container(
        height: 48,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 24),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const Icon(WaIcons.searchAndroid, size: 24, color: _gray),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                cursorColor: _green,
                textInputAction: TextInputAction.search,
                style: const TextStyle(color: kWaInk, fontSize: 16),
                decoration: const InputDecoration(
                  hintText: 'Ask Meta AI or Search',
                  hintStyle: TextStyle(color: _gray),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ],
        ),
      );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? _tint : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: selected ? const Color(0xFFB4DDB1) : _edge),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? _darkGreen : _gray,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
}

class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow();

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () {},
        child: const SizedBox(
          height: 47,
          child: Row(
            children: [
              SizedBox(
                width: 72,
                child: Icon(WaIcons.archiveAndroid, size: 24, color: _gray),
              ),
              Expanded(
                child: Text(
                  'Archived',
                  style: TextStyle(
                      color: _gray, fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '2',
                style: TextStyle(
                    color: _gray, fontSize: 12, fontWeight: FontWeight.w500),
              ),
              SizedBox(width: 23),
            ],
          ),
        ),
      );
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({super.key, required this.chat, required this.onTap});

  final WaChat chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isNew = chat.unread > 0;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 76,
        child: Row(
          children: [
            SizedBox(width: 72, child: Center(child: _photo())),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kWaInk,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        chat.time,
                        style: TextStyle(
                          color: isNew ? _green : _gray,
                          fontSize: 12,
                          fontWeight: isNew ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 20,
                    child: Row(
                      children: [
                        if (chat.icon case final icon?) ...[
                          Icon(
                              icon == WaIcons.ticks
                                  ? WaIcons.ticksAndroid
                                  : icon,
                              size: 16,
                              color: _gray),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            chat.line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _gray, fontSize: 14),
                          ),
                        ),
                        if (isNew) ...[
                          const SizedBox(width: 12),
                          _Count(chat.unread),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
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
    if (!chat.hasStatus) return round(48);
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _green, width: 2),
      ),
      child: round(44),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Container(
        height: 20,
        constraints: const BoxConstraints(minWidth: 20),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: _green, borderRadius: BorderRadius.circular(10)),
        child: Text(
          '$count',
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
        ),
      );
}

// ── What floats over the list ─────────────────────────────────────────────────

class _FloatingBar extends StatelessWidget {
  const _FloatingBar({
    required this.selected,
    required this.unread,
    required this.onSelected,
  });

  static const double height = 67;
  static const _icons = [
    ('Chats', WaIcons.chatsAndroid),
    ('Updates', WaIcons.updates),
    ('Communities', WaIcons.communitiesAndroid),
    ('Calls', WaIcons.callAndroid),
  ];

  final int selected;
  final int unread;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => GestureDetector(
        // Between two tabs, the tap stays here too.
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: _bar(),
      );

  Widget _bar() => Container(
        height: height,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (i, (label, icon)) in _icons.indexed)
              Semantics(
                button: true,
                selected: i == selected,
                label: label,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 65,
                    height: 51,
                    decoration: BoxDecoration(
                      color: i == selected ? _tint : const Color(0x00D9FDD3),
                      borderRadius: BorderRadius.circular(25.5),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(icon,
                            size: 24,
                            color: i == selected ? _darkGreen : kWaInk),
                        if (i == 0 && unread > 0)
                          Positioned(
                            left: 36,
                            top: 6,
                            child: _Dot(unread),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// The number of chats with something new, on the Chats tab.
class _Dot extends StatelessWidget {
  const _Dot(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Container(
        width: 16,
        height: 16,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: _green, shape: BoxShape.circle),
        child: Text(
          '$count',
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
        ),
      );
}

const _lift = [
  BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
];

// Neither opens anything in this demo: each keeps the tap from the chat
// below it.
class _NewChatButton extends StatelessWidget {
  const _NewChatButton();

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(16),
            boxShadow: _lift,
          ),
          child: const Icon(WaIcons.newChat, size: 24, color: Colors.white),
        ),
      );
}

class _AssistantButton extends StatelessWidget {
  const _AssistantButton();

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(12),
            boxShadow: _lift,
          ),
          child: Image.asset('assets/whatsapp/assistant.png',
              width: 24, height: 24),
        ),
      );
}

// ── A chat ────────────────────────────────────────────────────────────────────

AppBar waAndroidChatBar(WaChat chat) => AppBar(
      backgroundColor: Colors.white,
      centerTitle: false,
      actionsPadding: _barEnd,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 5),
          ClipOval(
            child: Image.asset(chat.photo,
                width: 40, height: 40, fit: BoxFit.cover),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(chat.name,
                  style: const TextStyle(color: kWaInk, fontSize: 17)),
              const Text('online',
                  style: TextStyle(color: kWaInk, fontSize: 13)),
            ],
          ),
        ],
      ),
      actions: [
        BarButtonItem(
          fontIcon: WaIcons.videoAndroid,
          titleStyle: const TextStyle(color: kWaInk),
          onPressed: () {},
        ),
        const SizedBox(width: 8),
        BarButtonItem(
          fontIcon: WaIcons.callAndroid,
          titleStyle: const TextStyle(color: kWaInk),
          onPressed: () {},
        ),
        const SizedBox(width: 2),
        BarButtonItem(
          fontIcon: MaterialIcons.more_vert,
          titleStyle: const TextStyle(color: kWaInk),
          menu: [
            for (final title in const [
              'View contact',
              'Search',
              'Mute notifications',
              'Chat theme',
            ])
              MenuAction(title: title, onTap: () {}),
          ],
        ),
      ],
    );

/// One message, under its day where it opens one.
class WaAndroidMessage extends StatelessWidget {
  const WaAndroidMessage({
    super.key,
    required this.message,
    required this.opensGroup,
    required this.isFirst,
  });

  final WaMessage message;

  /// The first of a group in a row has the tail.
  final bool opensGroup;
  final bool isFirst;

  static const _corner = Radius.circular(12);

  Color get _color => message.sent ? _tint : Colors.white;

  @override
  Widget build(BuildContext context) {
    final sent = message.sent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (message.day case final day?) _pill(day),
        if (isFirst) _notice(),
        Padding(
          padding: EdgeInsets.only(top: opensGroup ? 8 : 2),
          child: Align(
            alignment: sent ? Alignment.centerRight : Alignment.centerLeft,
            child: switch (message.kind) {
              WaKind.sticker => _sticker(),
              WaKind.link => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _ForwardButton(),
                    const SizedBox(width: 10),
                    _bubble(_link()),
                  ],
                ),
              WaKind.photo => _bubble(_photo()),
              WaKind.call => _bubble(_call()),
              WaKind.text => _bubble(_text()),
            },
          ),
        ),
      ],
    );
  }

  Widget _pill(String day) => Center(
        child: Container(
          margin: const EdgeInsets.only(top: 10, bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            day,
            style: const TextStyle(
                color: _gray, fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      );

  Widget _notice() => Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 316),
          margin: const EdgeInsets.only(top: 4, bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEFD5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'The people and the messages of this demo are invented. What you '
            'write stays on this phone.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _gray, fontSize: 12.5),
          ),
        ),
      );

  Widget _bubble(Widget child) => Stack(
        clipBehavior: Clip.none,
        children: [
          if (opensGroup)
            Positioned(
              right: message.sent ? -12 : null,
              left: message.sent ? null : -12,
              top: -6,
              child: Icon(
                message.sent
                    ? WaIcons.tailSentAndroid
                    : WaIcons.tailReceivedAndroid,
                size: 24,
                color: _color,
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: _color,
              borderRadius: const BorderRadius.all(_corner),
            ),
            child: child,
          ),
          if (message.kind != WaKind.photo)
            Positioned(right: 8, bottom: 5, child: _Stamp(message)),
        ],
      );

  Widget _text() => Container(
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.fromLTRB(9, 6, 9, 7),
        child: Text.rich(
          TextSpan(
            text: message.text,
            children: [
              // The room of the stamp in the corner: the same characters,
              // unseen, at the end of the text.
              TextSpan(
                text: '   ${message.time}${message.sent ? '\u00A0' : ''}',
                style:
                    const TextStyle(fontSize: 11, color: Color(0x00000000)),
              ),
              if (message.sent)
                TextSpan(
                  text: String.fromCharCode(WaIcons.ticksAndroid.codePoint),
                  style: TextStyle(
                      fontFamily: WaIcons.ticksAndroid.fontFamily,
                      fontSize: 16,
                      color: const Color(0x00000000)),
                ),
            ],
          ),
          textWidthBasis: TextWidthBasis.longestLine,
          style: const TextStyle(color: kWaInk, fontSize: 16),
        ),
      );

  Widget _call() => Container(
        width: 210,
        height: 60,
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  color: Color(0x12000000), shape: BoxShape.circle),
              child: const Icon(MaterialIcons.call, size: 22, color: _gray),
            ),
            const SizedBox(width: 10),
            Align(
              alignment: Alignment.topLeft,
              child: Text(
                message.text,
                style: const TextStyle(
                    color: kWaInk, fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );

  Widget _photo() => Padding(
        padding: const EdgeInsets.all(4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Stack(
            children: [
              Image.asset(message.photo!,
                  width: 256, height: 256, fit: BoxFit.cover),
              Positioned(
                right: 8,
                bottom: 5,
                child: Text(
                  message.time,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      );

  /// A link: a small picture, then what its page says.
  Widget _link() => Container(
        width: 256,
        padding: const EdgeInsets.fromLTRB(3, 3, 3, 25),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 80,
            color: const Color(0x0C15603E),
            child: Row(
              children: [
                Image.asset(message.photo!,
                    width: 80, height: 80, fit: BoxFit.cover),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: kWaInk,
                            fontSize: 14,
                            fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Ripe tomatoes, garlic and a handful of basil.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _gray, fontSize: 12),
                      ),
                      const SizedBox(height: 5),
                      const Row(
                        children: [
                          Icon(MaterialIcons.link, size: 16, color: kWaInk),
                          SizedBox(width: 4),
                          Text(
                            'recipes.example.com',
                            style: TextStyle(color: kWaInk, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      );

  Widget _sticker() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(message.text, style: const TextStyle(fontSize: 88)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _color,
              borderRadius: BorderRadius.circular(11),
            ),
            child: _Stamp(message),
          ),
        ],
      );
}

/// When a message came, and that it was read.
class _Stamp extends StatelessWidget {
  const _Stamp(this.message);

  final WaMessage message;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message.time,
              style: const TextStyle(color: _gray, fontSize: 11)),
          if (message.sent) ...[
            const SizedBox(width: 3),
            const Icon(WaIcons.ticksAndroid, size: 16, color: _gray),
          ],
        ],
      );
}

class _ForwardButton extends StatelessWidget {
  const _ForwardButton();

  @override
  Widget build(BuildContext context) => Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
            color: Color(0xFFBDBAB6), shape: BoxShape.circle),
        child: const Icon(WaIcons.forwardAndroid, size: 24, color: Colors.white),
      );
}

/// The white field and the round button beside it, over the wallpaper's color.
class WaAndroidInputBar extends StatelessWidget {
  const WaAndroidInputBar(
      {super.key, required this.field, required this.onSend});

  final TextEditingController field;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    Widget icon(IconData icon) => SizedBox(
          width: 44,
          height: 48,
          child: Center(child: Icon(icon, size: 24, color: _gray)),
        );
    return Container(
      color: kWaPaper,
      padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
      child: ListenableBuilder(
        listenable: field,
        builder: (_, __) {
          final writing = field.text.trim().isNotEmpty;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      icon(WaIcons.stickersAndroid),
                      Expanded(
                        child: TextField(
                          controller: field,
                          minLines: 1,
                          maxLines: 5,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          cursorColor: _green,
                          style: const TextStyle(color: kWaInk, fontSize: 17),
                          decoration: const InputDecoration(
                            hintText: 'Message',
                            hintStyle: TextStyle(color: _gray),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      icon(WaIcons.clipAndroid),
                      if (!writing) icon(WaIcons.cameraAndroid),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: writing ? onSend : null,
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: _green, shape: BoxShape.circle),
                  child: Icon(writing ? WaIcons.sendAndroid : MaterialIcons.mic,
                      size: 24, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
