import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Display data per language code: name, variant, and the name in its own language.
const langInfo = {
  'en': (name: 'English', variant: '', native: 'English'),
  'es': (name: 'Spanish', variant: '', native: 'Español'),
  'es-ES': (name: 'Spanish', variant: 'Spain', native: 'España'),
  'es-419': (name: 'Spanish', variant: 'Latin America', native: 'Latinoamérica'),
  'ar': (name: 'Arabic', variant: 'Modern Standard', native: 'الفصحى'),
  'ar-EG': (name: 'Arabic', variant: 'Egyptian', native: 'المصرية'),
};

String shortLang(String code) => switch (code) {
      'es-ES' => 'ES · Spain',
      'es-419' => 'ES · LatAm',
      'ar-EG' => 'AR · Egypt',
      _ => code.toUpperCase(),
    };

const presetIcons = {
  'general': Icons.public,
  'friendly': Icons.sentiment_satisfied_alt_outlined,
  'formal': Icons.workspace_premium_outlined,
  'political': Icons.account_balance_outlined,
  'business': Icons.work_outline,
  'academic': Icons.school_outlined,
  'legal': Icons.gavel_outlined,
  'medical': Icons.medical_services_outlined,
  'technical': Icons.memory_outlined,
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
        _square(path, Offset(x, y), r, 0);
        _square(path, Offset(x, y), r, math.pi / 4);
        path.addOval(Rect.fromCircle(center: Offset(x, y), radius: r * 0.42));
        _square(path, Offset(x + cell / 2, y + cell / 2), d, math.pi / 4);
      }
    }
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  static void _square(Path p, Offset c, double r, double rot) {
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

/// A tile pattern behind [child].
class Tiled extends StatelessWidget {
  const Tiled({super.key, required this.color, this.cell = 64, this.child});

  final Color color;
  final double cell;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.passthrough, children: [
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: TilePainter(color, cell: cell)))),
        ?child,
      ]);
}

/// The app mark: a saffron eight-point star on a lapis tile.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 40, this.tile = true});

  final double size;

  /// false draws only the arch and star (Android adaptive-icon foreground).
  final bool tile;

  @override
  Widget build(BuildContext context) =>
      SizedBox.square(dimension: size, child: CustomPaint(painter: _LogoPainter(tile)));
}

/// Horseshoe arch (the Andalusian doorway) in saffron, with an eight-point star inside.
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
    TilePainter._square(star, c, r * 0.5, 0);
    TilePainter._square(star, c, r * 0.5, math.pi / 4);
    canvas.drawPath(star, Paint()..color = const Color(0xFFFBF6EA));
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.tile != tile;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 28, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Logo(size: size * 1.25),
        SizedBox(width: size * 0.4),
        Text('Contexto', style: serif(size, color: color ?? Brand.of(context).ink)),
      ]);
}

/// Serif page title with a one-line subtitle and optional actions on the right.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    final compact = MediaQuery.sizeOf(context).width < 700;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: serif(compact ? 34 : 42, color: b.ink)),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(subtitle!, style: TextStyle(color: b.muted, fontSize: 14)),
              ),
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}

/// Small rounded label.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.icon, this.color, this.filled = false});

  final String text;
  final IconData? icon;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.of(context).muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: filled ? 0.14 : 0),
        border: Border.all(color: c.withValues(alpha: filled ? 0 : 0.45)),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: c), const SizedBox(width: 4)],
        Flexible(
          child: Text(text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
        ),
      ]),
    );
  }
}

/// Glowing status dot.
class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: size, spreadRadius: 0.5)],
        ),
      );
}

/// Round tiled badge used for empty states and the setup hero.
class Medallion extends StatelessWidget {
  const Medallion({super.key, required this.icon, this.size = 120});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: b.panel, boxShadow: [
        BoxShadow(color: b.panelTop.withValues(alpha: 0.35), blurRadius: 30, offset: const Offset(0, 12)),
      ]),
      child: Tiled(
        color: b.saffron.withValues(alpha: 0.22),
        cell: size / 2.5,
        child: Center(child: Icon(icon, size: size * 0.34, color: b.onPanel)),
      ),
    );
  }
}

/// Centered empty state: medallion, title, text, optional actions.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.text, this.actions});

  final IconData icon;
  final String title, text;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Medallion(icon: icon),
            const SizedBox(height: 24),
            Text(title, textAlign: TextAlign.center, style: serif(30, color: b.ink)),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: TextStyle(color: b.muted, height: 1.5)),
            if (actions != null) ...[const SizedBox(height: 20), actions!],
          ]),
        ),
      ),
    );
  }
}

/// Bordered surface block used for settings sections and list items.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.onTap, this.color});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final b = Brand.of(context);
    return Material(
      color: color ?? b.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: b.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: b.lapis.withValues(alpha: 0.04),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Section title inside settings-like pages.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.subtitle});

  final String text;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 28, 4, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text.toUpperCase(), style: eyebrow(context)),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(subtitle!, style: TextStyle(color: Brand.of(context).muted, fontSize: 13)),
            ),
        ]),
      );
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
          padding: compact ? const EdgeInsets.fromLTRB(16, 12, 16, 12) : const EdgeInsets.fromLTRB(36, 32, 36, 28),
          child: child,
        ),
      ),
    );
  }
}
