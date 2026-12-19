import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'icons.dart';

/// 둥근 "gogang-nim" 로고.
class GogangLogo extends StatelessWidget {
  const GogangLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Text(
    'gogang-nim',
    style: TextStyle(
      fontFamily: fredoka,
      fontSize: size,
      fontWeight: FontWeight.w600,
      fontVariations: const [FontVariation('wght', 600)],
      height: 1,
      color: C.navy,
      letterSpacing: -0.01 * size,
    ),
  );
}

/// 앱 화면 틀: 배경, 안쪽 여백, PC에서는 가운데 좁게.
class MobilePage extends StatelessWidget {
  const MobilePage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 20),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: C.bg,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(padding: padding, child: child),
        ),
      ),
    ),
  );
}

/// 뒤로 버튼 + 가운데 제목 + 오른쪽 ⋮.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.titleStyle,
    this.onBack,
    this.backLabel = '뒤로',
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final TextStyle? titleStyle;
  final VoidCallback? onBack;
  final String backLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: backLabel,
                child: _BackButton(onTap: onBack ?? () => context.pop()),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle ?? t(22, weight: FontWeight.w700),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t(15, color: C.muted),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 64,
            child: Align(alignment: Alignment.centerRight, child: trailing),
          ),
        ],
      ),
    );
  }
}

/// ⋮ 버튼 → 수정/삭제 팝업 메뉴.
class MoreMenu extends StatelessWidget {
  const MoreMenu({
    super.key,
    required this.label,
    required this.onEdit,
    required this.onDelete,
  });

  final String label;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: label,
      padding: EdgeInsets.zero,
      offset: const Offset(0, 48),
      color: Colors.white,
      elevation: 8,
      shadowColor: const Color(0x291F3A68),
      constraints: const BoxConstraints(minWidth: 148, maxWidth: 148),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: C.line),
      ),
      style: ButtonStyle(
        fixedSize: const WidgetStatePropertyAll(Size(44, 44)),
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      icon: const SvgIcon(Svgs.more, size: 22),
      onSelected: (v) => v == 0 ? onEdit() : onDelete(),
      itemBuilder: (context) => [
        _item(0, Svgs.edit, '수정'),
        _item(1, Svgs.trash, '삭제'),
      ],
    );
  }

  PopupMenuItem<int> _item(int v, String icon, String text) => PopupMenuItem(
    value: v,
    height: 48,
    child: Row(
      children: [
        SvgIcon(icon, size: 20),
        const SizedBox(width: 10),
        Text(text, style: t(17, weight: FontWeight.w600)),
      ],
    ),
  );
}

/// 남색 큰 버튼(높이 60).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 60,
    this.fontSize = 19,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: C.navy,
        disabledBackgroundColor: C.disabled,
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(height >= 60 ? 16 : 14),
        ),
        textStyle: t(fontSize, weight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 28),
      ),
      child: Text(label),
    ),
  );
}

/// 엑셀·PDF 출력 아이콘 버튼(64×60, 아이콘 + 짧은 글자).
class ExportButton extends StatelessWidget {
  const ExportButton({
    super.key,
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String icon;
  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    excludeSemantics: true,
    child: Material(
      color: C.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: SizedBox(
          width: 64,
          height: 60,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgIcon(icon, size: 30),
              const SizedBox(height: 2),
              Text(label, style: t(14, weight: FontWeight.w700, height: 1.2)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// PC 머리말에 들어가는 회색 버튼(높이 52).
class GreyButton extends StatelessWidget {
  const GreyButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
  });

  final String label;
  final String? icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: C.card,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onPressed,
      child: Container(
        height: 52,
        padding: EdgeInsets.fromLTRB(icon == null ? 18 : 10, 0, 16, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              SvgIcon(icon!, size: 30),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: t(
                17,
                weight: icon == null ? FontWeight.w400 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 둥근 카드. [selected]면 흰 바탕에 남색 테두리.
class TapCard extends StatelessWidget {
  const TapCard({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(18),
    this.radius = 20,
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsets padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: selected
          ? const BorderSide(color: C.navy, width: 2)
          : BorderSide.none,
    );
    return Material(
      color: color ?? (selected ? Colors.white : C.card),
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// 청록 활동유형 태그.
class TypeTag extends StatelessWidget {
  const TypeTag(this.label, {super.key, this.minWidth});

  final String label;
  final double? minWidth;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minWidth: minWidth ?? 0),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
    decoration: BoxDecoration(
      color: C.teal,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: t(15, weight: FontWeight.w700, color: Colors.white),
    ),
  );
}

/// 고를 수 있는 둥근 칩. 고르면 [onColor]로 채워진다.
class ToggleChip extends StatelessWidget {
  const ToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.onColor = C.teal,
    this.offBorder = C.line,
    this.offText = C.ink,
    this.height = 46,
    this.fontSize = 17,
    this.weight = FontWeight.w600,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color onColor;
  final Color offBorder;
  final Color offText;
  final double height;
  final double fontSize;
  final FontWeight weight;

  /// 사람 칩: 우리 직원은 남색, 고객사 담당자는 검정.
  factory ToggleChip.person({
    Key? key,
    required String name,
    required bool staff,
    required bool selected,
    required VoidCallback onTap,
    double height = 46,
    double fontSize = 17,
  }) => ToggleChip(
    key: key,
    label: name,
    selected: selected,
    onTap: onTap,
    onColor: staff ? C.navy : C.ink,
    offBorder: staff ? C.navy : C.line,
    offText: staff ? C.navy : C.ink,
    height: height,
    fontSize: fontSize,
  );

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(
      side: BorderSide(color: selected ? onColor : offBorder, width: 2),
    );
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? onColor : Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Pill(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              label,
              style: t(
                fontSize,
                weight: weight,
                color: selected ? Colors.white : offText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 점선 테두리 "+ 직접 입력" 같은 칩.
class DashedChip extends StatelessWidget {
  const DashedChip({
    super.key,
    required this.label,
    required this.onTap,
    this.height = 46,
  });

  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    customBorder: const StadiumBorder(),
    child: CustomPaint(
      painter: _DashedStadium(),
      child: Pill(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(label, style: t(17, color: C.ink2)),
      ),
    ),
  );
}

class _DashedStadium extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    ).deflate(1);
    final path = Path()..addRRect(r);
    final paint = Paint()
      ..color = C.dashed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 회색 바탕 입력칸.
class SoftField extends StatelessWidget {
  const SoftField({
    super.key,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.maxLength,
    this.keyboardType,
    this.fontSize = 18,
    this.onChanged,
    this.autofocus = false,
    this.semanticLabel,
  });

  final TextEditingController controller;
  final String? hint;
  final int? maxLines;
  final int? minLines;
  final bool expands;
  final int? maxLength;
  final TextInputType? keyboardType;
  final double fontSize;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    maxLines: expands ? null : maxLines,
    minLines: expands ? null : minLines,
    expands: expands,
    maxLength: maxLength,
    keyboardType: keyboardType,
    onChanged: onChanged,
    autofocus: autofocus,
    textAlignVertical: TextAlignVertical.top,
    style: t(fontSize, height: maxLines == 1 ? null : 1.6),
    decoration: InputDecoration(
      hintText: hint,
      labelText: null,
      semanticCounterText: '',
      counterText: '',
      hintStyle: t(fontSize, color: C.placeholder),
      filled: true,
      fillColor: C.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(maxLines == 1 ? 16 : 20),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

/// 굵은 라벨(17px).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(text, style: t(17, weight: FontWeight.w700)),
        ),
        ?trailing,
      ],
    ),
  );
}

/// 남색 글자 링크 버튼("+ 담당자").
class LinkButton extends StatelessWidget {
  const LinkButton(
    this.label, {
    super.key,
    required this.onTap,
    this.size = 16,
  });

  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Text(
        label,
        style: t(size, weight: FontWeight.w700, color: C.navy),
      ),
    ),
  );
}

/// 삭제 확인.
Future<bool> confirmDelete(BuildContext context, String what) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('$what 삭제할까요?', style: t(20, weight: FontWeight.w700)),
      content: Text('지우면 되돌릴 수 없어요.', style: t(17, color: C.ink2)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('그만두기', style: t(17, color: C.ink2)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            '삭제',
            style: t(17, weight: FontWeight.w700, color: C.navy),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// 기록이 없을 때 점선 상자.
class EmptyBox extends StatelessWidget {
  const EmptyBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: C.rail, width: 2),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: t(17, color: C.muted),
    ),
  );
}

/// 높이가 정해진 알약 모양 상자. 글자는 가운데, 너비는 글자만큼.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.height,
    required this.padding,
    this.decoration,
    required this.child,
  });

  final double height;
  final EdgeInsetsGeometry padding;
  final Decoration? decoration;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: padding,
    decoration: decoration,
    child: Center(widthFactor: 1, child: child),
  );
}

/// 뒤로 버튼. 마우스를 올리면 회색 동그라미 대신 화살표만 남색으로 바뀌고
/// 살짝 왼쪽으로 움직인다. 누르는 영역은 48×48 그대로.
class _BackButton extends StatefulWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_BackButton> createState() => _BackButtonState();
}

class _BackButtonState extends State<_BackButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedSlide(
              offset: Offset(_hover ? -0.12 : 0, 0),
              duration: const Duration(milliseconds: 120),
              child: SvgIcon(
                Svgs.back,
                size: 26,
                color: _hover ? C.navy : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
