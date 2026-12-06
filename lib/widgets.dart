import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'theme.dart';

/// Efek tekan (mengecil + haptic) untuk semua elemen yang bisa diketuk.
class Pressable extends StatefulWidget {
  const Pressable(
      {super.key, required this.child, this.onTap, this.scale = .96});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: on ? (_) => setState(() => _down = true) : null,
      onTapUp: on ? (_) => setState(() => _down = false) : null,
      onTapCancel: on ? () => setState(() => _down = false) : null,
      onTap: on
          ? () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label,
      {super.key,
      this.icon,
      this.iconAfter = false,
      this.onPressed,
      this.dimmed = false});
  final String label;
  final IconData? icon;
  final bool iconAfter;
  final VoidCallback? onPressed;
  final bool dimmed; // tampil redup tapi tetap bisa ditekan

  @override
  Widget build(BuildContext context) {
    final ic = icon == null ? null : Icon(icon, size: 20, color: Colors.white);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: (onPressed == null || dimmed) ? .45 : 1,
      child: Pressable(
        onTap: onPressed,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: C.gradient,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                  color: a(C.primary, .35),
                  blurRadius: 22,
                  offset: const Offset(0, 8))
            ],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (ic != null && !iconAfter) ...[ic, const SizedBox(width: 8)],
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            if (ic != null && iconAfter) ...[const SizedBox(width: 8), ic],
          ]),
        ),
      ),
    );
  }
}

/// Tombol kecil berbentuk pil (mis. "Detail").
class SoftButton extends StatelessWidget {
  const SoftButton(this.label, {super.key, this.icon, this.onTap});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
              color: a(C.primary, .16),
              borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label,
                style: const TextStyle(
                    color: C.primarySoft,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            if (icon != null) ...[
              const SizedBox(width: 4),
              Icon(icon, size: 16, color: C.primarySoft)
            ],
          ]),
        ),
      );
}

/// Aksi teks (tanpa latar) seperti "Scan struk", "Tambah menu".
class TextAction extends StatelessWidget {
  const TextAction(this.label,
      {super.key, this.icon, this.onTap, this.color = C.primarySoft});
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8)
            ],
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

class AppCard extends StatelessWidget {
  const AppCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.border});
  final Widget child;
  final EdgeInsets padding;
  final Color? border;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(22),
          border: border == null ? null : Border.all(color: border!, width: 1),
        ),
        child: child,
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = C.primarySoft, this.icon});
  final String text;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: a(color, .16), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4)
          ],
          Flexible(
              child: Text(text,
                  style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700))),
        ]),
      );
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44, this.strong = false});
  final String name;
  final double size;
  final bool strong;
  static const _tints = [
    C.primarySoft,
    C.lime,
    Color(0xFF67E8F9),
    Color(0xFFF9A8D4)
  ];
  @override
  Widget build(BuildContext context) {
    final tint =
        _tints[name.codeUnits.fold(0, (s, e) => s + e) % _tints.length];
    final initial = name.isEmpty
        ? '?'
        : String.fromCharCode(name.runes.first).toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          shape: BoxShape.circle, color: strong ? C.primary : a(tint, .18)),
      child: Text(initial,
          style: TextStyle(
              color: strong ? Colors.white : tint,
              fontWeight: FontWeight.w800,
              fontSize: size * .4)),
    );
  }
}

/// Nominal rupiah. Selalu 1 baris dan otomatis mengecil jika sempit,
/// jadi tidak pernah patah baris dan tidak pernah terlalu besar.
class Money extends StatelessWidget {
  const Money(this.value,
      {super.key,
      this.size = 16,
      this.weight = FontWeight.w700,
      this.color = C.text,
      this.align = Alignment.centerRight});
  final int value;
  final double size;
  final FontWeight weight;
  final Color color;
  final Alignment align;
  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: align,
        child: Text(rp(value),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: size,
              fontWeight: weight,
              color: color,
              letterSpacing: -.2,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
      );
}

class StepHeader extends StatelessWidget {
  const StepHeader(
      {super.key,
      required this.step,
      required this.title,
      required this.subtitle});
  final int step;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 1; i <= 3; i++)
            Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                decoration: BoxDecoration(
                    color: C.line, borderRadius: BorderRadius.circular(2)),
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: i <= step ? 1 : 0),
                  duration: Duration(milliseconds: 450 + i * 120),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => FractionallySizedBox(
                    widthFactor: v,
                    child: Container(
                        decoration: BoxDecoration(
                            color: C.primary,
                            borderRadius: BorderRadius.circular(2))),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 14),
        Text('LANGKAH $step DARI 3',
            style: const TextStyle(
                color: C.primarySoft,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1)),
        const SizedBox(height: 10),
        Text(title,
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -.5)),
        const SizedBox(height: 6),
        Text(subtitle,
            style: const TextStyle(fontSize: 15, color: C.muted, height: 1.4)),
      ]);
}

/// Muncul dengan fade + geser ke atas.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 380 + index * 70),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(
            opacity: v,
            child:
                Transform.translate(offset: Offset(0, 16 * (1 - v)), child: c)),
        child: child,
      );
}

Route<T> slideRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final c = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(.08, 0), end: Offset.zero)
                    .animate(c),
            child: child,
          ),
        );
      },
    );

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    );

Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: builder);
