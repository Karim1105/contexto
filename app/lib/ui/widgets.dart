import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Display data per language code: name, variant, and the name in its own language.
const langInfo = {
  'en': (name: 'English', variant: '', native: 'English'),
  'es': (name: 'Spanish', variant: '', native: 'Español'),
  'es-ES': (name: 'Spanish', variant: 'Spain', native: 'España'),
  'es-419': (name: 'Spanish', variant: 'Latin America', native: 'Latinoamérica'),
  'ar': (name: 'Arabic', variant: 'Standard', native: 'الفصحى'),
  'ar-EG': (name: 'Arabic', variant: 'Egyptian', native: 'المصرية'),
};

String shortLang(String code) => switch (code) {
      'es-ES' => 'ES (Spain)',
      'es-419' => 'ES (LatAm)',
      'ar-EG' => 'AR (Egypt)',
      _ => code.toUpperCase(),
    };

/// What each tone does, shown as a tooltip on the tone tabs.
const presetHints = {
  'general': 'Neutral, everyday wording',
  'friendly': 'Casual and warm, the way friends talk (tú, slang where it fits)',
  'formal': 'Polite and respectful (usted, full sentences)',
  'political': 'Measured, diplomatic, the vocabulary of news and politics',
  'business': 'Clear, professional, the way emails and reports are written',
  'academic': 'Precise and formal, for papers and university work',
  'legal': 'Exact legal terms; nothing paraphrased',
  'medical': 'Correct clinical terms',
  'technical': 'Keeps technical terms and product names intact',
};

/// Andalusian star-and-cross lattice: interlaced eight-point stars with small diamonds between.
class TilePainter extends CustomPainter {
  TilePainter(this.color, {this.cell = 64, this.stroke = 1});

  final Color color;
  final double cell, stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final path = Path();
    final r = cell * 0.36, d = cell * 0.13;
    for (var y = 0.0; y <= size.height + cell; y += cell) {
      for (var x = 0.0; x <= size.width + cell; x += cell) {
        square(path, Offset(x, y), r, 0);
        square(path, Offset(x, y), r, math.pi / 4);
        path.addOval(Rect.fromCircle(center: Offset(x, y), radius: r * 0.42));
        square(path, Offset(x + cell / 2, y + cell / 2), d, math.pi / 4);
      }
    }
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  static void square(Path p, Offset c, double r, double rot) {
    for (var i = 0; i < 4; i++) {
      final a = rot + math.pi / 4 + i * math.pi / 2;
      final pt = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
  }

  @override
  bool shouldRepaint(TilePainter old) => old.color != color || old.cell != cell;
}

/// The app mark: a saffron horseshoe arch (the Andalusian doorway) with a star inside.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40, this.tile = true});

  final double size;

  /// false draws only the arch and star (Android adaptive-icon foreground).
  final bool tile;

  @override
  Widget build(BuildContext context) =>
      SizedBox.square(dimension: size, child: CustomPaint(painter: _LogoPainter(tile)));
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.tile);

  final bool tile;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final rect = Offset.zero & s;
    if (tile) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(w * 0.27)),
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2B4FA3), Color(0xFF132865)])
              .createShader(rect),
      );
    }
    final c = Offset(w / 2, w * 0.47), r = w * 0.25, foot = w * 0.80;
    const open = 0.5; // radians below the horizontal where the arch narrows into its legs
    final arch = Path()
      ..moveTo(c.dx + r * math.cos(math.pi - open), foot)
      ..lineTo(c.dx + r * math.cos(math.pi - open), c.dy + r * math.sin(math.pi - open))
      ..arcTo(Rect.fromCircle(center: c, radius: r), math.pi - open, math.pi + 2 * open, false)
      ..lineTo(c.dx + r * math.cos(open), foot);
    canvas.drawPath(
      arch,
      Paint()
        ..color = const Color(0xFFEDB14A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.075
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final star = Path();
    TilePainter.square(star, c, r * 0.5, 0);
    TilePainter.square(star, c, r * 0.5, math.pi / 4);
    canvas.drawPath(star, Paint()..color = const Color(0xFFFBF6EA));
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.tile != tile;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 26, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Logo(size: size * 1.15),
        SizedBox(width: size * 0.38),
        Text('Contexto', style: serif(size, color: color ?? Brand.of(context).ink)),
      ]);
}

/// Page title, an optional line of plain facts under it, and actions on the right.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: b.ink)),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle!, style: TextStyle(color: b.muted, fontSize: 13.5)),
              ),
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}

/// Small square-cornered label for metadata ("Egyptian", "Recommended").
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.of(context).muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
      child: Text(text,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: c, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 7});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

/// A bordered box whose children are separated by hairlines (settings, history, model lists).
class Group extends StatelessWidget {
  const Group({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: b.surface,
        borderRadius: BorderRadius.circular(radius + 2),
        border: Border.all(color: b.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, c) in children.indexed) ...[if (i > 0) Divider(color: b.line), c],
      ]),
    );
  }
}

/// Title above a [Group].
class GroupTitle extends StatelessWidget {
  const GroupTitle(this.text, {super.key, this.note});

  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 28, 2, 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: b.ink)),
        if (note != null) ...[
          const SizedBox(width: 8),
          Flexible(child: Text(note!, style: TextStyle(fontSize: 13, color: b.muted))),
        ],
      ]),
    );
  }
}

/// Page body width limit + padding shared by all pages.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child, this.maxWidth = 1100});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 700;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: compact ? const EdgeInsets.fromLTRB(14, 8, 14, 12) : const EdgeInsets.fromLTRB(32, 26, 32, 24),
          child: child,
        ),
      ),
    );
  }
}

/// Text that underlines on hover and runs [onTap]; for inline links like example words.
class LinkText extends StatefulWidget {
  const LinkText(this.text, {super.key, required this.onTap, this.style});

  final String text;
  final VoidCallback onTap;
  final TextStyle? style;

  @override
  State<LinkText> createState() => _LinkTextState();
}

class _LinkTextState extends State<LinkText> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Text(
            widget.text,
            style: (widget.style ?? const TextStyle()).copyWith(
              decoration: _hover ? TextDecoration.underline : TextDecoration.none,
              decorationColor: Brand.of(context).saffron,
              decorationThickness: 1.5,
            ),
          ),
        ),
      );
}
