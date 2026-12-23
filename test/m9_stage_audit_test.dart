import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/games/finale/finale_draw.dart';
import 'package:game/src/games/finale/finale_page.dart';
import 'package:game/src/games/finale/finale_panels.dart';
import 'package:game/src/games/finale/finale_run.dart';
import 'package:game/src/games/finale/finale_scene.dart';
import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/paint_deep.dart';
import 'package:game/src/games/finale/stage_cards.dart';
import 'package:game/src/games/finale/stage_mines.dart';
import 'package:game/src/widgets/game_scaffold.dart';

import 'finale_page_test.dart' as fi;
import 'm8_audit_test.dart' as m8;
import 'support/harness.dart';

/// M9 검정(지뢰 찾기의 내 자리, 솔리테어의 떨어지는 카드). 만든 쪽과 따로 썼다.
///
/// '확인' 하나 = 한 가지 물음 × 한 가지 상황. 통과한 것만 센다.
/// '검정에서 찾은 문제' 묶음은 바른 동작을 적은 것이라 고치기 전에는 실패한다.

/// 옛 코드(cf54793)로 뽑은 결과: 솔리테어·지뢰 찾기 × 3바퀴 × 60판.
/// 뛰는 도중에도 아무 때나 누르고, 가끔 틀리고, 가끔 누름을 취소한다.
const _old =
    '26febfc095c98d9f7d3dd793fd635bb73cea72159ddcfccbda5482b18056427b8cbc02aa'
    '5f0da4e1983f0d5e8353fa015872dcf13ece0673d0d69cf4fd856b537e8d202838941d06'
    'eab871581f650f9bf6c48ef0047da6b5a5287a4ff99120bda1babecf6916781d0dd423b5'
    'cb1029aaef46e80ed0288e45364591e0cec911672cb0fcc0c8ac87cdf7b1783510d44eb5'
    'a38b446738b98808d0834ae6d4091100f605dfa7d861dc34961ec5ac14aaf98bd762ef61'
    'd51a7a75f5f1ab9ed15ad987be66ef0a9cff4944851bcad341a4ee5597f60df71f17fefd'
    'df131d934ed4b2e3105d39f5928af24ec6818241efa5e55e3e22fa1e4a2bd005f0ae9ec6'
    '213c91f8f60ecf4a2679d4e145612a71865e406c6fb1ad69ad86ef10b910a0d335aa9dc4'
    '22d1f7a48aa5a982e00676742386738d36b60f55ed989318155d2e40e37585c5abdc214a'
    '57931ddb30e033fe9b2747665f3ee9ceada97d4839a1690e9b757cad59f030972556b921'
    '557f01ffd2d7170ba20a409bdcd5a2d1718a3b676f521f3bb85ba193d0ab3709eaab3ac8'
    'f4b6b38333d69b4ce026aa1ab3363680bca5a6dc544f778a875fa4b135e25d71d964c36e'
    '5f34d6d7ad9b41c4a161ef7f201c636087b3e8f97c0662db1568ca3283cea1e4c0343391'
    'e19d0b78a92f646b5b9401e172caef20b711b85e129c221b6383d97a2b319addb9f52923'
    'e766cb8b0ab98ef2d0c2b7018027dd90186aada6406242403f13f126a870b5140f6445cc'
    '381521df62e02c8fc48e491f87fd6f5a925c3fa4488b013f56790cc9444107add0717d04'
    'c6e9beb6fc2ca321babdc840f8207c1f0f58f8f184961cccdbdff3bffbf16f24540c55ba'
    '81a32a795d2be4b5cac4acfd58916fb1eb30a60d246b363606f1de9fe11b7ea79acc49a4'
    '684de05f6d31ab65002ca5c2c05a1cdb36f104536e3a7a96aefc595e9f17a599cf0b742e'
    '4900c0ef8403f23194c6295fca0e49c242976ed63a7d58e9ebff8eae6f5ef30a71eee2d6'
    '4c4da323d88cd8f279194dd0c171a85e9e8d93fcb6420aa745093f0286b79de544647718'
    '09741d7abde8b0b344a141d83e6ac8877897a3e6a2d10949a482ce34b65185e505127fc5'
    '55926f8131c078f70d3937410811d373ce897ab97be3c324ac17ec7e6368ba2cf557804c'
    '6998f1afe0985af412faaeb091d866f1db97a16e494e9733def8fec6a179e575c3b48160'
    'e6a18fc640659b6f39d87d9b0c498ab19f9d349107c2bb508fba974b61fe63ce74fd55b7'
    '6b7251dcc50791bb7adee8e617f43591c46e99b348f61f4a19c7ce8ed4dc425157430b62'
    '14e4db871e94bc7bfa6c50d31b0e571e0ff675f3d109aa09fe561e023f3c1a6b6469771a'
    '8a7210633b242c34dea43c81fa47d2cda0c4a3875da06dd26d9d933dbd5dc8de7ebd24d5'
    '542757acaa810c2f3efd29f5945784478abbea6a4e18b6fece1dd48f48659d128d7e38b0'
    '2d580fea056c5510f914f3d1afd9934a7d1ee6ebbc3f6b2efa593a2ae4f38f45c8459b4c'
    'fcdef4d8a009bcab8b6e8585ced7f52a196aad72efd190b173cd9e916d37363f65687c93'
    'be29bd0817a95c6b95d06da63261360ee900153c9f1d740eccdae21552abb0783ab42042'
    '09fbc5a98c8b14a402bfefbafdbc99cbf3faf597f46d8528403281e3a5b1c431a59f9cdf'
    'e39152b31a74772fdb77703462308dbf77f645719e46384275fe132cb77dad0743439c39'
    '40b29419e6eeed4d1fea0f28c835daaae29ce41c5f80da57b0002abd8f7885383b78c74e'
    '736db3f9c9cf1d5de6cc0eb082e879b476fd8e5f914118afe992026a0f026581e928b708'
    '8cf2fa7ccc75a95ed7f88e8ea177f4c1ea697958df4b8aa40f688373c2174d098ebb7a33'
    '8c4c50743817a9213509827a668ab8b273075cf01fec6957bb1bb8085195e443f8e0d05c'
    '7abd262d3e74af3ca2215bc096d6d567ac4ef0ebc46e3186a8bae04b131fe2583cd51c01'
    '7e018884f4a4477a4937e1e13963991a264a20f807e2f1d251e75b24db746fded7f40657';

/// 사람처럼 아무 때나(뛰는 도중에도) 누르며 논 한 판을 숫자 하나로 줄인다.
int inputTrace(StageId id, int lap, int seed) {
  final s = createStage(id, lap, Random(seed));
  final r = Random(seed * 7 + lap);
  final log = StringBuffer();
  for (var i = 0; i < 1800 && s.isPlaying; i++) {
    if (r.nextDouble() < 0.09) {
      switch (s) {
        case CardsStage():
          final good = s.isRight(0) ? 0 : 1;
          s.hop(r.nextDouble() < 0.985 ? good : 1 - good);
        case MinesStage():
          final can = [
            for (var l = 0; l < MinesStage.lanes; l++)
              if (s.canStep(l) &&
                  (!s.isMine(s.row + 1, l) || r.nextDouble() < 0.03))
                l,
          ];
          if (can.isNotEmpty) s.walkTo(can[r.nextInt(can.length)]);
        default:
      }
    }
    if (r.nextDouble() < 0.02) s.pointerCancel();
    s.tick(1 / 60);
    final (bx, by) = s.takeBump();
    log.write('${s.takeCues().map((c) => c.name)}$bx,$by;');
    switch (s) {
      case CardsStage():
        log.write('${s.row} ${s.side} ${s.stood.toStringAsFixed(5)} ');
        log.write(s.viewRow.toStringAsFixed(5));
      case MinesStage():
        log.write('${s.row} ${s.lane} ${s.blast.toStringAsFixed(5)} ');
        log.write('${s.scanned.length} ${s.walking?.to} ${s.signal}');
      default:
    }
  }
  log.write('${s.status.name} ${s.time.toStringAsFixed(6)}');
  return m8.hashOf(log.toString());
}

const _view = Rect.fromLTWH(0, 0, worldW, worldH);
const _night = 0x161616, _white = 0xffffff, _ink = 0x2c2c2c;

/// 눈으로 볼 그림을 남기는 곳. 폴더가 없으면 남기지 않는다.
final _shots = Directory('/tmp/m9-shots');

class Shot {
  Shot(this.bytes, this.w, this.h);
  final ByteData bytes;
  final int w, h;
  int at(double x, double y) {
    final i = (y.round() * w + x.round()) * 4;
    return bytes.getUint32(i) >> 8;
  }

  bool same(Shot o) {
    for (var i = 0; i < bytes.lengthInBytes; i += 4) {
      if (bytes.getUint32(i) != o.bytes.getUint32(i)) return false;
    }
    return true;
  }
}

Future<Shot> shoot(
  void Function(Canvas c) paint, {
  Size size = const Size(worldW, worldH),
  String? name,
}) async {
  final rec = ui.PictureRecorder();
  paint(Canvas(rec));
  final pic = rec.endRecording();
  final image = await pic.toImage(size.width.round(), size.height.round());
  pic.dispose();
  final bytes = (await image.toByteData())!;
  if (name != null && _shots.existsSync()) {
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    File('${_shots.path}/$name.png').writeAsBytesSync(png.buffer.asUint8List());
  }
  image.dispose();
  return Shot(bytes, size.width.round(), size.height.round());
}

Future<Shot> shootStage(FinaleStage s, {String? name}) => shoot((c) {
  final d = FinaleDraw(c, _view);
  s is MinesStage ? paintMines(d, s) : paintCards(d, s as CardsStage);
}, name: name);

/// 그리는 모든 수가 유한한지 보는 가짜 캔버스.
class Probe implements Canvas {
  int calls = 0;
  final bad = <String>[];

  bool _fine(Object? a) => switch (a) {
    final double v => v.isFinite,
    final Offset v => v.isFinite,
    final Rect v => v.isFinite,
    final RRect v => v.outerRect.isFinite,
    final Path v => v.getBounds().isFinite,
    final Paint v => v.strokeWidth.isFinite && v.strokeWidth >= 0,
    final Float64List v => v.every((e) => e.isFinite),
    _ => true,
  };

  @override
  dynamic noSuchMethod(Invocation i) {
    calls++;
    for (final a in i.positionalArguments) {
      if (!_fine(a)) bad.add('${i.memberName} $a');
    }
    return null;
  }
}

/// 지뢰를 다 치우고 [row]줄 [lane]칸에 선 판.
MinesStage standing(int lap, int row, int lane, {int seed = 1}) {
  final s = MinesStage(lap: lap, random: Random(seed));
  for (final r in s.mines) {
    r.fillRange(0, r.length, false);
  }
  return s
    ..row = row
    ..lane = lane
    ..viewRow = row.toDouble()
    ..viewLane = lane.toDouble()
    ..detector = lane.toDouble()
    ..blast = row - 6.0;
}

/// 화면 자리 ([x], [y])가 바닥의 어느 칸(가로, 줄)인지. 그림의 식만 거꾸로 푼다.
(double, double) floorAt(MinesStage s, double x, double y) {
  final z = 900 / (y - 292);
  return (s.viewLane + (x - worldW / 2) * z / 300, z - 2.9 + s.viewRow + 1);
}

/// 규칙대로 뛰어 [n]번째 카드에 선 판(연습 시간은 끝났다).
CardsStage cardsAt(int lap, int seed, int n) {
  final s = CardsStage(lap: lap, random: Random(seed));
  while (s.time < graceSeconds + 0.05 || s.row < n) {
    if (!s.hopping && s.row < n && s.stood > 0.05) s.hop(s.isRight(0) ? 0 : 1);
    // 연습 시간이 끝나기 전에는 마지막 한 장을 남겨 두지 않아도 된다.
    s.tick(1 / 60);
    if (!s.isPlaying) throw StateError('너무 일찍 끝남');
  }
  while (s.hopping) {
    s.tick(1 / 60);
  }
  return s;
}

/// 떨어지는 카드에서 가장 화면 가까이 남은 높이(세계 px). 아래 길은 가장 위,
/// 위 길(3바퀴)은 가장 아래.
double cardEdge(CardsStage s, int r, int side, {bool mirror = false}) {
  final drop = mirror ? -s.drop : s.drop, sign = mirror ? -1.0 : 1.0;
  final z = CardsStage.frontDepth + (r - s.viewRow) * CardsStage.rowDepth;
  final wx = (side * 2 - 1) * CardsStage.lane;
  final fall = CardsStage.fallOf(s.fallenFor(r, side) ?? 0);
  final a = (side * 2 - 1) * sign * min(0.6, fall / 900);
  Offset p(double x, double zz) =>
      Offset(worldW / 2 + x * 170 / zz, s.horizon + drop / zz);
  final mid = p(wx, z + 0.2);
  final ys = [
    for (final x in [wx - 0.45, wx + 0.45])
      for (final zz in [z, z + CardsStage.cardDepth])
        () {
          final v = p(x, zz) - mid;
          return mid.dy + v.dx * sin(a) + v.dy * cos(a) + fall * sign;
        }(),
  ];
  return mirror ? ys.reduce(max) : ys.reduce(min);
}

bool drawn(CardsStage s, int r, int side) =>
    CardsStage.frontDepth + (r - s.viewRow) * CardsStage.rowDepth >= 0.45 &&
    CardsStage.fallOf(s.fallenFor(r, side) ?? 0) <= 1200;

const _sizes = <String, Size>{
  '작은 폰': Size(320, 568),
  'SE': Size(375, 667),
  '기준': Size(393, 852),
  '큰 폰': Size(430, 932),
  '긴 폰': Size(360, 880),
  '태블릿': Size(768, 1024),
  '태블릿 가로': Size(1024, 768),
  '폰 가로': Size(852, 393),
};

/// 화면 전체를 진짜 그림꾼으로 그린다.
void paintScene(Canvas c, FinaleScene scene, Size size) =>
    FinalePainter(scene, WorldFit.of(size, 82)).paint(c, size);

FinaleScene sceneOf(FinaleStage s, FinalePhase phase, [double t = 0]) {
  final scene = FinaleScene()
    ..stage = s
    ..phase = phase
    ..t = t;
  addTearDown(scene.dispose);
  return scene;
}

/// 솔리테어를 열어 [wrong]이면 잘못 밟아, 아니면 오래 서 있다 잡힌다.
Future<(FinalePageState, MemoryStorageLike)> caught(
  WidgetTester t,
  int lap, {
  required bool wrong,
  Size size = const Size(393, 852),
}) async {
  final storage = await fi.openFinale(
    t,
    values: {'save.finale': fi.saveAt(lap, StageId.cards)},
    size: size,
  );
  final p = fi.pageOf(t);
  final s = p.stage as CardsStage;
  s.time = graceSeconds + 0.1;
  await t.pump(const Duration(milliseconds: 16));
  if (wrong) s.hop(s.isRight(0) ? 1 : 0);
  for (var i = 0; i < 300 && s.isPlaying; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
  expect(s.status, StageStatus.failed);
  expect(p.phase, FinalePhase.failed);
  return (p, storage.values);
}

typedef MemoryStorageLike = Map<String, String>;

void main() {
  final views = <String, int>{};
  void saw(String what, [int n = 1]) =>
      views.update(what, (v) => v + n, ifAbsent: () => n);

  setUpAll(() async {
    final font = FontLoader('Inter')
      ..addFont(
        File('assets/fonts/Inter-SemiBold.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await font.load();
  });

  group('① 규칙은 옛 코드와 똑같다', () {
    test('솔리테어·지뢰 찾기 × 3바퀴 × 60판: 아무 때나 누르기', () {
      var i = 0;
      for (final id in [StageId.cards, StageId.mines]) {
        for (var lap = 1; lap <= 3; lap++) {
          for (var seed = 0; seed < 60; seed++) {
            expect(
              inputTrace(id, lap, seed).toRadixString(16).padLeft(8, '0'),
              _old.substring(i * 8, i * 8 + 8),
              reason: '${id.name} $lap바퀴 $seed판',
            );
            i++;
            saw('규칙: 옛 코드와 같은 판');
          }
        }
      }
    });

    test('잡힌 뒤 그림만 움직인다: 규칙 값은 그대로', () {
      for (var lap = 1; lap <= 3; lap++) {
        for (var seed = 0; seed < 10; seed++) {
          final s = cardsAt(lap, seed, 4);
          s.hop(s.isRight(0) ? 1 : 0);
          while (s.isPlaying) {
            s.tick(1 / 60);
          }
          final was = (s.time, s.row, s.side, s.viewRow, s.stood, s.progress);
          s
            ..after = 0.7
            ..hop(0)
            ..tick(0.1);
          expect((s.time, s.row, s.side, s.viewRow, s.stood, s.progress), was);
          expect(s.takeCues().where((c) => c == StageCue.danger).length, 2);
          saw('규칙: 잡힌 뒤에는 그대로');
        }
      }
    });
  });

  group('② 지뢰 찾기: 서 있을 때의 그림', () {
    for (var lap = 1; lap <= 3; lap++) {
      testWidgets('$lap바퀴: 일곱 줄 × 다섯 칸', (t) async {
        await t.runAsync(() async {
          final rows = standing(lap, 0, 0).rows;
          for (final row in [
            -1,
            0,
            1,
            rows ~/ 2,
            rows - 3,
            rows - 2,
            rows - 1,
          ]) {
            for (var lane = 0; lane < 5; lane++) {
              final s = standing(lap, row, lane);
              final where = '$lap바퀴 $row줄 $lane칸';
              final g = await shootStage(s, name: 'mines_${lap}_${row}_$lane');
              expect(g.at(196, 645), _night, reason: '$where 주인공');
              saw('지뢰: 주인공이 보인다');
              // 내 칸의 테두리 네 변(실제 바닥 좌표로).
              for (final (l, dz) in [
                (lane - 0.45, 0.7),
                (lane + 0.45, 0.7),
                (lane - 0.3, 0.05),
                (lane + 0.3, 0.05),
              ]) {
                final z = s.depthOf(row + dz);
                expect(
                  g.at(s.screenX(l, z), s.screenY(z)),
                  _ink,
                  reason: '$where 테두리 $l $dz',
                );
                saw('지뢰: 내 칸 테두리');
              }
              // 갈 수 있는 칸만 희다. 마지막 줄(문)까지.
              final z = s.depthOf(row + 1.15);
              for (var l = 0; l < 5; l++) {
                final x = s.screenX(l - 0.3, z);
                if (x < 1 || x > worldW - 2) continue;
                final c = g.at(x, s.screenY(z));
                expect(
                  c == _white,
                  (l - lane).abs() <= 1,
                  reason: '$where 앞줄 $l칸 ${c.toRadixString(16)}',
                );
                saw('지뢰: 흰 칸 = 갈 수 있는 칸');
              }
              // 길의 양 끝은 굵은 선.
              for (final edge in [-0.5, 4.5]) {
                final z = s.depthOf(row + 1.9);
                final x = s.screenX(edge, z);
                if (x < 2 || x > worldW - 3) continue;
                expect(
                  [
                    for (final dx in [-1, 0, 1])
                      g.at(x + dx, s.screenY(z)) & 255,
                  ].reduce(min),
                  lessThan(0x40),
                  reason: '$where 끝 $edge',
                );
                saw('지뢰: 길의 끝');
              }
            }
          }
        });
      });
    }

    test('누른 자리 = 그려진 칸: 네 줄 × 다섯 칸 × 칸마다 아홉 자리', () {
      for (final row in [-1, 5, 10, 11]) {
        for (var lane = 0; lane < 5; lane++) {
          for (var l = 0; l < 5; l++) {
            for (final dl in [-0.44, 0.0, 0.44]) {
              for (final dz in [0.06, 0.5, 0.94]) {
                final s = standing(1, row, lane);
                final z = s.depthOf(row + 1 + dz);
                final x = s.screenX(l + dl, z), y = s.screenY(z);
                if (x < 0 || x > worldW) continue;
                s
                  ..pointerDown(x, y)
                  ..tap(x, y);
                final can = (l - lane).abs() <= 1;
                expect(
                  (s.row, s.lane),
                  can ? (row + 1, l) : (row, lane),
                  reason: '$row줄 $lane칸에서 $l칸($dl, $dz)',
                );
                saw('지뢰: 누른 칸 = 밟은 칸');
              }
            }
          }
        }
      }
    });

    test('탐지기는 손가락을 댄 곳에: 다섯 칸 × 가로 14자리', () {
      for (var lane = 0; lane < 5; lane++) {
        for (var x = 8.0; x < worldW; x += 29) {
          final s = standing(1, 3, lane)..pointerMove(x, 600, 0, 0);
          final raw = lane + (x - worldW / 2) * 3.6 / 300;
          if (raw < 0 || raw > 4) {
            expect(s.detector, raw < 0 ? 0 : 4);
          } else {
            expect(s.screenX(s.detector, 3.6), closeTo(x, 1e-6));
          }
          saw('지뢰: 탐지기 자리');
        }
      }
    });

    test('칸 가운데를 짚으면 어느 깊이를 짚어도 그 칸을 확인한다', () {
      for (var lane = 0; lane < 5; lane++) {
        for (var l = max(0, lane - 1); l <= min(4, lane + 1); l++) {
          for (final dz in [0.1, 0.3, 0.5, 0.7, 0.9]) {
            final s = standing(1, 3, lane);
            final z = s.depthOf(4 + dz);
            s.pointerDown(s.screenX(l.toDouble(), z), s.screenY(z));
            for (var i = 0; i < 20; i++) {
              s.tick(1 / 60);
            }
            expect(s.scanned, {(4, l)}, reason: '$lane→$l 깊이 $dz');
            saw('지뢰: 짚은 칸을 확인');
          }
        }
      }
    });

    testWidgets('확인한 지뢰는 붉은 테두리, 안전한 칸은 그대로 먹색 테두리', (t) async {
      await t.runAsync(() async {
        for (var lane = 0; lane < 5; lane++) {
          for (var l = max(0, lane - 1); l <= min(4, lane + 1); l++) {
            for (final mine in [true, false]) {
              final s = standing(1, 4, lane)
                ..mines[5][l] = mine
                ..scanned.add((5, l))
                ..detector = (l == lane ? (lane + 2) % 5 : lane).toDouble();
              final g = await shootStage(
                s,
                name: lane == 2 ? 'mines_scan_${l}_$mine' : null,
              );
              final z = s.depthOf(5.05);
              final c = g.at(s.screenX(l - 0.38, z), s.screenY(z));
              final r = c >> 16, b = c & 255;
              expect(
                r - b > 60,
                mine,
                reason: '$lane $l ${c.toRadixString(16)}',
              );
              saw('지뢰: 확인한 칸의 테두리 색');
            }
          }
        }
      });
    });
  });

  group('③ 지뢰 찾기: 움직이는 동안', () {
    testWidgets('걷는 내내(처음~문 앞 줄) 주인공이 보인다', (t) async {
      await t.runAsync(() async {
        for (var lap = 1; lap <= 3; lap++) {
          for (final row in [-1, 3, standing(lap, 0, 0).rows - 2]) {
            for (final (from, to) in [(2, 1), (2, 2), (2, 3), (0, 1), (4, 4)]) {
              final s = standing(lap, row, from)..walkTo(to);
              var i = 0;
              while (s.stepping) {
                s.tick(1 / 60);
                if (i++ % 2 == 1) continue;
                final g = await shootStage(
                  s,
                  name: lap == 1 && row == 3 && from == 2 && to == 3
                      ? 'mines_walk_$i'
                      : null,
                );
                expect(
                  g.at(196, 630),
                  _night,
                  reason: '$lap $row $from→$to $i',
                );
                saw('지뢰: 걷는 중 주인공');
              }
              expect((s.row, s.lane), (row + 1, to));
            }
          }
        }
      });
    });

    test('걷는 중에 그려진 흰 칸을 누르면 0.08초 뒤부터 받고, 그 칸으로 간다', () {
      var all = 0, ignored = 0, other = 0;
      for (final (from, to) in [(2, 1), (2, 2), (2, 3), (1, 2), (3, 2)]) {
        for (var frame = 1; frame <= 10; frame++) {
          for (var l = max(0, to - 1); l <= min(4, to + 1); l++) {
            for (final dl in [-0.4, -0.2, 0.0, 0.2, 0.4]) {
              for (final dz in [0.1, 0.5, 0.9]) {
                final s = standing(1, 4, from)..walkTo(to);
                for (var i = 0; i < frame; i++) {
                  s.tick(1 / 60);
                }
                if (!s.stepping) continue;
                final early = s.row - s.viewRow >= 0.6;
                final z = s.depthOf(6 + dz);
                final x = s.screenX(l + dl, z), y = s.screenY(z);
                if (x < 0 || x > worldW) continue;
                s.tap(x, y);
                for (var i = 0; i < 30; i++) {
                  s.tick(1 / 60);
                }
                all++;
                expect(s.row == 5, early, reason: '$from→$to $frame');
                // 한 칸 안의 열다섯 자리를 묶어 하나로 센다.
                if (dl == 0 && dz == 0.5) saw('지뢰: 걷는 중 흰 칸 누르기');
                if (s.row == 5) {
                  ignored++;
                } else if (s.lane != l) {
                  other++;
                }
              }
            }
          }
        }
      }
      // ignore: avoid_print
      print('흰 칸 누름 $all, 무시 $ignored, 다른 칸으로 $other');
      // 멀어서 원근이 조금 어긋나는 칸 가장자리만 옆 칸으로 간다(전과 같은 계산).
      expect(other / (all - ignored), lessThan(0.01));
    });

    testWidgets('걷는 지뢰: 옮겨 가는 자리에 보이고, 다 갈 때까지 흰 칸이다', (t) async {
      await t.runAsync(() async {
        for (var lane = 0; lane < 5; lane++) {
          for (final (from, to) in [(0, 1), (1, 2), (3, 2), (4, 3), (2, 1)]) {
            if ((from - lane).abs() > 2) continue;
            for (final at in [0.1, 0.5, 0.9]) {
              final s = standing(3, 4, lane)..mines[5][to] = true;
              s
                ..detector = ((lane + 2) % 5).toDouble()
                ..walking = (WalkingMine(5, from, to)..t = at);
              final g = await shootStage(
                s,
                name: lane == 2 ? 'mines_walking_${from}_$at' : null,
              );
              final z = s.depthOf(5.5);
              final x = s.screenX(from + (to - from) * at, z);
              if (x < 20 || x > worldW - 20) continue;
              // 몸 아래 붉은 그림자.
              final c = g.at(x - 14, s.screenY(z) + 4);
              expect(
                (c >> 16) - (c & 255),
                greaterThan(20),
                reason: '$lane $from $at',
              );
              saw('지뢰: 걷는 지뢰의 자리');
              if (!s.canStep(to)) continue;
              final e = s.depthOf(5.05);
              final edge = g.at(s.screenX(to - 0.42, e), s.screenY(e));
              expect((edge >> 16) - (edge & 255), lessThan(60));
              s
                ..time = graceSeconds + 1
                ..walkTo(to);
              expect(s.isPlaying, isTrue);
              saw('지뢰: 걷는 지뢰는 터지지 않는다');
            }
          }
        }
      });
    });

    test('어떤 순간에도 그릴 수 있다: 아무렇게나 논 90판', () {
      for (var lap = 1; lap <= 3; lap++) {
        for (var seed = 0; seed < 30; seed++) {
          final s = MinesStage(lap: lap, random: Random(seed));
          final r = Random(seed);
          var walked = 0;
          for (var i = 0; i < 1500 && s.isPlaying; i++) {
            if (r.nextInt(8) == 0) {
              final can = [
                for (var l = 0; l < 5; l++)
                  if (s.canStep(l) &&
                      (!s.isMine(s.row + 1, l) || r.nextInt(150) == 0))
                    l,
              ];
              if (can.isNotEmpty) s.walkTo(can[r.nextInt(can.length)]);
            }
            if (r.nextInt(5) == 0) {
              s.pointerMove(r.nextDouble() * 1200 - 400, 600, 0, 0);
            }
            s.tick(0.001 + r.nextDouble() * 0.05);
            if (s.walking != null) walked++;
            if (i % 25 != 0 && s.isPlaying) continue;
            for (final view in [
              _view,
              const Rect.fromLTRB(-500, 40, 900, 1200),
            ]) {
              final p = Probe();
              paintMines(FinaleDraw(p, view), s);
              expect(p.bad, isEmpty, reason: '$lap $seed $i');
              expect(p.calls, greaterThan(20));
            }
          }
          saw('지뢰: 이상한 수 없음(판)');
          if (walked > 0) saw('지뢰: 걷는 지뢰가 있던 판');
        }
      }
    });
  });

  group('④ 화면 크기 × 단계', () {
    for (final MapEntry(key: name, value: size) in _sizes.entries) {
      testWidgets('$name: 놀이·문·잡힘·흔들림', (t) async {
        await t.runAsync(() async {
          final fit = WorldFit.of(size, 82);
          Offset px(double x, double y) =>
              Offset(fit.dx + x * fit.scale, fit.dy + y * fit.scale);
          final slug = '${size.width.round()}x${size.height.round()}';
          for (var lap = 1; lap <= 3; lap++) {
            final s = standing(lap, 4, 1);
            final scene = sceneOf(s, FinalePhase.play);
            var g = await shoot(
              (c) => paintScene(c, scene, size),
              size: size,
              name: 'page_${slug}_$lap',
            );
            final hero = px(196.5, 645);
            expect(g.at(hero.dx, hero.dy), _night, reason: '$lap 주인공');
            // 신호 상자도 화면 안에 다 들어온다.
            final box = px(135, 829);
            expect(box.dy, lessThan(size.height));
            expect(g.at(box.dx, box.dy), _night, reason: '$lap 상자');
            saw('화면 크기: 주인공·상자', 2);
            // 흔들려도 주인공이 그만큼만 옮겨 가고 가장자리가 비지 않는다.
            scene.kick
              ..push(5, 9)
              ..advance(0.03);
            g = await shoot((c) => paintScene(c, scene, size), size: size);
            final moved = px(196.5 + scene.kick.x, 645 + scene.kick.y);
            expect(g.at(moved.dx, moved.dy), _night, reason: '$lap 흔들림');
            for (final (x, y) in [
              (1.0, 1.0),
              (size.width - 2, 1.0),
              (1.0, size.height - 2),
              (size.width - 2, size.height - 2),
            ]) {
              expect(
                g.bytes.getUint8((y.round() * g.w + x.round()) * 4 + 3),
                255,
              );
              saw('화면 크기: 흔들려도 가득 참');
            }
            saw('화면 크기: 흔들린 주인공');
            scene.kick.stop();
            // 문을 지나는 그림(들어오는 쪽)과 잡힌 그림.
            for (final still in [true, false]) {
              for (var i = 0; i <= 10; i++) {
                scene
                  ..phase = FinalePhase.door
                  ..from = standing(lap, 11, 2)
                  ..still = still
                  ..t = i / 10;
                final p = Probe();
                paintScene(p, scene, size);
                expect(p.bad, isEmpty);
                saw('화면 크기: 문 지나는 그림');
              }
            }
            s.time = graceSeconds + 1;
            s.fail();
            scene
              ..phase = FinalePhase.failed
              ..t = 1;
            g = await shoot(
              (c) => paintScene(c, scene, size),
              size: size,
              name: 'failed_${slug}_$lap',
            );
            final low = px(196.5, 645 + 262 - 600);
            expect(g.at(low.dx, low.dy), _night, reason: '$lap 잡힌 주인공');
            saw('화면 크기: 잡힌 주인공');
          }
        });
      });

      testWidgets('$name: 진짜 화면에서 누른 칸으로 걷는다', (t) async {
        for (final d in [-1, 0, 1]) {
          for (final dz in [0.15, 0.85]) {
            await fi.openFinale(
              t,
              values: {'save.finale': fi.saveAt(1, StageId.mines)},
              size: size,
            );
            final s = fi.pageOf(t).stage as MinesStage;
            for (final r in s.mines) {
              r.fillRange(0, 5, false);
            }
            final board = t.getRect(find.byKey(const ValueKey('finale-board')));
            final fit = WorldFit.of(
              board.size,
              FinaleHeader.heightOf(TextScaler.noScaling),
            );
            final z = s.depthOf(dz);
            final x = s.screenX(2.0 + d, z), y = s.screenY(z);
            await t.tapAt(
              board.topLeft +
                  Offset(fit.dx + x * fit.scale, fit.dy + y * fit.scale),
            );
            await fi.frames(t, 20);
            expect((s.row, s.lane), (0, 2 + d), reason: '$name $d $dz');
            saw('진짜 화면: 누른 칸으로');
            await unmount(t);
          }
        }
      });
    }
  });

  group('⑤ 솔리테어: 떨어지는 카드', () {
    test('떠난 카드는 사라지기 전에 늘 화면 밖에 있다(빨리 뛰기~늦게 뛰기)', () {
      for (var lap = 1; lap <= 3; lap++) {
        for (final wait in [0.0, 0.08, 0.3, 0.7]) {
          for (var seed = 0; seed < 3; seed++) {
            final s = CardsStage(lap: lap, random: Random(seed));
            final gone = <(int, int)>{};
            final last = <(int, int), double>{};
            for (var i = 0; i < 3000 && s.row < 16; i++) {
              if (!s.hopping && s.stood >= wait) s.hop(s.isRight(0) ? 0 : 1);
              s.tick(1 / 60);
              for (var r = max(0, s.row - 3); r <= s.row; r++) {
                for (var side = 0; side < 2; side++) {
                  if (s.fallenFor(r, side) == null ||
                      gone.contains((r, side))) {
                    continue;
                  }
                  final y = cardEdge(s, r, side);
                  if (drawn(s, r, side)) {
                    // 아래로만 간다(되돌아오거나 멈추지 않는다).
                    expect(y, greaterThan(last[(r, side)] ?? 0));
                    last[(r, side)] = y;
                    continue;
                  }
                  gone.add((r, side));
                  // 사라진 장면에서 있었을 자리가 이미 화면 밖이다.
                  expect(
                    y,
                    greaterThan(worldH),
                    reason: '$lap바퀴 $wait초 $seed $r줄',
                  );
                  // 위쪽 길의 카드는 적어도 위 막대 막(146) 안에서 사라진다.
                  if (lap == 3) {
                    expect(cardEdge(s, r, side, mirror: true), lessThan(125));
                    saw('카드: 위 길도 막대 뒤에서 사라진다');
                  }
                  saw('카드: 화면 밖에서 사라진다');
                }
              }
            }
          }
        }
      }
    });

    testWidgets('잡힌 뒤: 떨어지다가 화면이 비고, 멈춘 뒤에는 남은 것이 없다', (t) async {
      await t.runAsync(() async {
        for (var lap = 1; lap <= 3; lap++) {
          for (final wrong in [true, false]) {
            for (var seed = 0; seed < 5; seed++) {
              final s = cardsAt(lap, seed, 3 + seed);
              if (wrong) s.hop(s.isRight(0) ? 1 : 0);
              while (s.isPlaying) {
                s.tick(1 / 60);
              }
              final scene = sceneOf(s, FinalePhase.failed, 1);
              Future<Shot> at(double after, [String? name]) {
                s.after = after;
                return shoot(
                  (c) => paintScene(c, scene, const Size(393, 852)),
                  name: seed == 0 ? name : null,
                );
              }

              final tag = 'cards_${lap}_${wrong ? 'wrong' : 'late'}';
              final a = await at(0, '${tag}_0');
              final b = await at(0.25, '${tag}_25');
              final end = await at(1.1, '${tag}_110');
              final far = await at(30);
              expect(a.same(b), isFalse, reason: '$tag 움직인다');
              expect(end.same(far), isTrue, reason: '$tag 남은 것이 없다');
              expect(s.settling, isFalse);
              saw('카드: 잡힌 뒤 움직임·빈 화면', 2);
            }
          }
        }
      });
    });

    test('연습 시간에 틀리면: 밟던 카드는 붙고, 틀린 카드만 없다. 다시 맞게 뛴다', () {
      for (var lap = 1; lap <= 3; lap++) {
        for (var seed = 0; seed < 25; seed++) {
          final s = CardsStage(lap: lap, random: Random(seed));
          final r = Random(seed);
          for (var n = r.nextInt(4); n > 0; n--) {
            s.hop(s.isRight(0) ? 0 : 1);
            while (s.hopping) {
              s.tick(1 / 60);
            }
          }
          final row = s.row, side = s.side, good = s.isRight(0) ? 0 : 1;
          // 두 번 이어서 틀려도 같다.
          for (var k = 0; k < 2; k++) {
            s.hop(1 - good);
            for (var i = 0; i < 40; i++) {
              s.tick(1 / 60);
            }
            expect((s.row, s.side, s.slipAt), (row, side, null));
            expect(s.fallenFor(row, side), isNull);
            expect(s.fallenFor(row + 1, 1 - good), isNotNull);
            expect(s.fallenFor(row + 1, good), isNull);
            expect(drawn(s, row + 1, 1 - good), k == 1 ? isFalse : anything);
            saw('카드: 연습 때 돌아오기');
          }
          s.hop(good);
          for (var i = 0; i < 15; i++) {
            s.tick(1 / 60);
          }
          expect((s.row, s.side), (row + 1, good));
          expect(s.fallenFor(row, side), greaterThan(0));
          expect(s.fallenFor(row + 1, good), isNull);
          saw('카드: 돌아온 뒤 다시 뛰기');
        }
      }
    });

    test('어떤 순간에도 그릴 수 있다', () {
      for (var lap = 1; lap <= 3; lap++) {
        for (var seed = 0; seed < 25; seed++) {
          final s = CardsStage(lap: lap, random: Random(seed));
          final r = Random(seed);
          for (var i = 0; i < 1500 && s.isPlaying; i++) {
            if (r.nextInt(14) == 0) {
              final good = s.isRight(0) ? 0 : 1;
              s.hop(r.nextInt(25) == 0 ? 1 - good : good);
            }
            s.tick(0.001 + r.nextDouble() * 0.05);
            if (!s.isPlaying) s.after = r.nextDouble() * 2;
            if (i % 30 != 0 && s.isPlaying) continue;
            final p = Probe();
            paintCards(
              FinaleDraw(p, const Rect.fromLTRB(-300, -200, 700, 1400)),
              s,
            );
            expect(p.bad, isEmpty, reason: '$lap $seed $i');
          }
          saw('카드: 이상한 수 없음(판)');
        }
      }
    });
  });

  group('⑥ 솔리테어: 잡힌 화면', () {
    for (var lap = 1; lap <= 3; lap++) {
      for (final wrong in [true, false]) {
        for (final still in [false, true]) {
          final tag = '$lap바퀴 ${wrong ? '틀림' : '늦음'} 줄이기 $still';
          testWidgets('$tag: 다 떨어지면 꼭 멈춘다', (t) async {
            if (still) m8.reduceMotion(t);
            final (p, saved) = await caught(t, lap, wrong: wrong);
            final json = saved['save.finale'];
            final builds = p.buildCount;
            var ms = 0;
            while (t.binding.transientCallbackCount > 0 && ms < 5000) {
              await t.pump(const Duration(milliseconds: 16));
              ms += 16;
            }
            expect(ms, inInclusiveRange(680, 1120), reason: tag);
            expect(p.stage.settling, isFalse);
            expect(p.scene.kick.moving, isFalse);
            // 프레임마다 화면을 다시 만들지 않는다.
            expect(p.buildCount - builds, lessThanOrEqualTo(2));
            expect(p.clock.isRunning, isFalse);
            expect(saved['save.finale'], json);
            saw('잡힌 화면: 멈춤·다시 만들기·시계·저장', 4);
            await unmount(t);
          });

          testWidgets('$tag: 떨어지는 도중 다시 하기', (t) async {
            if (still) m8.reduceMotion(t);
            for (final wait in [1090, 1300]) {
              final (p, _) = await caught(t, lap, wrong: wrong);
              final old = p.stage;
              // 떨어지는 동안에는 단추가 없고, 올라온 뒤 0.45초 안에는
              // 눌러도 아무 일이 없다.
              await t.pump(const Duration(milliseconds: 200));
              final retry = find.byKey(const ValueKey('finale-retry'));
              expect(retry, findsNothing);
              var waited = 200;
              while (retry.evaluate().isEmpty) {
                await t.pump(const Duration(milliseconds: 16));
                waited += 16;
              }
              await t.pump(const Duration(milliseconds: 100));
              waited += 100;
              await t.tap(retry, warnIfMissed: false);
              expect(p.phase, FinalePhase.failed);
              await m8.flow(t, wait - waited);
              await t.tap(find.byKey(const ValueKey('finale-retry')));
              await t.pump(const Duration(milliseconds: 16));
              expect(p.phase, FinalePhase.play);
              expect(identical(p.stage, old), isFalse);
              expect(p.stage.after, 0);
              await fi.frames(t, 60);
              expect(p.stage.isPlaying, isTrue);
              expect(p.stage.after, 0);
              expect(p.stage.time, greaterThan(0.8));
              saw('잡힌 화면: 다시 하기');
              await unmount(t);
            }
          });

          testWidgets('$tag: 떨어지는 도중 나가기·앱 가림', (t) async {
            if (still) m8.reduceMotion(t);
            for (final wait in [480, 800]) {
              var (p, saved) = await caught(t, lap, wrong: wrong);
              await m8.flow(t, wait);
              await t.tap(find.byTooltip('뒤로'));
              await t.pumpAndSettle();
              expect(find.byType(FinalePage), findsNothing);
              expect(t.takeException(), isNull);
              expect(saved.containsKey('save.finale'), isTrue);
              await unmount(t);
              (p, saved) = await caught(t, lap, wrong: wrong);
              await m8.flow(t, wait);
              for (final a in [
                AppLifecycleState.inactive,
                AppLifecycleState.hidden,
                AppLifecycleState.paused,
              ]) {
                t.binding.handleAppLifecycleStateChanged(a);
              }
              await t.pump(const Duration(seconds: 3));
              for (final a in [
                AppLifecycleState.hidden,
                AppLifecycleState.inactive,
                AppLifecycleState.resumed,
              ]) {
                t.binding.handleAppLifecycleStateChanged(a);
              }
              await m8.flow(t, 1500);
              expect(t.binding.transientCallbackCount, 0);
              expect(p.phase, FinalePhase.failed);
              expect(p.stage.after, greaterThanOrEqualTo(0.7));
              await t.tap(find.byKey(const ValueKey('finale-retry')));
              await fi.frames(t, 30);
              expect(p.phase, FinalePhase.play);
              expect(p.stage.isPlaying, isTrue);
              saw('잡힌 화면: 나가기·앱 가림', 2);
              await unmount(t);
            }
          });
        }
      }
    }

    testWidgets('떨어지는 도중 동작 줄이기를 켜거나 끈다', (t) async {
      for (final on in [true, false]) {
        m8.reduceMotion(t, on: !on);
        final (p, _) = await caught(t, 1, wrong: true);
        await m8.flow(t, 300);
        m8.reduceMotion(t, on: on);
        await m8.flow(t, 2000);
        expect(p.scene.still, on);
        expect(t.binding.transientCallbackCount, 0);
        saw('잡힌 화면: 줄이기 바꾸기');
        await unmount(t);
      }
    });

    testWidgets('놀다가 멈췄다 와도 떨어지던 카드가 이어서 떨어진다', (t) async {
      for (var lap = 1; lap <= 3; lap++) {
        await fi.openFinale(
          t,
          values: {'save.finale': fi.saveAt(lap, StageId.cards)},
        );
        final p = fi.pageOf(t);
        final s = p.stage as CardsStage;
        final side = s.side;
        s.hop(s.isRight(0) ? 0 : 1);
        await fi.frames(t, 3);
        final pause = t.state<GameScaffoldState>(find.byType(GameScaffold));
        unawaited(pause.openPause());
        await t.pumpAndSettle();
        final at = s.fallenFor(0, side)!;
        await t.pump(const Duration(seconds: 2));
        expect(s.fallenFor(0, side), at);
        await t.tap(find.text('계속하기'));
        await fi.frames(t, 10);
        await fi.frames(t, 6);
        expect(s.isPlaying, isTrue);
        expect(s.fallenFor(0, side), greaterThan(at));
        saw('일시정지: 멈춘 동안 그대로, 그 뒤 이어서');
        await unmount(t);
      }
    });

    testWidgets('다른 스테이지는 전처럼 0.45초 뒤 멈춘다', (t) async {
      for (final id in StageId.values) {
        if (id == StageId.cards) continue;
        await fi.openFinale(t, values: {'save.finale': fi.saveAt(1, id)});
        final p = fi.pageOf(t);
        p.stage.time = graceSeconds + 1;
        expect(p.stage.fail(), isTrue);
        await t.pump(const Duration(milliseconds: 16));
        await m8.flow(t, 480);
        expect(p.stage.settling, isFalse);
        expect(p.scene.t, 1);
        final after = p.stage.after;
        await m8.flow(t, 320);
        expect(p.stage.after, after, reason: id.name);
        expect(t.binding.transientCallbackCount, 0, reason: id.name);
        saw('다른 스테이지: 바로 멈춤');
        await unmount(t);
      }
    });
  });

  group('검정에서 찾은 문제', () {
    testWidgets('A. 지뢰 찾기: 문으로 들어가는 마지막 걸음에도 주인공이 보인다', (t) async {
      await t.runAsync(() async {
        final s = standing(1, 11, 2)..walkTo(2);
        final missing = <String>[];
        for (var i = 0; s.isPlaying && i < 60; i++) {
          s.tick(1 / 60);
          final g = await shootStage(s, name: 'A_last_step_$i');
          if (g.at(196, 630) != _night) missing.add('$i');
        }
        expect(s.status, StageStatus.cleared);
        final scene = sceneOf(standing(1, -1, 2), FinalePhase.door, 0.02)
          ..from = s;
        final g = await shoot(
          (c) => paintScene(c, scene, const Size(393, 852)),
          name: 'A_door',
        );
        if (g.at(196, 630) != _night) missing.add('문');
        expect(missing, isEmpty, reason: '주인공이 없는 장면');
      });
    });

    testWidgets('B. 지뢰 찾기: 지뢰를 밟아 잡히면 주인공이 표시된 칸 위에 있다', (t) async {
      await t.runAsync(() async {
        final wrong = <String>[];
        for (final to in [1, 2, 3]) {
          final s = standing(1, 4, 2)..time = graceSeconds + 1;
          s.mines[5][to] = true;
          s.walkTo(to);
          expect(s.status, StageStatus.failed);
          await shoot(
            (c) => paintScene(
              c,
              sceneOf(s, FinalePhase.failed, 1),
              const Size(393, 852),
            ),
            name: 'B_mine_$to',
          );
          // 그림에서 주인공 몸을 찾아, 발이 놓인 바닥 칸을 센다.
          final shot = await shootStage(s);
          var left = worldW, right = 0.0, foot = 0.0;
          for (var y = 480.0; y < 760; y++) {
            for (var x = 0.0; x < worldW - 1; x++) {
              // 가로로 여섯 점이 모두 몸 색이면 몸이다(파편은 흐리다).
              if (![for (var k = 0; k < 6; k++) shot.at(min(x + k, 392), y)]
                  .every((c) => c == _night)) {
                continue;
              }
              left = min(left, x);
              right = max(right, x + 5);
              foot = y;
            }
          }
          // 다리 길이는 몸의 0.42배.
          foot += (right - left) * 0.42;
          final (l, r) = floorAt(s, (left + right) / 2, foot);
          if ((l.round(), r.floor()) != (s.lane, s.row)) {
            wrong.add(
              '표시 ${s.row}줄 ${s.lane}칸, 주인공 ${r.floor()}줄 ${l.round()}칸',
            );
          }
        }
        expect(wrong, isEmpty);
      });
    });

    testWidgets('C. 떨어지는 도중 다시 하면 첫 장면이 0.1초 건너뛰지 않는다', (t) async {
      final firsts = <int, double>{};
      for (final wait in [760, 800, 1000, 1400]) {
        final (p, _) = await caught(t, 1, wrong: true);
        await m8.flow(t, wait);
        await t.tap(find.byKey(const ValueKey('finale-retry')));
        await t.pump(const Duration(milliseconds: 16));
        await t.pump(const Duration(milliseconds: 16));
        firsts[wait] = p.stage.time;
        await unmount(t);
      }
      // ignore: avoid_print
      print('C: 다시 한 뒤 두 장면째의 시간 $firsts');
      for (final e in firsts.entries) {
        expect(e.value, lessThan(0.05), reason: '${e.key}ms 뒤 다시 하기');
      }
    });
  });

  test('센 확인은 3,000가지가 넘는다', () {
    final total = views.values.fold(0, (a, b) => a + b);
    // ignore: avoid_print
    print(
      'M9 확인 수: $total\n'
      '${views.entries.map((e) => '  ${e.key}: ${e.value}').join('\n')}',
    );
    expect(total, greaterThanOrEqualTo(3000));
  });
}
