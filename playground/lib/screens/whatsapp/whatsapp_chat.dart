/// A chat of the WhatsApp demo: bubbles over the wallpaper, and the input bar
/// that rides the keyboard. Android's bars and bubbles are in
/// whatsapp_android.dart.
library;

import 'dart:io' show Platform;

import 'package:dartnative/dartnative.dart';

import 'whatsapp_android.dart';
import 'whatsapp_data.dart';

class WhatsAppChat extends StatefulWidget {
  const WhatsAppChat({super.key, required this.chat});

  final WaChat chat;

  @override
  State<WhatsAppChat> createState() => _WhatsAppChatState();
}

class _WhatsAppChatState extends State<WhatsAppChat> {
  final _field = TextEditingController();
  final _list = FastListController();

  WaChat get _chat => widget.chat;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _send() {
    final text = _field.text.trim();
    if (text.isEmpty) return;
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final time = '${two(now.hour)}:${two(now.minute)}';
    final today = _chat.messages.any((m) => m.day == 'Today');
    setState(() {
      _chat.messages
          .add(WaMessage(text, time, sent: true, day: today ? null : 'Today'));
      _chat
        ..line = text
        ..icon = WaIcons.ticks
        ..time = time;
      _field.clear();
    });
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _list.scrollToBottom());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kWaPaper,
      brightness: Brightness.light,
      // iOS 26: the messages run under the glass of both bars.
      extendBody: isIOS26,
      appBar: Platform.isAndroid ? waAndroidChatBar(_chat) : _bar(),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/whatsapp/wallpaper.png',
                fit: BoxFit.cover),
          ),
          Positioned.fill(child: _messages(context)),
        ],
      ),
      bottomInputBar: Platform.isAndroid
          ? WaAndroidInputBar(field: _field, onSend: _send)
          : _InputBar(field: _field, onSend: _send),
    );
  }

  AppBar _bar() => AppBar(
        backgroundColor: isIOS26 ? const Color(0xFFEFF0E7) : Colors.white,
        centerTitle: false,
        title: Transform.translate(
          offset: Offset(isIOS26 ? -2.9 : 0, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: Image.asset(_chat.photo,
                    width: 40, height: 40, fit: BoxFit.cover),
              ),
              const SizedBox(width: 8),
              Text(
                _chat.name,
                style: const TextStyle(
                  color: kWaInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        actions: [
          BarButtonItem(
            icon: 'video',
            titleStyle: const TextStyle(color: kWaInk),
            onPressed: () {},
          ),
          BarButtonItem(
            icon: 'phone',
            titleStyle: const TextStyle(color: kWaInk),
            onPressed: () {},
          ),
        ],
      );

  Widget _messages(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final messages = _chat.messages;
    return FastList(
      controller: _list,
      reverse: true,
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: isIOS26 ? safe.top + 54 + 8 : 8,
        bottom: isIOS26 ? safe.bottom + 67.7 : 8,
      ),
      itemCount: messages.length,
      // Newest first: the list grows upwards.
      itemBuilder: (_, i) {
        final at = messages.length - 1 - i;
        final message = messages[at];
        if (Platform.isAndroid) {
          final before = at == 0 ? null : messages[at - 1];
          return WaAndroidMessage(
            message: message,
            opensGroup: before == null ||
                before.sent != message.sent ||
                message.day != null,
            isFirst: at == 0,
          );
        }
        final next = at + 1 < messages.length ? messages[at + 1] : null;
        // The last of a group in a row has the tail.
        final endsGroup = next == null ||
            next.sent != message.sent ||
            next.day != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (message.day case final day?) _DayPill(day, first: at == 0),
            Padding(
              padding: EdgeInsets.only(
                  bottom: next == null || next.day != null
                      ? 0
                      : endsGroup
                          ? 8
                          : 4),
              child: _Bubble(message: message, tail: endsGroup),
            ),
          ],
        );
      },
    );
  }
}

// ── The day above its first message ───────────────────────────────────────────

class _DayPill extends StatelessWidget {
  const _DayPill(this.day, {required this.first});

  final String day;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: first ? 4 : 35.7, bottom: 13.3),
        child: Center(
          child: Container(
            height: 19.33,
            padding: const EdgeInsets.symmetric(horizontal: 31),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFEFDFD),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              day,
              style: const TextStyle(
                color: kWaInk,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
}

// ── Bubbles ───────────────────────────────────────────────────────────────────

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.tail});

  final WaMessage message;
  final bool tail;

  static const double _radius = 20;
  static const _unseen = Color(0x00000000);

  Color get _color => message.sent ? kWaSent : Colors.white;

  @override
  Widget build(BuildContext context) {
    final sent = message.sent;
    if (message.kind == WaKind.sticker) {
      return Align(
        alignment: sent ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(message.text, style: const TextStyle(fontSize: 88)),
            _Stamp(message),
          ],
        ),
      );
    }
    final bubble = Stack(
      clipBehavior: Clip.none,
      children: [
        if (tail)
          Positioned(
            right: sent ? -10 : null,
            left: sent ? null : -10,
            bottom: -4,
            child: Icon(sent ? WaIcons.tailSent : WaIcons.tailReceived,
                size: 24, color: _color),
          ),
        switch (message.kind) {
          WaKind.link => _link(),
          WaKind.photo => _photo(),
          WaKind.call => _call(),
          _ => _text(),
        },
        if (message.kind != WaKind.photo)
          Positioned(right: 12, bottom: 4.6, child: _Stamp(message)),
      ],
    );
    return Align(
      alignment: sent ? Alignment.centerRight : Alignment.centerLeft,
      child: message.kind != WaKind.link
          ? bubble
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // A little above the middle.
                const Padding(
                  padding: EdgeInsets.only(bottom: 26.67),
                  child: _ForwardButton(),
                ),
                const SizedBox(width: 8.3),
                bubble,
              ],
            ),
    );
  }

  Widget _text() => Container(
        constraints: const BoxConstraints(maxWidth: 294),
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 10.6),
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Text.rich(
          TextSpan(
            text: message.text,
            children: [
              // The time stands in the corner of the bubble. The same
              // characters, unseen, keep its room at the end of the text, and
              // go to a line of their own when the last one is full.
              TextSpan(
                text: '   ${message.time}${message.sent ? '\u00A0' : ''}',
                style: const TextStyle(fontSize: 12, color: _unseen),
              ),
              if (message.sent)
                TextSpan(
                  text: String.fromCharCode(WaIcons.ticks.codePoint),
                  style: TextStyle(
                      fontFamily: WaIcons.ticks.fontFamily,
                      fontSize: 13.6,
                      color: _unseen),
                ),
            ],
          ),
          // The bubble is as wide as its longest line.
          textWidthBasis: TextWidthBasis.longestLine,
          style: const TextStyle(color: kWaInk, fontSize: 17),
        ),
      );

  Widget _call() => Container(
        width: 200,
        height: 58,
        padding: const EdgeInsets.fromLTRB(9, 9, 12, 9),
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  color: Color(0x14000000), shape: BoxShape.circle),
              child: const Icon(WaIcons.voiceCall, size: 22, color: kWaInk),
            ),
            const SizedBox(width: 9),
            Align(
              alignment: Alignment.topLeft,
              child: Text(
                message.text,
                style: const TextStyle(
                    color: kWaInk, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

  Widget _photo() => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius - 3),
          child: Stack(
            children: [
              Image.asset(message.photo!,
                  width: 240, height: 240, fit: BoxFit.cover),
              Positioned(
                right: 9,
                bottom: 5,
                child: Text(
                  message.time,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      );

  /// A link to a video: its picture, then what its page says.
  Widget _link() => Container(
        width: 220.33,
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 308,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(message.photo!, fit: BoxFit.cover),
                    ),
                    Center(
                      child: Container(
                        width: 73.33,
                        height: 73.33,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xAD000000),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(WaIcons.play,
                            size: 44, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 171.67,
                color: kWaSentPanel,
                padding: const EdgeInsets.fromLTRB(10, 9.33, 10, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.text,
                      maxLines: 2,
                      style: const TextStyle(
                        color: Color(0xFF333832),
                        fontSize: 13,
                        height: 19.33 / 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Ripe tomatoes, garlic and a handful of basil. Watch '
                      'every step, then cook it with the people you love.',
                      maxLines: 4,
                      style: TextStyle(
                        color: Color(0xFF727E6E),
                        fontSize: 13,
                        height: 18.67 / 13,
                      ),
                    ),
                    const SizedBox(height: 16.33),
                    const Row(
                      children: [
                        Icon(CupertinoIcons.link,
                            size: 12, color: Color(0xFF333832)),
                        SizedBox(width: 7),
                        Text(
                          'recipes.example.com',
                          style:
                              TextStyle(color: Color(0xFF333832), fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26.33),
            ],
          ),
        ),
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
              style: const TextStyle(
                  color: kWaStamp, fontSize: 12, letterSpacing: 0.25)),
          if (message.sent) ...[
            const SizedBox(width: 3.4),
            const Icon(WaIcons.ticks, size: 13.6, color: kWaStamp),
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
            color: Color(0xFFBDBDBD), shape: BoxShape.circle),
        child: const Icon(WaIcons.forward, size: 24, color: Color(0xFFF2F2F2)),
      );
}

// ── The input bar ─────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  const _InputBar({required this.field, required this.onSend});

  final TextEditingController field;
  final VoidCallback onSend;

  static const double _size = 40.33;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isIOS26 ? Colors.transparent : Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 5.33),
      child: ListenableBuilder(
        listenable: field,
        builder: (_, __) {
          final writing = field.text.trim().isNotEmpty;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _glass(const Icon(WaIcons.plus, size: 24, color: kWaInk)),
              const SizedBox(width: 7),
              Expanded(child: _textField()),
              const SizedBox(width: 7),
              if (!writing) ...[
                _glass(const Icon(WaIcons.camera, size: 24, color: kWaInk)),
                const SizedBox(width: 7.33),
              ],
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: writing ? onSend : null,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: kWaGreen, shape: BoxShape.circle),
                  child: writing
                      ? const Icon(CupertinoIcons.arrow_up,
                          size: 20, color: Colors.white)
                      : const Icon(WaIcons.mic, size: 24, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _textField() => _surface(
        radius: 20,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: field,
                minLines: 1,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: kWaGreen,
                style: const TextStyle(color: kWaInk, fontSize: 17),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.fromLTRB(14, 9, 4, 10),
                ),
              ),
            ),
            const SizedBox(
              width: 42,
              height: _size,
              child: Center(
                child: Icon(WaIcons.sticker, size: 24, color: kWaInk),
              ),
            ),
          ],
        ),
      );

  Widget _glass(Widget icon) => _surface(
        radius: _size / 2,
        child: SizedBox(
          width: _size,
          height: _size,
          child: Center(child: icon),
        ),
      );

  /// iOS 26 glass; a light gray before it.
  Widget _surface({required double radius, required Widget child}) => isIOS26
      ? GlassEffectContainer(
          borderRadius: BorderRadius.circular(radius),
          brightness: Brightness.light,
          interactive: true,
          child: child,
        )
      : Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF1F1F1),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: child,
        );
}
