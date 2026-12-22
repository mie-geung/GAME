import 'package:flutter/widgets.dart';

import 'game_colors.dart';

/// 글자 모양. 크기와 굵기는 Figma 01 홈 v2·02~06에서 잰 값이다.
abstract final class GameText {
  static const family = 'Inter';

  /// 시간·점수처럼 바뀌는 숫자가 흔들리지 않게 같은 폭 숫자를 쓴다.
  static const tabular = [FontFeature.tabularFigures()];

  /// 홈 위 막대의 작은 로고 `GAME`(Figma 01 홈 v2: 22, 자간 −3%)
  static const logoSmall = TextStyle(
    fontFamily: family,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.66,
    height: 27 / 22,
    color: GameColors.ink,
  );

  /// 홈 페이지의 큰 게임 이름
  static const homeName = TextStyle(
    fontFamily: family,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 41 / 34,
    color: GameColors.ink,
  );

  /// 홈 페이지의 한 줄 설명
  static const homeTagline = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 18 / 15,
    color: GameColors.sub,
  );

  /// 홈 가운데 START 글자
  static const homeStart = TextStyle(
    fontFamily: family,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.8,
    height: 22 / 18,
    color: GameColors.white,
  );

  /// 위 막대 제목
  static const barTitle = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 20 / 17,
    color: GameColors.ink,
  );

  /// 섹션 이름('기록', '설정')
  static const section = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 16 / 13,
    color: GameColors.sub,
  );

  /// 작은 보조 글(기록 요약, 이어서 줄)
  static const small = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 16 / 13,
    color: GameColors.sub,
  );

  /// 기록·설정 줄 이름
  static const rowName = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 18 / 15,
    color: GameColors.ink,
  );

  /// 설정 줄(소리, 진동) 글자
  static const rowLabel = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 18 / 15,
    color: GameColors.ink,
  );

  /// 시트 제목
  static const sheetTitle = TextStyle(
    fontFamily: family,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 24 / 20,
    color: GameColors.ink,
  );

  /// 시트 설명
  static const sheetBody = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 17 / 14,
    color: GameColors.sub,
  );

  /// 규칙 줄
  static const rule = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 18 / 15,
    color: GameColors.ink,
  );

  /// 버튼 글자
  static const button = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 19 / 16,
  );

  /// 난이도 줄 이름
  static const option = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 19 / 16,
    color: GameColors.ink,
  );

  /// 게임 화면 정보 줄(난이도, 시간)
  static const info = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 17 / 14,
    color: GameColors.sub,
    fontFeatures: tabular,
  );

  /// 게임 화면 맨 아래 안내
  static const hint = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 16 / 13,
    color: GameColors.sub,
  );

  /// 결과 카드 제목
  static const resultTitle = TextStyle(
    fontFamily: family,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 26 / 22,
    color: GameColors.ink,
  );

  /// 결과 카드 부제
  static const resultSub = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 17 / 14,
    color: GameColors.sub,
  );

  /// 결과 카드 큰 숫자
  static const resultNumber = TextStyle(
    fontFamily: family,
    fontSize: 48,
    fontWeight: FontWeight.w700,
    height: 58 / 48,
    color: GameColors.ink,
    fontFeatures: tabular,
  );

  /// '최고 기록' 알약
  static const badge = TextStyle(
    fontFamily: family,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 16 / 13,
    color: GameColors.ink,
  );

  /// 설정 맨 아래 버전 글자
  static const version = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 15 / 12,
    color: GameColors.sub,
  );

  /// 마지막 게임의 큰 숫자("3 / 7", 한 바퀴 시간)
  static const finaleBig = TextStyle(
    fontFamily: family,
    fontSize: 60,
    fontWeight: FontWeight.w600,
    height: 66 / 60,
    color: GameColors.ink,
    fontFeatures: tabular,
  );
}
