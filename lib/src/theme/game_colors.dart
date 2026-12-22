import 'package:flutter/services.dart';

/// 밝은 화면의 상태 막대: 어두운 글자(시계·배터리).
const lightScreenBars = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

/// 어두운 화면의 상태 막대: 밝은 글자.
const darkScreenBars = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

/// MIE 색. 화면에서는 여기 이름만 쓴다(`Color(0x...)`를 직접 쓰지 않는다).
/// 값은 Figma `G0 디자인`과 같다.
abstract final class GameColors {
  /// 먹색: 글자, 채운 버튼, 선택 테두리
  static const ink = Color(0xFF2C2C2C);

  /// 빨강: 틀린 숫자·깃발·오목 마지막 수·기록 지우기에만
  static const red = Color(0xFFFF383C);

  /// 보조 글자. M5에서 #757575 → #6B6B6B로 조금 짙게 했다
  /// (흰 바탕 5.33:1, 옅은 바탕 #F5F5F5 4.89:1 — 글자 대비 기준 4.5:1을 넘김).
  static const sub = Color(0xFF6B6B6B);

  /// 테두리(테두리 버튼, 시트 손잡이)
  static const border = Color(0xFFD9D9D9);

  /// 나눔선
  static const divider = Color(0xFFE6E6E6);

  /// 옅은 바탕(아이콘 상자, 선택된 난이도 줄)
  static const surface = Color(0xFFF5F5F5);

  /// 조금 더 짙은 옅은 바탕('최고 기록' 알약)
  static const surface2 = Color(0xFFF0F0F0);

  static const white = Color(0xFFFFFFFF);

  /// 화면 바탕
  static const background = white;

  /// 스도쿠에서 내가 넣은 숫자
  static const blue = Color(0xFF5CA2F0);

  /// 블록 내리기에서 바닥에 놓인 블록
  static const blockLanded = Color(0xFFC8C8C8);

  /// 솔리테어 빨간 카드 글자
  static const cardRed = Color(0xFFE0524F);

  /// 솔리테어 카드 뒷면 안쪽 선(Figma 14 픽셀)
  static const cardBackLine = Color(0xFF474747);

  /// 오목 화점(Figma 15 픽셀)
  static const omokStar = Color(0xFFBDBDBD);

  /// 비행기 슈팅의 작은 적, 보호받는 내 비행기(Figma 41)
  static const foeSmall = Color(0xFF8F8F8F);

  /// 비행기 슈팅의 구름(Figma 41)
  static const cloud = Color(0xFFEBEBEB);

  /// 투명
  static const transparent = Color(0x00000000);

  /// 시트·대화상자 뒤를 어둡게 하는 막
  static const scrim = Color(0x66000000);

  /// 숫자 합치기 빈칸(Figma 13 픽셀 #ECECEC)
  static const mergeSlot = Color(0xFFECECEC);

  /// 숫자 합치기 타일 바탕(회색 단계). 2는 흰색 + divider 테두리.
  static Color mergeTile(int value) {
    if (value <= 2) return white;
    if (value <= 4) return const Color(0xFFE6E6E6);
    if (value <= 8) return const Color(0xFFCFCFCF);
    if (value <= 16) return const Color(0xFFB0B0B0);
    if (value <= 32) return const Color(0xFF8F8F8F);
    if (value <= 64) return const Color(0xFF6E6E6E);
    if (value <= 128) return const Color(0xFF4D4D4D);
    if (value <= 256) return const Color(0xFF3A3A3A);
    return ink;
  }

  /// 숫자 합치기 타일 글자 색(16 이상 흰색).
  static Color mergeTileText(int value) => value >= 16 ? white : ink;

  // ---- 마지막 게임(Figma 20~31) ----

  /// 어둠
  static const night = Color(0xFF161616);
  static const nightSoft = Color(0xFF1E1E1E);

  /// 밝은 스테이지의 바탕
  static const paper = Color(0xFFF2F2F2);

  /// 어두운 화면의 보조 글자(night 위 9.6:1)
  static const nightSub = Color(0xFFB4B4B4);

  /// 회색 단계 0(검정)~255(흰색). [alpha]는 0~1.
  static Color gray(int level, [double alpha = 1]) => Color.fromRGBO(
    level.clamp(0, 255),
    level.clamp(0, 255),
    level.clamp(0, 255),
    alpha.clamp(0.0, 1.0),
  );
}
