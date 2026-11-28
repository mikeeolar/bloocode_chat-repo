import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

import 'chat_strings.dart';

/// Brand colour used when the config sets none.
const Color bloocodeDefaultColor = Color(0xFF0B2368);

const Color _white = Color(0xFFFFFFFF);
const Color _text = Color(0xFF111827);
const Color _muted = Color(0xFF6B7280);

TextStyle _style(Color color, double size, FontWeight weight) => TextStyle(
      color: color,
      fontSize: size,
      height: 1.4,
      fontWeight: weight,
      decoration: TextDecoration.none,
      letterSpacing: 0,
    );

/// Fades its child in and out and ignores touches while hidden.
@internal
class ChatOverlay extends StatelessWidget {
  /// Creates the overlay.
  const ChatOverlay({required this.visible, required this.child, super.key});

  /// Whether the overlay shows.
  final bool visible;

  /// The overlay content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        // Hidden overlays stop animating, so the spinner costs nothing.
        child: TickerMode(
          enabled: visible,
          child: ColoredBox(color: _white, child: child),
        ),
      ),
    );
  }
}

/// The native screen shown while the chat loads.
@internal
class ChatLoadingScreen extends StatelessWidget {
  /// Creates the screen.
  const ChatLoadingScreen({
    required this.color,
    required this.strings,
    super.key,
  });

  /// Indicator colour.
  final Color color;

  /// Text.
  final BloocodeChatStrings strings;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ChatSpinner(color: color),
            const SizedBox(height: 20),
            Text(
              strings.loading,
              textAlign: TextAlign.center,
              style: _style(_muted, 15, FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }
}

/// The native screen shown when the chat cannot load.
@internal
class ChatErrorScreen extends StatelessWidget {
  /// Creates the screen.
  const ChatErrorScreen({
    required this.color,
    required this.strings,
    required this.onRetry,
    this.onClose,
    super.key,
  });

  /// Button colour.
  final Color color;

  /// Text.
  final BloocodeChatStrings strings;

  /// Retry button action.
  final VoidCallback onRetry;

  /// Close button action. No close button when null.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final onClose = this.onClose;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                strings.errorTitle,
                textAlign: TextAlign.center,
                style: _style(_text, 20, FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              strings.errorMessage,
              textAlign: TextAlign.center,
              style: _style(_muted, 15, FontWeight.w400),
            ),
            const SizedBox(height: 28),
            ChatButton(
              label: strings.tryAgain,
              color: color,
              filled: true,
              onPressed: onRetry,
            ),
            if (onClose != null) ...[
              const SizedBox(height: 8),
              ChatButton(
                label: strings.close,
                color: color,
                filled: false,
                onPressed: onClose,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A simple button that needs no design library.
@internal
class ChatButton extends StatefulWidget {
  /// Creates the button.
  const ChatButton({
    required this.label,
    required this.color,
    required this.filled,
    required this.onPressed,
    super.key,
  });

  /// Button text.
  final String label;

  /// Brand colour.
  final Color color;

  /// Filled with [color], or text only.
  final bool filled;

  /// Tap action.
  final VoidCallback onPressed;

  @override
  State<ChatButton> createState() => _ChatButtonState();
}

class _ChatButtonState extends State<ChatButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final foreground = widget.filled
        ? (widget.color.computeLuminance() > 0.5 ? _text : _white)
        : widget.color;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: widget.onPressed,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.7 : 1,
          duration: const Duration(milliseconds: 90),
          child: Container(
            constraints: const BoxConstraints(minWidth: 200, minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: widget.filled ? widget.color : null,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              widget.label,
              style: _style(foreground, 16, FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

/// A spinning arc, so the package needs no design library.
@internal
class ChatSpinner extends StatefulWidget {
  /// Creates the spinner.
  const ChatSpinner({required this.color, this.size = 36, super.key});

  /// Arc colour.
  final Color color;

  /// Width and height.
  final double size;

  @override
  State<ChatSpinner> createState() => _ChatSpinnerState();
}

class _ChatSpinnerState extends State<ChatSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: RotationTransition(
        turns: _controller,
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _ArcPainter(widget.color),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.5;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(rect, 0, math.pi * 2, false, track)
      ..drawArc(rect, -math.pi / 2, math.pi * 0.6, false, arc);
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) => oldDelegate.color != color;
}
