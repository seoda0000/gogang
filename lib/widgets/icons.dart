import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// 디자인 캔버스의 SVG 아이콘을 그대로 옮긴 것.
abstract final class Svgs {
  static const back =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#1F1F1F" stroke-width="2.4"><path d="M15 5l-7 7 7 7"/></svg>';
  static const forward =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#1F1F1F" stroke-width="2.4"><path d="M9 5l7 7-7 7"/></svg>';
  static const more =
      '<svg viewBox="0 0 24 24"><circle cx="12" cy="5" r="2" fill="#5B6472"/><circle cx="12" cy="12" r="2" fill="#5B6472"/><circle cx="12" cy="19" r="2" fill="#5B6472"/></svg>';
  static const edit =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#1F3A68" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 20h4L19 9l-4-4L4 16v4z"/><path d="M13.5 6.5l4 4"/></svg>';
  static const trash =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#5B6472" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v6M14 11v6"/></svg>';
  static const search =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#5B6472" stroke-width="2.2"><circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/></svg>';
  static const calendarLine =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#1F1F1F" stroke-width="2"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/></svg>';
  static const clock =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#1F1F1F" stroke-width="2"><circle cx="12" cy="12" r="9"/><path d="M12 7v5h4"/></svg>';
  static const chevron =
      '<svg viewBox="0 0 24 24" fill="none" stroke="#1F3A68" stroke-width="2.6"><path d="M9 5l7 7-7 7"/></svg>';

  static const excel =
      '<svg viewBox="0 0 32 32"><rect x="4" y="4" width="24" height="24" rx="4" fill="#E3F1E8" stroke="#1E6B43" stroke-width="2"/><path d="M4 11h24M4 18h24M13 4v24M21 11v17" stroke="#1E6B43" stroke-width="2"/><rect x="4" y="4" width="24" height="7" rx="3" fill="#1E6B43"/></svg>';
  static const pdf =
      '<svg viewBox="0 0 32 32"><path d="M7 3h13l6 6v20H7z" fill="#E6ECF6" stroke="#1F3A68" stroke-width="2" stroke-linejoin="round"/><path d="M20 3v6h6" fill="none" stroke="#1F3A68" stroke-width="2" stroke-linejoin="round"/><rect x="3" y="15" width="20" height="10" rx="2" fill="#1F3A68"/><text x="13" y="23" text-anchor="middle" font-family="IBMPlexSansKR" font-size="8" font-weight="700" fill="#FFFFFF">PDF</text></svg>';

  static const tileClients =
      '<svg viewBox="0 0 32 32"><rect x="6" y="8" width="14" height="20" rx="2" fill="#DCE6F5" stroke="#1F1F1F" stroke-width="2"/><rect x="20" y="14" width="7" height="14" rx="1.5" fill="#1F3A68" stroke="#1F1F1F" stroke-width="2"/><path d="M10 13h6M10 18h6M10 23h6" stroke="#1F1F1F" stroke-width="2"/></svg>';
  static const tileCompany =
      '<svg viewBox="0 0 32 32"><circle cx="12" cy="11" r="5" fill="#DCE6F5" stroke="#1F1F1F" stroke-width="2"/><circle cx="22" cy="13" r="4" fill="#1F3A68" stroke="#1F1F1F" stroke-width="2"/><path d="M3 27c1-6 5-9 9-9s8 3 9 9z" fill="#DCE6F5" stroke="#1F1F1F" stroke-width="2" stroke-linejoin="round"/><path d="M19 20c4 0 8 2 9 7h-7" fill="none" stroke="#1F1F1F" stroke-width="2" stroke-linejoin="round"/></svg>';
  static const tileCalendar =
      '<svg viewBox="0 0 32 32"><rect x="4" y="6" width="24" height="22" rx="4" fill="#E6ECF6" stroke="#1F3A68" stroke-width="2"/><rect x="4" y="6" width="24" height="7" rx="3" fill="#1F3A68"/><path d="M10 3v6M22 3v6" stroke="#1F3A68" stroke-width="2.4" stroke-linecap="round"/><circle cx="11" cy="19" r="2" fill="#1F3A68"/><circle cx="16" cy="19" r="2" fill="#C9D2E0"/><circle cx="21" cy="19" r="2" fill="#2C6E6A"/><circle cx="11" cy="24" r="2" fill="#C9D2E0"/><circle cx="16" cy="24" r="2" fill="#2C6E6A"/></svg>';

  /// 홈 기록 카드의 메모장+연필 그림.
  static const notepad =
      '<svg viewBox="0 0 132 132"><rect x="22" y="18" width="80" height="100" rx="10" fill="#DCE6F5" stroke="#1F1F1F" stroke-width="3" transform="rotate(-8 62 68)"/><rect x="22" y="18" width="80" height="22" rx="10" fill="#FFFFFF" stroke="#1F1F1F" stroke-width="3" transform="rotate(-8 62 68)"/><path d="M38 62l46-6M40 78l40-6M42 94l26-4" stroke="#1F1F1F" stroke-width="3" stroke-linecap="round"/><path d="M92 104l26-40 10 7-26 40-13 5z" fill="#FFFFFF" stroke="#1F1F1F" stroke-width="3" stroke-linejoin="round"/></svg>';
}

class SvgIcon extends StatelessWidget {
  const SvgIcon(this.svg, {super.key, this.size = 24, this.color});

  final String svg;
  final double size;

  /// 주면 모든 선과 면을 이 색으로 바꾼다.
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    svg,
    width: size,
    height: size,
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color!, BlendMode.srcIn),
  );
}
