import 'dart:convert';
import 'dart:math';
import 'dart:ui' show GestureSettings, PictureRecorder;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/screen_kick.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/blocks/blocks_board.dart';
import 'package:game/src/games/blocks/blocks_engine.dart';
import 'package:game/src/games/blocks/blocks_motion.dart';
import 'package:game/src/games/finale/finale_run.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/stage_cards.dart';
import 'package:game/src/games/finale/stage_mines.dart';
import 'package:game/src/games/finale/stage_omok.dart';
import 'package:game/src/games/finale/stage_plane.dart';
import 'package:game/src/games/omok/omok_board.dart';
import 'package:game/src/games/omok/omok_engine.dart';
import 'package:game/src/games/shooter/shooter_board.dart';
import 'package:game/src/games/shooter/shooter_engine.dart';
import 'package:game/src/games/solitaire/solitaire_board.dart';
import 'package:game/src/games/solitaire/solitaire_engine.dart';
import 'package:game/src/games/sudoku/sudoku_board.dart';
import 'package:game/src/games/sudoku/sudoku_engine.dart';
import 'package:game/src/l10n/app_localizations.dart';
import 'package:game/src/widgets/impact.dart';
import 'package:material_ui/material_ui.dart';

import 'blocks_page_test.dart' as bl;
import 'finale_page_test.dart' as fi;
import 'merge_page_test.dart' as me;
import 'mines_page_test.dart' as mi;
import 'omok_page_test.dart' as om;
import 'shooter_page_test.dart' as sh;
import 'solitaire_page_test.dart' as so;
import 'sudoku_page_test.dart' as su;
import 'support/harness.dart';
import 'support/sudoku_fixtures.dart';

/// M8 검정(끊김·반응·임팩트). 만든 쪽과 따로 썼다.
///
/// '확인' 하나 = 한 가지 물음 × 한 가지 상황. 통과한 것만 센다.
/// ① 옛 코드(origin/main)로 미리 뽑아 둔 결과와 견줘 규칙이 그대로인지 보고,
/// ② 새 움직임(이어 그리기·흔들림·미리 누르기)을 여러 화면 주사율과 때로 보고,
/// ③ 진짜 화면 여덟 개를 움직이는 도중에 끊어 본다.
/// '찾은 문제' 묶음은 바른 동작을 적은 것이라, 고치기 전에는 실패한다.

// ---- 옛 코드의 결과(각 판을 8자리 16진수 하나로 줄인 것) ----

const _oldShooter =
    '7a11a644802823f71e5877d78e795471515b8fd19ea6e48bc79f05c2ff6f1249a2001e45'
    'ce5f18b82873c3a00feb40830f9f8e813ec3599c5887415e4ef7a4521981e10e95d5df05'
    '0ab27cc0e8c7ce4addad5f8aef841e51415fcab43f553d900e4ff8c9c025849a34c8d22f'
    '4dc9302aaf6e749da1bfc9783cbcd323f9ec0b7d611486ac5b672432634e75a6fdf9cbb4'
    '24a7f701c5c5ff4af41275a7a00f887eead7e1261965a44398cd32372a06569ff9c4f7e6'
    'cecd3b07cab769a126351f534e323af3d801ee990433b3cb0f9ce566ea4b3868e1a73a1b'
    '7a6320bed2b20483f61de852b25a5c2e88de10c0ca38d9f12f715f4f881bae14272defb3'
    '73e2e63ad8796e79d1a8741f7b6d2e60e937275d3e2828644fbc7e089382e298925f9d27'
    '53488616cf7dd9c2df6e333122c43f396a85d914863edacf93b690de026e33bdb440ef39'
    'b559f735244a4bc0f2cad928ae2306d7efd10ccdb28533cc8fea28eb310f0fe76a5ddba3'
    '2fd2fca1dad8d3cebe5e9d23267dd0184d881981a73608c21f6a89176f856c20ea14d2c8'
    '48dc43803a1902fba7a275dafc4b9598e575378bfcf5c4dc34ecd8247f87e725e13d3036'
    '29af64a832907ea94712da2afd19e30c704f66184fe5c3d8354febecb4d127cc70c4a9c7'
    'e44e0b61877bdb65e15231514a92db9a335bc99d363d5ff17883a8809302246b2259e960'
    '975ffa085f71067faddf1818dcfd1e6b0c3e723c2391688f16ad730359f54e5e14f46bef'
    'cee7b0198e8c0a9e9f6bc0a3d8a82c81c4f2a7b5c2a369bdd7751fcbaae19fba12f65d81'
    '04849a85c98625d43041b18d331b237ce356cefadd5e20168404ccac4063082ca586896f'
    '9a7dcd18c1fcf62d00c0d27efa28839a0d1d1630414d5138f6292134aa2c4797ac382d12'
    '4352bc92636c5a602afb69b92550824ec0a21b1afb60701b83c3f56de2260562daf275c8'
    '56663fa584ccca6e9d46e20f4c49b77059f950ee85a27609adc1f1856c5ccb8fddbd23c5'
    '1b5e2636ae9310757fe52abf394e8a8bf59c89af487b631ac243cf77c6485442ea10f0ab'
    '6d924bc78c354a3d26ca535996f0127e28b6fb831366bb60e133e42daebe2dad02e0e1aa'
    '740c1915888c3df84b6deefd96fb3cc1485972a91b933255a35d5f28043bd9881b164f54'
    'a8ab7a89f0da5677659ae34f6b4af75723fba654411494f8e906571094279c388af2091f'
    '2b9cae88c30d12a52662925532ee7dff0791f9b7d473f3bf7197cfa59ea2fd0dc2e66c30'
    'dd54dbf00deec28e32ed2f261875d9ae1c5777aa080b42efff66bd82cab1590361de33a1'
    '728cfce26050c3081d1dca5e33a02eaf2326693dc6214211fb7fc308a40747a259fa2ef7'
    'd66d470b4472de57fa1857e6fe24ddc7c77250d2f6942222fba05059fe195e87832c49d2'
    'c06e8b073e919eefe253001a6855696ef373e2428a6989f9c7d6db5897e295eb72053328'
    '5052409a74bfd966f4330c6e4ad1e4931cabb2b887a29649730066c684a9c1de7b8be1b2'
    '93ab0210d15d644fa910201ab8db4daa55cefefd4661d9d8c607aaa9250de0f93b909b29'
    '80aa478731ce964db4cc12e46ff8ded07a02c8dfb3f80e6ac55f6ec1ef194c66ee7e8bc9'
    '3f358ca2238d6a8e52459d8297fc44811aec63689afd991aba7015bd99dfe5e3a3227207'
    '9cceefe496e0bb7062a6161ba4c10d6b4b98599b7f456d381be12b1f6e90d02a59277ee9'
    'd8a05b0ebf3fa185c90e6a4248ceba65ab58c6614bf71643e2a13a5e1fdab45fd064d5ea'
    '98577bca7490cb61eba524c20abade7a17f3e7b0';

const _oldBlocks =
    '80423429e1aa2a037d556832550ceea0244e1f514a297dd1ef4b3075a903a44ec9c64788'
    '2694ff76323b9998af39d6711cbe55383fb434b43c1d4a46e3df71ffadf0f992dac3aacf'
    '1e1d0934d0a2cfbb71b13e56d5a449b78aa4064988e592f0de1d29359ae8c83022c72319'
    '5e92faea502716340eadbbdf0b68284a0afa25eadbaae4488fd5299b023b09e569684ea6'
    '953b937726d18c7c12c541597c5260752940b3cab7e06ab47ea166492cc8460c4962217f'
    'cec27123f73469e5f6771640ed33af010d34e9c29fb619666394ec4a436f3015ba164332'
    '24cda7296127cce26ccffae8cccff75c54ad9888be1a4628b6d3e38897898b2a8c677755'
    '0dc6a157350959d2d4ed8d64dbe189ae89488ea16cd1f99e36835f22ab0ffcfe851ad174'
    'b36324a283ebc84d5228345e2e86de103ea7c4e7ef78de7d93d4b3b9961587d5d78a632a'
    '2ef6e5fcea96c435f585da2111c477d6252a4988a3c3efd571ba5317fc4a93207a9484b4'
    'ddd4d0b0d48088fe1c0e0fd3ae7225aee07962780ec1dde00288bfbd3c8a80040476482e'
    'f77460eed95ad31ca9c7227904fc916418be8270639cfb09bd9f477ed6364328533c6796'
    '16dfbac73cd85f5847c93dbd104e5a29e3144b2f3c4d68e6ee379bdebe52b5115731754d'
    'edbb291843e7cb7046aee5b0ee3e3a4f580c4bb25d37477b863157357f6be56ac90a28f5'
    '9158b9bb39138cce3fe724bd728423b79009d42bd0b97ab1b529558d57a94353ac4d4207'
    '5d409c3c85d693c93b9fdd7de38b0da7f4df4b6a82e4b5cd02bbe97a5240040ebaec7e2f'
    'af679b4fc0145d7f4c7facefe174d113838343a33f71b59ea302b9737056bfcfca1073d3'
    'e748f968423b5d848f283d25b54eafbbe426f5b42ec1b97684f16c4ddb1774a230d8427b'
    '413fe70eae1399b648855c5f3fd7784f38060deba7ae3666acdb16dceac97b19f7fd75fd'
    'bacd228970a4c5cde06e0901a9cc8d6ff5a9a6ebfcfd9450e5d334202da4443443a9e5b8'
    '8891f562e5d7d56391f03dd53825129d5845231ef7de546eba83a6ad3e6dfe74a870281f'
    '6b9a866be998ac81d86ef5c2be995fb2270f80612b5cd29bd914f6b6ced2d0e1e495ba3d'
    'a20e98ec8348b132';

const _oldFinale =
    '64861b7cef577f506a13af05b9b2c262463ee09a579ebe8cb8e8df7b5414b31c222a851a'
    '86aca6ce20a376d57075db628bd64f798d34d9ef68c51b434067b3a114d1c5ec1e6abe3d'
    'c87e55e9da365893d1a0e9aaebb8d37e516a7dfcb51381e9edc4caec458191de05cef2b4'
    'e245cf55e31f7725d9f3e419999832d97d2a6f300a78fa4ac869804777124616823390ec'
    '020dbaadedfb1c1858585f52d567947502cc5a61d79466e603bbb314edfb1c186945971d'
    '6b47fe76a2d377ee2307d47eaa5b8322eb97b45435d68783a0db7048beb5f12ccace9d9c'
    '263736aa5b5e3272cc968b77927dec22d42afba33141bb3678259d1930b8f06e7d0bf9b1'
    'bb0545ec71a0ea448362517540b0fc3855b30ba135c9e63db33541148f494db4b4452bed'
    'ba6b34c660ca51278a3bfe5dfbe66b4f803569e761c3bdecc5331d17df3fc0ae763cf917'
    '5208c465bec148006acc91459853fde02f92d73482be04f3468a710c5acb5e0955f12763'
    'a257e97373abc01d4517da28aa6ea5561c9ef724a4536aa50e3b227d29a4c0de795340ba'
    '7a8d97374741c37f909f4d91fa2413d4123271a2435b1869f39db244dd4f526b388be3a7'
    'c4e7326fcd401ad5a9262dc6ec40823a606ceefa9e36fed7ef7b9e2ff8539aedf947d524'
    'a949c62618dcebc4448f8a4f78c7e9de38e03838d81e162cdf2aff457a222f8a547903fc'
    'fd3b0fe48854f97ddc9edf930667cde1e3073ca2e0b118240b68539119b4b9c670914da3'
    'd569f3cff2674913be6d8abd7449755cab8103c82d25b401f4a5c67fad7698502aed4e1b'
    '4adb85046feaac70bb66cd8c93632490f9e8b05811ab3b0a0da913a05de8434647da0cd4'
    '8a97cf0a8eb3aaf41e3706ee7335099c0e02586a01721608ef107998ced2aa82abf8b360'
    'c674668ea9404260e874750212d66fdecf1d063c409387727226252b69aa1637fcfd4df7'
    'b71f79775ec7506355d71b8d28caad59c9ae5c2d46baebbd21ee279dfa1a7bbda8e10935'
    '219af6ea9ec98f3d6adb940d91fe2cf33b72be275f44c5f181733d0354b8a7867e901c59'
    '165d16025c38f894440efbbe89f4b39ea2ec42d682c31ccb8131e792e4e65ea6e0898657'
    '182d21973fa0b04c3b9e0e1b80febe6eae54f3f277c5ba0fc02131aaba96d5143eaa9069'
    '55e1bf08057e551c25fabc4748d4653b593b6ff59e30eaedafc1e273f7a12a5a31315059'
    'cff05232d82e1ce2d31bd3a5cf60edee558ced2d0d4ce151caec5591ca31bcab4a34ecad'
    '39c6306a52351b93396d5e3c8533b5fe1b1e0f2df4fde101440934dc4792c701e0e05ac3'
    '56e2d5a860a6bed46bda42a2d37081a4ad9675c3c37089bbe57c9f0bdad51fb0b78c43b9'
    'dad51fb0139de9b5d52cbad6dad51fb07aad5b6360cf01b9f0235d3c2d1ced0440e17684'
    '72c938a572c938a572c938a572c938a572c938a572c938a572c938a572c938a572c938a5'
    '72c938a572c938a572c938a5bff30a18bff30a18bff30a18bff30a18bff30a18bff30a18'
    'bff30a18bff30a18957f97bcbff30a18bff30a18bff30a18b84e04fdb84e04fdb84e04fd'
    'b84e04fdb84e04fdb84e04fdb84e04fdb84e04fdb84e04fdb84e04fdb84e04fdb84e04fd';

/// 글자를 32비트 수 하나로 줄인다(FNV-1a).
int hashOf(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// 비행기 슈팅 한 판: 씨앗으로만 정한 손과 프레임 간격(1~40ms)으로 논다.
int shooterTrace(int stage, int seed) {
  final e = ShooterEngine(random: Random(seed * 31 + stage))
    ..stage = stage
    ..stageTime = seed.isEven ? 0 : 38;
  final r = Random(seed * 7 + stage);
  final log = StringBuffer();
  var dx = 0.0, dy = 0.0;
  for (var i = 0; i < 1400 && !e.isOver; i++) {
    if (i % 9 == 0) {
      dx = r.nextDouble() * 14 - 7;
      dy = r.nextDouble() * 10 - 5;
    }
    if (seed % 4 != 0) e.moveBy(dx, dy);
    if (r.nextInt(400) == 0) e.bomb();
    e.tick(1 + r.nextInt(40));
    if (i % 350 == 0) log.write(jsonEncode(e.toJson()));
    for (final v in e.takeEvents()) {
      if (v.name != 'hit') log.write('${v.name}$i');
    }
  }
  log.write(jsonEncode(e.toJson()));
  return hashOf('$log');
}

/// 블록 내리기 한 판.
int blocksTrace(int seed) {
  final e = BlocksEngine(random: Random(seed));
  final r = Random(seed + 5);
  final log = StringBuffer();
  for (var i = 0; i < 1500 && !e.isOver; i++) {
    switch (r.nextInt(9)) {
      case 0 || 1:
        e.moveLeft();
      case 2 || 3:
        e.moveRight();
      case 4:
        e.rotate();
      case 5:
        e.softDrop();
      case 6 when r.nextInt(3) == 0:
        e.hardDrop();
    }
    e.tick(r.nextInt(60));
    if (i % 100 == 0) log.write(jsonEncode(e.toJson()));
  }
  log.write('${jsonEncode(e.toJson())} ${e.score} ${e.lockCount}');
  return hashOf('$log');
}

/// 마지막 게임 한 스테이지: 쉬고 있을 때만 누른다(미리 누르기는 새 기능이라 뺀다).
int finaleTrace(StageId id, int lap, int seed) {
  final s = createStage(id, lap, Random(seed));
  final r = Random(seed * 3 + lap);
  final log = StringBuffer();
  for (var i = 0; i < 2400 && s.isPlaying; i++) {
    if (i % 60 == 0) {
      switch (s) {
        case CardsStage():
          if (!s.hopping && s.slipAt == null) s.hop(s.isRight(0) ? 0 : 1);
        case MinesStage():
          if (!s.stepping) {
            for (var l = 0; l < s.lanes; l++) {
              if (s.canStep(l) && !s.isMine(s.row + 1, l)) {
                s.walkTo(l);
                break;
              }
            }
          }
        case OmokStage():
          if (s.ready) {
            s.launch((r.nextDouble() * 200 - 100, r.nextDouble() * 200 - 100));
          }
        case PlaneStage():
          break;
        default:
          final k = StageKey.values[r.nextInt(5)];
          s.keyDown(k);
          if (r.nextBool()) s.keyUp(k);
      }
    }
    s.tick(stepSeconds);
    if (i % 240 == 0) {
      log.write(
        '${s.time.toStringAsFixed(6)} ${s.progress.toStringAsFixed(6)} '
        '${s.focusY.toStringAsFixed(4)} ${s.takeCues().map((c) => c.name)};',
      );
    }
  }
  log.write('${s.status.name} ${s.time.toStringAsFixed(6)}');
  return hashOf('$log');
}

const _stages = [1, 2, 3, 5, 8, 11, 15, 40];
const _rates = [30, 60, 90, 120, 144, 240];

/// 실제 화면처럼 ±0.3ms 흔들리는 프레임 간격(마이크로초).
Iterable<int> jitter(int hz, int count, int seed) sync* {
  final r = Random(seed);
  var last = 0;
  for (var i = 1; i <= count; i++) {
    final at = (i * 1e6 / hz + (r.nextDouble() - 0.5) * 600).round();
    yield at - last;
    last = at;
  }
}

String look(ShooterEngine e) => jsonEncode(e.toJson());

// ---- 화면 여덟 개를 같은 방법으로 다루기 ----

typedef Game = ({
  String name,
  Future<MemoryStorage> Function(WidgetTester t) open,

  /// 움직임이 생기는 손놀림 한 번.
  Future<void> Function(WidgetTester t) poke,

  /// 저장에 들어가는 판(글자).
  String Function(WidgetTester t) state,

  /// 시간이 늘 흐르는 게임.
  bool live,
});

final games = <Game>[
  (
    name: 'blocks',
    open: bl.startGame,
    poke: (t) async {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
    },
    state: (t) => jsonEncode(bl.engineOf(t).toJson()),
    live: true,
  ),
  (
    name: 'sudoku',
    open: su.startGame,
    poke: (t) async {
      final e = su.page(t).engine;
      final i = [
        for (var i = 0; i < 81; i++)
          if (e.valueAt(i) == 0) i,
      ].first;
      await t.tap(su.cell(i));
      await t.pump();
      await t.tap(su.digit(su.answer(i) % 9 + 1));
    },
    state: (t) => jsonEncode(su.page(t).engine.toJson()),
    live: false,
  ),
  (
    name: 'mines',
    open: mi.startGame,
    poke: (t) async {
      final e = mi.engineOf(t);
      final i = [
        for (var i = 40; i < 81; i++)
          if (!e.isOpen(i) && !e.isMine(i)) i,
      ].first;
      await t.tap(mi.cell(i));
      // 지뢰를 밟았을 때와 같은 세기로 민다(결과 카드는 뜨지 않게).
      t.widget<ImpactBox>(find.byType(ImpactBox)).impact.hit(5, 9);
    },
    state: (t) => jsonEncode(mi.engineOf(t).toJson()),
    live: false,
  ),
  (
    name: 'merge',
    open: me.startGame,
    poke: (t) async {
      for (final k in const [
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowRight,
      ]) {
        await t.sendKeyEvent(k);
        await t.pump(const Duration(milliseconds: 16));
      }
    },
    state: (t) => jsonEncode(me.engineOf(t).toJson()),
    live: false,
  ),
  (
    name: 'solitaire',
    open: so.startNew,
    poke: (t) async => so.page(t).drawStock(),
    state: (t) => jsonEncode(so.engineOf(t).toJson()),
    live: false,
  ),
  (
    name: 'omok',
    open: (t) => om.startNew(t, chooser: om.ScriptedChooser().call),
    poke: (t) async {
      final e = om.engineOf(t);
      final i = [
        for (var i = 112; i < 225; i++)
          if (e.at(i) == Stone.none) i,
      ].first;
      om.page(t).tapPoint(i);
      om.page(t).tapPoint(i);
    },
    state: (t) => jsonEncode(om.engineOf(t).toJson()),
    live: false,
  ),
  (
    name: 'shooter',
    open: sh.open,
    poke: (t) async => sh.page(t).bomb(),
    state: (t) => look(sh.page(t).engine),
    live: true,
  ),
  (
    name: 'finale',
    open: fi.openFinale,
    poke: (t) async => fi.pageOf(t).stage.bump(3, 9),
    state: (t) => jsonEncode(fi.pageOf(t).run.toJson()),
    live: true,
  ),
];

Future<void> flow(WidgetTester t, int ms, [int frame = 16]) async {
  for (var at = 0; at < ms; at += frame) {
    await t.pump(Duration(milliseconds: frame));
  }
}

void reduceMotion(WidgetTester t, {bool on = true}) {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: on);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// 판 하나만 띄운다(흔들리는 상자 안에).
Future<Impact> pumpBoard(WidgetTester t, Widget board) async {
  final impact = Impact();
  addTearDown(impact.dispose);
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: ImpactBox(impact: impact, child: board),
        ),
      ),
    ),
  );
  return impact;
}

void main() {
  final views = <String, int>{};
  void saw(String what, [int n = 1]) =>
      views.update(what, (v) => v + n, ifAbsent: () => n);

  group('① 규칙은 옛 코드와 똑같다', () {
    String at(String all, int i) => all.substring(i * 8, i * 8 + 8);
    String hex(int v) => v.toRadixString(16).padLeft(8, '0');

    test('비행기 슈팅 320판', () {
      for (var a = 0; a < _stages.length; a++) {
        for (var seed = 0; seed < 40; seed++) {
          expect(
            hex(shooterTrace(_stages[a], seed)),
            at(_oldShooter, a * 40 + seed),
            reason: '${_stages[a]}단계 씨앗 $seed',
          );
          saw('규칙: 비행기 슈팅');
        }
      }
    });

    test('블록 내리기 200판', () {
      for (var seed = 0; seed < 200; seed++) {
        expect(hex(blocksTrace(seed)), at(_oldBlocks, seed), reason: '$seed');
        saw('규칙: 블록 내리기');
      }
    });

    test('마지막 게임 8스테이지 × 3바퀴 × 12판(미리 누르기 없이)', () {
      var i = 0;
      for (final id in StageId.values) {
        for (var lap = 1; lap <= 3; lap++) {
          for (var seed = 0; seed < 12; seed++) {
            // 오목은 M10에서 규칙을 일부러 바꿨다(밀려나면 탈락).
            if (id == StageId.omok) {
              i++;
              continue;
            }
            expect(
              hex(finaleTrace(id, lap, seed)),
              at(_oldFinale, i++),
              reason: '${id.name} $lap $seed',
            );
            saw('규칙: 마지막 게임');
          }
        }
      }
    });

    test('저장에 그림용 값이 들어가지 않는다', () {
      for (final stage in _stages) {
        final e = ShooterEngine(random: Random(stage))
          ..stage = stage
          ..stageTime = 30;
        for (var i = 0; i < 900 && !e.isOver; i++) {
          e.tickMicros(16667);
        }
        final json = e.toJson();
        expect(json.keys.toSet(), {
          ...['x', 'y', 'planes', 'bombs', 'power', 'stage', 'score', 'safe'],
          ...['time', 'spawn', 'down', 'foes', 'bullets', 'items'],
        });
        for (final f in json['foes']! as List) {
          expect((f as Map).keys, isNot(contains('px')));
        }
        // 이어 하기: 되살린 판은 첫 그림부터 제자리다(옛 자리에서 튀지 않음).
        final back = ShooterEngine.fromJson(
          jsonDecode(look(e)) as Map<String, Object?>,
          random: Random(1),
        );
        if (back != null) {
          for (final f in back.foes) {
            expect((f.px, f.py), (f.x, f.y));
          }
        }
        saw('저장: 비행기 슈팅');
      }
    });
  });

  group('② 비행기 슈팅 이어 그리기', () {
    test('프레임을 어떻게 나눠도 같은 판(1/1000ms까지)', () {
      for (final hz in _rates) {
        for (final stage in _stages) {
          for (var seed = 0; seed < 4; seed++) {
            ShooterEngine make() => ShooterEngine(random: Random(seed))
              ..stage = stage
              ..stageTime = 36;
            final a = make(), b = make();
            var total = 0;
            for (final us in jitter(hz, hz * 4, seed)) {
              a.tickMicros(us);
              total += us;
            }
            // 견줄 쪽은 0.1초씩 크게 나눠 흘린다.
            for (; total > 0; total -= 100000) {
              b.tickMicros(min(total, 100000));
            }
            expect(look(a), look(b), reason: '$hz $stage $seed');
            saw('프레임 나누기');
          }
        }
      }
    });

    test('그려지는 자리는 뒤로 가거나 튀지 않는다', () {
      for (final hz in _rates) {
        for (final stage in _stages) {
          for (var seed = 0; seed < 3; seed++) {
            final e = ShooterEngine(random: Random(seed))
              ..stage = stage
              ..stageTime = seed == 0 ? 43 : 0;
            final foeAt = <Foe, Offset>{};
            final ballAt = <FoeBullet, Offset>{};
            final shotAt = <Shot, double>{}, itemAt = <PowerItem, double>{};
            for (final us in jitter(hz, hz * 6, seed)) {
              e
                ..safe = 1
                ..moveBy(sin(e.stageTime * 2) * 300 * us / 1e6, 0)
                ..tickMicros(us);
              final k = e.blend, s = us / 1e6;
              expect(k, inInclusiveRange(0, 1));
              Offset mix(double ax, double ay, double bx, double by) =>
                  Offset(ax + (bx - ax) * k, ay + (by - ay) * k);
              for (final f in e.foes) {
                final p = mix(f.px, f.py, f.x, f.y);
                final was = foeAt[f];
                // 가장 빠른 적(아래로 321, 옆으로 흔들림 120)보다 멀리 못 간다.
                if (was != null) {
                  expect((p - was).distance, lessThan(460 * s + 0.01));
                }
                foeAt[f] = p;
              }
              for (final b in e.bullets) {
                final p = mix(b.px, b.py, b.x, b.y);
                final was = ballAt[b];
                if (was != null) {
                  final v = Offset(b.vx, b.vy).distance;
                  // 막 나온 총알의 첫 걸음만 덜 간다.
                  expect((p - was).distance, lessThan(v * s + 0.01));
                }
                ballAt[b] = p;
              }
              for (final x in e.shots) {
                final p = x.py + (x.y - x.py) * k, was = shotAt[x];
                if (was != null) {
                  expect(was - p, inInclusiveRange(-0.001, 540 * s + 0.01));
                }
                shotAt[x] = p;
              }
              for (final x in e.items) {
                final p = x.py + (x.y - x.py) * k, was = itemAt[x];
                if (was != null) {
                  expect(p - was, inInclusiveRange(-0.001, 70 * s + 0.01));
                }
                itemAt[x] = p;
              }
            }
            expect(foeAt, isNotEmpty);
            expect(shotAt, isNotEmpty);
            saw('이어 그리기: 적');
            saw('이어 그리기: 내 총알');
            if (ballAt.isNotEmpty) saw('이어 그리기: 빨간 총알');
            if (itemAt.isNotEmpty) saw('이어 그리기: +');
          }
        }
      }
    });

    test('이상한 시간(음수·0·아주 김)', () {
      for (final us in const [-1 << 40, -1, 0, 1, 99999, 100000, 1 << 50]) {
        for (final stage in _stages) {
          final e = ShooterEngine(random: Random(1))..stage = stage;
          final t = ShooterEngine(random: Random(1))..stage = stage;
          e.tickMicros(us);
          t.tickMicros(us.clamp(0, 100000));
          expect(look(e), look(t));
          expect(e.blend, inInclusiveRange(0, 1));
          saw('이상한 시간: 비행기 슈팅');
        }
      }
    });

    test('기울기·고리는 언제나 정한 범위 안', () {
      for (final hz in _rates) {
        for (var seed = 0; seed < 12; seed++) {
          final r = Random(seed);
          final sky = SkyRepaint()..ring(10, 10);
          addTearDown(sky.dispose);
          for (final us in jitter(hz, hz, seed)) {
            sky.advance(us / 1e6, r.nextDouble() * 361);
            expect(sky.bank, inInclusiveRange(-1, 1));
            expect(sky.ringT ?? 0, inInclusiveRange(0, 1));
          }
          expect(sky.ringT, isNull, reason: '1초면 고리가 끝난다');
          final before = (sky.bank, sky.drift);
          for (final bad in const [0.0, -1.0]) {
            sky.advance(bad, 5);
          }
          expect((sky.bank, sky.drift), before);
          for (var i = 0; i < hz; i++) {
            sky.advance(1 / hz, 100);
          }
          expect(sky.bank.abs(), lessThan(0.01), reason: '가만히 있으면 반듯');
          saw('기울기·고리');
        }
      }
    });
  });

  group('③ 흔들림(ScreenKick)', () {
    test('어느 쪽·어느 세기·어느 화면에서도 넘지 않고 돌아온다', () {
      for (final hz in _rates) {
        for (var dir = 0; dir < 12; dir++) {
          for (final size in const [0.5, 2.0, 5.0, 9.0, 40.0]) {
            final a = dir * pi / 6;
            final k = ScreenKick(most: 9)..push(cos(a) * size, sin(a) * size);
            var far = 0.0, along = 0.0;
            for (var i = 0; i < hz * 0.6; i++) {
              k.advance(1 / hz);
              final d = sqrt(k.x * k.x + k.y * k.y);
              expect(d, lessThanOrEqualTo(9.0001));
              if (d > far) {
                far = d;
                along = k.x * cos(a) + k.y * sin(a);
              }
            }
            final why = '$hz $dir $size';
            // 민 쪽으로, 민 만큼(프레임 사이에 꼭대기가 지나갈 수 있어 넉넉히).
            expect(along, closeTo(far, 0.001), reason: why);
            final want = min(size, 9.0);
            expect(far, inInclusiveRange(want * 0.7, want * 1.05), reason: why);
            // 0.6초 뒤에는 꼭 0이고 더 프레임을 쓰지 않는다.
            expect((k.x, k.y, k.moving), (0, 0, false), reason: why);
            saw('흔들림 모양');
          }
        }
      }
    });

    test('NaN·무한대·음수 시간·아주 긴 프레임', () {
      const bad = [double.nan, double.infinity, double.negativeInfinity];
      for (final b in bad) {
        for (final (x, y) in [(b, 0.0), (0.0, b), (b, b)]) {
          final k = ScreenKick()..push(x, y);
          expect(k.moving, isFalse);
          k
            ..push(0, 5)
            ..push(x, y)
            ..advance(0.01);
          expect(k.y, greaterThan(0));
          expect(k.x, 0);
          saw('흔들림: 이상한 수');
        }
      }
      for (final s in const [-5.0, 0.0, 3600.0]) {
        final k = ScreenKick()..push(0, 5);
        for (var i = 0; i < 20; i++) {
          k.advance(s);
          expect(k.x.isFinite && k.y.isFinite, isTrue);
        }
        expect(k.moving, s <= 0);
        saw('흔들림: 이상한 수');
      }
    });

    testWidgets('흔들리는 도중에도 누른 칸이 그대로다: 스도쿠 81칸', (t) async {
      usePhoneSize(t);
      final e = SudokuEngine(knownSudoku());
      final got = <int>[];
      final impact = await pumpBoard(
        t,
        SudokuBoard(engine: e, side: 360, onTapCell: got.add),
      );
      final at = [for (var i = 0; i < 81; i++) t.getCenter(su.cell(i))];
      for (var i = 0; i < 81; i++) {
        impact.hit(9 * cos(i * 1.0), 9 * sin(i * 1.0));
        await t.pump();
        await t.pump(const Duration(milliseconds: 24));
        expect((t.getCenter(su.cell(i)) - at[i]).distance, greaterThan(3));
        await t.tapAt(at[i]);
        expect(got.last, i);
        expect(got, hasLength(i + 1));
        saw('흔들릴 때 누르기: 스도쿠');
      }
      await t.pumpAndSettle();
    });

    testWidgets('흔들리는 도중에도 누른 점이 그대로다: 오목 225점', (t) async {
      usePhoneSize(t);
      final got = <int>[];
      final impact = await pumpBoard(
        t,
        OmokBoard(
          engine: OmokEngine(),
          side: 360,
          preview: null,
          onTapPoint: (i, {direct = false}) => got.add(i),
        ),
      );
      final box = t.getRect(find.byType(OmokBoard));
      const pitch = 360 / 15, inset = pitch * 11.5 / 24;
      for (var i = 0; i < 225; i++) {
        impact.hit(9 * cos(i * 1.0), 9 * sin(i * 1.0));
        await t.pump();
        await t.pump(const Duration(milliseconds: 24));
        await t.tapAt(
          box.topLeft + Offset(inset + i % 15 * pitch, inset + i ~/ 15 * pitch),
        );
        expect(got.last, i);
        saw('흔들릴 때 누르기: 오목');
      }
      await t.pumpAndSettle();
    });
  });

  group('④ 마지막 게임의 걸음', () {
    test('시간이 어긋나지 않고, 어느 프레임도 멈추거나 몰아 가지 않는다', () {
      for (final hz in _rates) {
        for (final pace in const [1.0, 0.85, 0.7]) {
          for (var seed = 0; seed < 8; seed++) {
            final s = _Counter()..pace = pace;
            var real = 0.0;
            for (final us in jitter(hz, hz * 8, seed)) {
              final before = s.steps;
              s.tick(us / 1e6);
              real += us / 1e6;
              final n = s.steps - before;
              final fair = 120 / hz;
              expect(n, inInclusiveRange(fair.floor(), fair.ceil()));
              // 실제 시간과 한 걸음 반 넘게 벌어지지 않는다.
              expect((s.time / pace - real).abs(), lessThan(1.5 / 120 + 1e-6));
              expect(s.biggest, lessThanOrEqualTo(stepSeconds + 1e-12));
            }
            saw('걸음 고르기');
          }
        }
      }
    });

    test('불규칙한 프레임(1~200ms)과 이상한 시간', () {
      for (var seed = 0; seed < 60; seed++) {
        final r = Random(seed);
        final s = _Counter();
        var real = 0.0;
        for (var i = 0; i < 600; i++) {
          if (r.nextInt(20) == 0) {
            for (final bad in const [double.nan, double.infinity, -1.0, 0.0]) {
              final before = s.steps;
              s.tick(bad);
              expect(s.steps, before);
            }
          }
          final d = r.nextInt(8) == 0
              ? r.nextDouble() * 0.2
              : r.nextDouble() * 0.03;
          real += min(d, 0.1);
          s.tick(d);
          expect((s.time - real).abs(), lessThan(1.5 / 120 + 1e-6));
        }
        saw('걸음: 불규칙');
      }
    });

    test('8스테이지 × 5바퀴 × 화면 6가지: 마구 만져도 값이 말이 된다', () {
      for (final id in StageId.values) {
        for (var lap = 1; lap <= finaleLaps; lap++) {
          for (final hz in _rates) {
            final s = createStage(id, lap, Random(hz));
            final r = Random(hz + lap);
            for (final us in jitter(hz, hz * 12, hz)) {
              final x = r.nextDouble() * worldW, y = r.nextDouble() * worldH;
              switch (r.nextInt(12)) {
                case 0:
                  s.pointerDown(x, y);
                case 1:
                  s.pointerMove(x, y, 4, 4);
                case 2:
                  s.pointerUp(x, y);
                case 3:
                  s.tap(x, y);
                case 4:
                  s.swipe(Dir.values[r.nextInt(4)]);
                case 5 when r.nextInt(4) == 0:
                  s.pointerCancel();
                case 6:
                  s.keyDown(StageKey.values[r.nextInt(5)]);
              }
              s.tick(us / 1e6);
              final (bx, by) = s.takeBump();
              expect(bx.isFinite && by.isFinite, isTrue);
              expect(s.takeBump(), (0, 0));
              expect(s.progress, inInclusiveRange(0, 1));
              expect(s.focusY.isFinite, isTrue);
            }
            saw('마구 만지기');
          }
        }
      }
    });
  });

  group('⑤ 미리 누르기', () {
    test('카드: 0.046초 뒤부터 받고, 한 번 누르면 꼭 한 번만 뛴다', () {
      for (var lap = 1; lap <= finaleLaps; lap++) {
        for (var seed = 0; seed < 5; seed++) {
          for (var k = 0; k <= 24; k++) {
            for (final cancel in const [false, true]) {
              final s = CardsStage(lap: lap, random: Random(seed));
              void run(int n) {
                for (; n > 0; n--) {
                  s.tick(stepSeconds);
                }
              }

              s.hop(s.isRight(0) ? 0 : 1);
              run(k);
              final midair = s.hopping;
              s.hop(s.isRight(0) ? 0 : 1);
              if (cancel) s.pointerCancel();
              run(60);
              // 한 번 뛰는 데 1/6.5초. 30%를 넘긴 뒤(6걸음부터)에 받는다.
              final want = k < 6 || (cancel && midair) ? 1 : 2;
              expect(s.row, want, reason: '$lap $seed $k $cancel');
              expect(s.isPlaying, isTrue);
              saw('미리 누르기: 카드');
            }
          }
        }
      }
    });

    test('지뢰: 0.077초 뒤부터 받고, 한 번 누르면 꼭 한 걸음', () {
      for (var lap = 1; lap <= finaleLaps; lap++) {
        for (var seed = 0; seed < 5; seed++) {
          for (var k = 0; k <= 28; k++) {
            for (final cancel in const [false, true]) {
              final s = MinesStage(lap: lap, random: Random(seed));
              void run(int n) {
                for (; n > 0; n--) {
                  s.tick(stepSeconds);
                }
              }

              int safe() => [
                for (var l = 0; l < s.lanes; l++)
                  if (s.canStep(l) && !s.isMine(s.row + 1, l)) l,
              ].first;
              final start = s.row;
              s.walkTo(safe());
              run(k);
              final midair = s.stepping;
              s.walkTo(safe());
              if (cancel) s.pointerCancel();
              run(60);
              final want = k < 10 || (cancel && midair) ? 1 : 2;
              expect(s.row - start, want, reason: '$lap $seed $k $cancel');
              saw('미리 누르기: 지뢰');
            }
          }
        }
      }
    });

    test('오목: 0.5초 안에 멈추면 날아가고, 아니면 버린다. 취소하면 안 난다', () {
      for (var lap = 1; lap <= finaleLaps; lap++) {
        for (var v = 60; v <= 900; v += 40) {
          OmokStage make() => OmokStage(lap: lap, random: Random(v))
            ..stones.clear()
            ..vy = v.toDouble();
          // 아무것도 안 할 때 멈추기까지 걸리는 걸음.
          final twin = make();
          var rest = 0;
          while (!twin.ready && rest < 600) {
            twin.tick(stepSeconds);
            rest++;
          }
          if ((rest - 60).abs() <= 1) continue;
          for (final cancel in const [false, true]) {
            final s = make();
            final wasReady = s.ready;
            s
              ..pointerDown(200, 500)
              ..pointerMove(200, 600, 0, 100)
              ..pointerUp(200, 600);
            if (cancel) s.pointerCancel();
            var flew = wasReady;
            for (var i = 0; i < 90; i++) {
              final before = s.vy;
              s.tick(stepSeconds);
              if (s.vy < before - 300 && before.abs() < 60) flew = true;
            }
            expect(
              flew,
              wasReady || (!cancel && rest < 60),
              reason: '$lap $v $rest $cancel',
            );
            saw('미리 누르기: 오목');
          }
        }
      }
    });
  });

  group('⑥ 블록 그림의 움직임', () {
    test('그림은 규칙을 바꾸지 않고, 0.4초면 진짜 판과 같아진다', () {
      for (final hz in _rates) {
        for (var seed = 0; seed < 25; seed++) {
          final e = BlocksEngine(random: Random(seed));
          final m = BlocksMotion()..reset(e);
          final r = Random(seed);
          var locks = 0, cleared = 0;
          for (var i = 0; i < 260 && !e.isOver; i++) {
            final lock0 = e.lockCount, top0 = e.y;
            switch (r.nextInt(6)) {
              case 0:
                e.moveLeft();
              case 1:
                e.moveRight();
              case 2:
                e.rotate();
              case 3:
                e.softDrop();
              case 4:
                e.hardDrop();
              default:
                e.tick(200);
            }
            final json = jsonEncode(e.toJson());
            final fell = m.follow(e);
            if (e.lockCount != lock0) {
              locks++;
              cleared += e.lastCleared;
              expect(fell, inInclusiveRange(0, BlocksEngine.rows));
              expect(m.rows, hasLength(e.lastCleared));
              final low = e.lastPiece.map((c) => c.$2).reduce(min);
              expect(fell, max(0, low - top0));
              // 줄기는 판 안에서 위 → 아래로.
              for (final (x, top, bottom) in m.path) {
                expect(x, inInclusiveRange(0, BlocksEngine.cols - 1));
                expect(top >= 0 && bottom <= BlocksEngine.rows, isTrue);
                expect(bottom, greaterThanOrEqualTo(top));
              }
            } else {
              expect(fell, 0);
            }
            for (var n = r.nextInt(6); n > 0; n--) {
              m.advance(1 / hz);
              expect(m.dx.abs() <= 1.5 && m.dy.abs() <= 1.5, isTrue);
              expect(m.turn.abs() <= pi / 2, isTrue);
              // 내려오는 줄끼리 순서가 뒤집히거나 겹치지 않는다.
              for (var y = 1; y < BlocksEngine.rows; y++) {
                expect(
                  y - m.liftOf(y),
                  greaterThan(y - 1 - m.liftOf(y - 1) + 0.999),
                );
              }
            }
            expect(jsonEncode(e.toJson()), json);
          }
          expect(locks, greaterThan(0));
          for (var i = 0; i < hz * 0.4; i++) {
            m.advance(1 / hz);
          }
          expect(
            (m.dx, m.dy, m.turn, m.streak, m.rows.length),
            (0, 0, 0, 0, 0),
          );
          for (var y = 0; y < BlocksEngine.rows; y++) {
            expect(m.liftOf(y), 0);
            for (var x = 0; x < BlocksEngine.cols; x++) {
              expect(m.warmth(x, y), 0);
            }
          }
          expect(m.advance(1 / hz), isFalse, reason: '멈추면 다시 그리지 않는다');
          saw('블록: 놓기·떨어진 길');
          saw('블록: 규칙은 그대로');
          saw('블록: 제자리로');
          if (cleared > 0) saw('블록: 줄 내려오기');
        }
      }
    });

    test('움직이는 어느 순간에도 그릴 수 있다', () {
      for (var seed = 0; seed < 60; seed++) {
        final e = BlocksEngine(random: Random(seed));
        final m = BlocksMotion()..reset(e);
        final r = Random(seed);
        for (var i = 0; i < 60 && !e.isOver; i++) {
          r.nextBool() ? e.hardDrop() : e.rotate();
          m
            ..follow(e)
            ..advance(r.nextDouble() * 0.2);
          final rec = PictureRecorder();
          BlocksBoardPainter(
            engine: e,
            cell: 4.0 + seed,
            motion: m,
            repaint: const AlwaysStoppedAnimation(0),
          ).paint(Canvas(rec), Size(9.0 * (4 + seed), 16.0 * (4 + seed)));
          rec.endRecording().dispose();
        }
        saw('블록: 그리기');
      }
    });
  });

  group('⑦ 화면: 움직이는 도중에 끊기', () {
    const whens = [0, 16, 48, 96, 160, 260];
    for (final g in games) {
      testWidgets('${g.name}: 도중에 화면이 사라져도 뒤탈이 없다', (t) async {
        for (final ms in whens) {
          await g.open(t);
          await g.poke(t);
          await flow(t, ms);
          await unmount(t);
          await t.pump(const Duration(seconds: 2));
          expect(t.takeException(), isNull, reason: '$ms');
          saw('도중에: 화면 없애기');
        }
      });

      testWidgets('${g.name}: 도중에 앱이 가려졌다 와도 판이 그대로다', (t) async {
        for (final ms in whens) {
          await g.open(t);
          await g.poke(t);
          await flow(t, ms);
          t.binding
            ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
            ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          final kept = g.state(t);
          // 한참 뒤에 돌아온다: 아주 긴 프레임 하나.
          await t.pump(const Duration(minutes: 3));
          expect(g.state(t), kept, reason: '$ms');
          t.binding
            ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
            ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pumpAndSettle();
          expect(g.state(t), kept, reason: '$ms');
          expect(find.text('계속하기'), findsOneWidget);
          await t.tap(find.text('계속하기'));
          await flow(t, 700);
          expect(t.takeException(), isNull);
          await unmount(t);
          saw('도중에: 앱 가림');
        }
      });

      testWidgets('${g.name}: 도중에 새 게임을 하면 움직임이 남지 않는다', (t) async {
        for (final ms in whens) {
          await g.open(t);
          await g.poke(t);
          await flow(t, ms);
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await flow(t, 500);
          if (find.text('새 게임').evaluate().isEmpty) {
            // Esc를 쓰지 않는 게임은 위 막대의 멈춤 버튼으로.
            await t.tap(find.byTooltip('멈춤'));
            await flow(t, 500);
          }
          await t.tap(find.text('새 게임'));
          await flow(t, 900);
          if (find.text('시작하기').evaluate().isNotEmpty) {
            await t.tap(find.text('시작하기'));
            await flow(t, 900);
          }
          final box = find.byType(ImpactBox);
          if (box.evaluate().isNotEmpty) {
            final k = t.widget<ImpactBox>(box).impact.kick;
            if (!g.live) expect((k.x, k.y), (0, 0));
          }
          expect(t.takeException(), isNull);
          await unmount(t);
          saw('도중에: 새 게임');
        }
      });

      testWidgets('${g.name}: 작은 화면·큰 글자에서도 넘치지 않는다', (t) async {
        for (final size in const [
          Size(320, 568),
          Size(360, 640),
          Size(430, 932),
          Size(768, 1024),
        ]) {
          for (final scale in const [1.0, 2.0]) {
            await g.open(t);
            t.view.physicalSize = size * 3;
            t.platformDispatcher.textScaleFactorTestValue = scale;
            await flow(t, 48);
            await g.poke(t);
            await flow(t, 300);
            expect(t.takeException(), isNull, reason: '$size $scale');
            await unmount(t);
            saw('화면 크기·글자 크기');
          }
        }
      });

      testWidgets('${g.name}: 동작 줄이기에서는 판이 밀리지 않는다', (t) async {
        reduceMotion(t);
        await g.open(t);
        for (var i = 0; i < 3; i++) {
          final box = find.byType(ImpactBox);
          final inner = find.descendant(
            of: box,
            matching: find.byType(RepaintBoundary),
          );
          final has = box.evaluate().isNotEmpty;
          final at = has ? t.getTopLeft(inner.first) : Offset.zero;
          await g.poke(t);
          for (var n = 0; n < 12; n++) {
            await t.pump(const Duration(milliseconds: 16));
            if (has) expect(t.getTopLeft(inner.first), at);
            if (g.name == 'finale') {
              expect(fi.pageOf(t).scene.kick.moving, isFalse);
            }
          }
          saw('동작 줄이기');
        }
        await unmount(t);
      });
    }
  });

  group('⑧ 솔리테어: 마구 끌고 놓기', () {
    for (var seed = 0; seed < 16; seed++) {
      testWidgets('씨앗 $seed', (t) async {
        await so.startNew(t, seed: seed);
        final r = Random(seed);
        final area = t.getRect(find.byType(SolitaireBoard));
        Offset spot() => Offset(
          area.left + r.nextDouble() * area.width,
          area.top + r.nextDouble() * min(area.height, 330),
        );
        for (var i = 0; i < 24; i++) {
          final what = r.nextInt(6);
          switch (what) {
            case 0:
              so.page(t).drawStock();
            case 1:
              await t.tapAt(spot());
            case 2:
              final undo = find.byKey(const ValueKey('solitaire-undo'));
              await t.tap(undo, warnIfMissed: false);
            default:
              final g = await t.startGesture(spot());
              for (var n = 2 + r.nextInt(4); n > 0; n--) {
                await g.moveTo(spot());
                await t.pump(const Duration(milliseconds: 8));
              }
              // 여러 끝: 놓기, 취소, 두 번째 손가락이 끼어든 뒤 놓기.
              switch (r.nextInt(4)) {
                case 0:
                  await g.cancel();
                case 1:
                  final other = await t.startGesture(spot(), pointer: 77);
                  await other.moveBy(const Offset(30, 30));
                  await g.up();
                  await other.up();
                default:
                  await g.up();
              }
          }
          // 반은 다 멈춘 뒤, 반은 움직이는 도중에 다음 손놀림.
          await t.pump(Duration(milliseconds: r.nextInt(90)));
          final e = so.engineOf(t);
          final all = [
            for (var p = 0; p < SolitaireEngine.pileCount; p++)
              ...e.pileCards(p),
          ];
          expect(all.toSet(), hasLength(52));
          if (i.isOdd) continue;
          await t.pumpAndSettle();
          final b = t.state<SolitaireBoardState>(find.byType(SolitaireBoard));
          expect(b.isDragging, isFalse);
          for (final face in find.byType(CardView).evaluate()) {
            final id = (face.widget as CardView).card;
            final home = t.getRect(so.cardFinder(id));
            final seen = t.getRect(find.byWidget(face.widget));
            expect(
              (seen.topLeft - home.topLeft).distance,
              lessThan(0.01),
              reason: '씨앗 $seed 손놀림 $i 카드 $id',
            );
            expect(seen.width, closeTo(home.width, 0.01));
          }
          expect(t.takeException(), isNull);
          saw('솔리테어: 멈추면 제자리');
        }
        await unmount(t);
      });
    }

    testWidgets('끄는 동안 카드를 다시 만들지 않는다', (t) async {
      await so.startNew(t);
      final e = so.engineOf(t);
      for (var c = 0; c < 7; c++) {
        final id = e.column(c).last;
        final at = t.getCenter(so.cardFinder(id));
        final g = await t.startGesture(at);
        await g.moveBy(const Offset(0, 30));
        await t.pump(const Duration(milliseconds: 200));
        final built = <Type>[];
        debugOnRebuildDirtyWidget = (el, _) => built.add(el.widget.runtimeType);
        for (var i = 0; i < 5; i++) {
          await g.moveBy(const Offset(3, 2));
          await t.pump(const Duration(milliseconds: 8));
        }
        debugOnRebuildDirtyWidget = null;
        expect(built, isNot(contains(CardView)));
        expect(built, isNot(contains(SolitaireBoard)));
        await g.cancel();
        await t.pumpAndSettle();
        saw('성능: 솔리테어 끌기');
      }
      await unmount(t);
    });
  });

  group('⑨ 성능: 프레임마다 화면을 다시 만들지 않는다', () {
    for (final g in games) {
      testWidgets(g.name, (t) async {
        await g.open(t);
        final box = find.byType(ImpactBox);
        if (box.evaluate().isNotEmpty) {
          t.widget<ImpactBox>(box).impact.hit(6, 6);
        } else {
          await g.poke(t);
        }
        await t.pump();
        final built = <String>{};
        debugOnRebuildDirtyWidget = (el, _) =>
            built.add('${el.widget.runtimeType}');
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 16));
        }
        debugOnRebuildDirtyWidget = null;
        for (final heavy in [
          ...['BlocksPage', 'SudokuPage', 'MinesPage', 'MergePage'],
          ...['SolitairePage', 'OmokPage', 'ShooterPage', 'FinalePage'],
          ...['SudokuBoard', 'MinesBoard', 'MergeBoard', 'OmokBoard'],
        ]) {
          expect(built, isNot(contains(heavy)));
        }
        saw('성능: 흔들릴 때');
        if (!g.live) {
          // 다 멈추면 프레임을 더 쓰지 않는다(배터리).
          await t.pumpAndSettle();
          expect(t.binding.transientCallbackCount, 0);
          saw('성능: 멈추면 프레임 없음');
        }
        await unmount(t);
      });
    }
  });

  group('검정에서 찾아 고친 문제', () {
    testWidgets('A. 동작 줄이기: 폭탄 고리가 화면에 남지 않는다', (t) async {
      reduceMotion(t);
      await sh.open(t);
      sh.page(t).bomb();
      await flow(t, 1500);
      final paint = t.widget<CustomPaint>(
        find.byKey(const ValueKey('shooter-sky')),
      );
      expect((paint.painter! as ShooterBoardPainter).sky.ringT, isNull);
      await unmount(t);
    });

    testWidgets('B. 지뢰 찾기: 첫 탭으로 넓게 열릴 때도 물결이 보인다', (t) async {
      await mi.startGame(t);
      await t.tap(mi.cell(40));
      await t.pump();
      final e = mi.engineOf(t);
      final open = [for (var i = 0; i < 81; i++) e.isOpen(i)];
      expect(open.where((o) => o).length, greaterThan(5));
      expect(t.binding.transientCallbackCount, greaterThan(0));
      await unmount(t);
    });

    testWidgets('C. 오목: 판의 첫 돌도 내려앉는다', (t) async {
      final e = OmokEngine();
      Widget board() => OmokBoard(
        engine: e,
        side: 360,
        preview: null,
        onTapPoint: (_, {direct = false}) {},
      );
      await pumpBoard(t, board());
      for (final (i, move) in const [112, 113].indexed) {
        expect(e.play(move), isTrue);
        await pumpBoard(t, board());
        final p = t
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((c) => c.painter)
            .whereType<OmokBoardPainter>()
            .single;
        expect(p.drop.value, lessThan(1), reason: '${i + 1}번째 돌');
        await t.pumpAndSettle();
      }
    });

    testWidgets('D. 마지막 게임: 흔들리는 순간 동작 줄이기를 켜면 화면이 밀린 채 굳지 않는다', (t) async {
      await fi.openFinale(t);
      fi.pageOf(t).stage.bump(0, 11);
      await flow(t, 48);
      expect(fi.pageOf(t).scene.kick.moving, isTrue);
      reduceMotion(t);
      await flow(t, 1500);
      expect(fi.pageOf(t).scene.kick.moving, isFalse);
      await unmount(t);
    });

    testWidgets('E. 끌기는 휴대폰이 알려 준 문턱(8px)을 그대로 따른다', (t) async {
      t.view.gestureSettings = const GestureSettings(physicalTouchSlop: 24);
      addTearDown(t.view.resetGestureSettings);
      await so.startNew(t);
      final board = t.state<SolitaireBoardState>(find.byType(SolitaireBoard));
      final id = so.engineOf(t).column(0).last;
      final g = await t.startGesture(t.getCenter(so.cardFinder(id)));
      var moved = 0;
      while (!board.isDragging && moved < 60) {
        moved++;
        await g.moveBy(const Offset(1, 0));
      }
      expect(moved, 9);
      await g.cancel();
      await t.pumpAndSettle();
      await unmount(t);
    });
  });

  test('센 확인은 3,000가지가 넘는다', () {
    final total = views.values.fold(0, (a, b) => a + b);
    // ignore: avoid_print
    print(
      'M8 확인 수: $total\n'
      '${views.entries.map((e) => '  ${e.key}: ${e.value}').join('\n')}',
    );
    expect(total, greaterThanOrEqualTo(3000));
  });
}

/// 걸음만 세는 스테이지.
class _Counter extends FinaleStage {
  _Counter() : super(lap: 1);
  int steps = 0;
  double biggest = 0;
  @override
  StageId get id => StageId.blocks;
  @override
  double get progress => 0;
  @override
  double get focusY => 0;
  @override
  void step(double dt) {
    steps++;
    biggest = max(biggest, dt);
  }
}
