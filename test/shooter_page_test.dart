import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/src/core/game_id.dart';
import 'package:game/src/core/storage.dart';
import 'package:game/src/games/registry.dart';
import 'package:game/src/games/shooter/shooter_engine.dart';
import 'package:game/src/games/shooter/shooter_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

List<GameInfo> shooterGames({int seed = 1}) {
  final base = findGame(gameRegistry, GameId.shooter)!;
  return [
    GameInfo(
      id: GameId.shooter,
      enabled: true,
      name: base.name,
      tagline: base.tagline,
      rules: base.rules,
      homeSummary: base.homeSummary,
      recordSummary: base.recordSummary,
      buildPage: (launch) => ShooterPage(launch: launch, random: Random(seed)),
    ),
  ];
}

Future<void> frames(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

ShooterPageState page(WidgetTester tester) =>
    tester.state<ShooterPageState>(find.byType(ShooterPage));

final _area = find.byKey(const ValueKey('shooter-area'));
final _bomb = find.byKey(const ValueKey('shooter-bomb'));
final _sky = find.byKey(const ValueKey('shooter-sky'));

Future<MemoryStorage> open(
  WidgetTester tester, {
  MemoryStorage? storage,
  Locale locale = const Locale('ko'),
  double textScale = 1,
}) async {
  final s = storage ?? MemoryStorage();
  await pumpGameApp(
    tester,
    storage: s,
    games: shooterGames(),
    locale: locale,
    textScale: textScale,
  );
  await tapHomeStart(tester, GameId.shooter, settle: false);
  await frames(tester, 500);
  return s;
}

/// 다음 프레임에 맞게 총알을 올려 둔다.
void aimAtMe(ShooterEngine e) => e.bullets.add(FoeBullet(e.x, e.y - 3, 0, 60));

Map<String, Object?>? saved(MemoryStorage s) {
  final raw = s.values['save.shooter'];
  return raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
}

void main() {
  testWidgets('시작하면 저장되고, 위아래 글자가 Figma와 같다', (tester) async {
    final s = await open(tester);
    expect(find.text('비행기 슈팅'), findsOneWidget);
    expect(find.text('단계 1'), findsOneWidget);
    expect(find.text('남은 비행기'), findsOneWidget);
    expect(find.text('폭탄 2'), findsOneWidget);
    expect(find.text('화면을 밀면 움직여요'), findsOneWidget);
    expect(saved(s), isNotNull);
    // Figma 41: 판 16,136, 361×560. 폭탄 동그라미 오른쪽 끝 377.
    final sky = tester.getRect(_sky);
    expect(sky.left, closeTo(16, 1));
    expect(sky.width, closeTo(361, 1));
    expect(sky.height, closeTo(560, 2));
    expect(tester.getRect(_bomb).right, closeTo(387, 1));
    // 짧은 점수도 오른쪽 끝이 판 끝에 맞는다.
    expect(
      tester.getRect(find.byKey(const ValueKey('shooter-score'))).right,
      closeTo(sky.right, 1),
    );
    await unmount(tester);
  });

  testWidgets('판을 밀어도, 판 아래를 밀어도 그만큼 움직인다', (tester) async {
    await open(tester);
    final e = page(tester).engine;
    for (final at in [
      tester.getCenter(_sky),
      tester.getBottomLeft(_area) + const Offset(60, -20),
    ]) {
      final x = e.x, y = e.y;
      final g = await tester.startGesture(at);
      await g.moveBy(const Offset(30, -20));
      expect(e.x, closeTo(x + 36, 0.5));
      expect(e.y, closeTo(y - 24, 0.5));
      await g.up();
    }
    await unmount(tester);
  });

  testWidgets('첫 손가락이 운전하고, 떼면 남은 손가락이 순간이동 없이 이어받는다', (tester) async {
    await open(tester);
    final e = page(tester).engine;
    final at = tester.getCenter(_sky);
    final a = await tester.startGesture(at, pointer: 11);
    final b = await tester.startGesture(at + const Offset(50, 50), pointer: 12);
    final x = e.x;
    await b.moveBy(const Offset(40, 0));
    expect(e.x, x);
    await a.up();
    expect(e.x, x);
    await b.moveBy(const Offset(-10, 0));
    expect(e.x, closeTo(x - 12, 0.5));
    await b.up();
    await unmount(tester);
  });

  testWidgets('운전하면서 다른 손가락으로 폭탄. 폭탄 손가락은 운전하지 않는다', (tester) async {
    await open(tester);
    final e = page(tester).engine;
    e.bullets.add(FoeBullet(20, 20, 0, 30));
    final drive = await tester.startGesture(
      tester.getCenter(_sky),
      pointer: 21,
    );
    final thumb = await tester.startGesture(
      tester.getTopLeft(_bomb) + const Offset(40, 30),
      pointer: 22,
    );
    expect(e.bombs, 1);
    expect(e.bullets, isEmpty);
    await tester.pump();
    expect(find.text('폭탄 1'), findsOneWidget);
    await drive.up();
    final x = e.x;
    await thumb.moveBy(const Offset(-60, 0));
    expect(e.x, x);
    await thumb.up();
    await unmount(tester);
  });

  testWidgets('화면 읽기의 누르기 동작으로도 폭탄을 한 번에 하나씩 쓴다', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    final e = page(tester).engine;
    for (final left in [1, 0]) {
      e.bullets.add(FoeBullet(20, 20, 0, 30));
      tester.semantics.tap(find.semantics.byLabel('폭탄 ${left + 1}'));
      await tester.pump(const Duration(milliseconds: 16));
      expect([e.bombs, e.bullets.length], [left, 0]);
    }
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('폭탄이 없으면 버튼이 꺼진다', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    for (var i = 0; i < 4; i++) {
      await tester.tap(_bomb);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(page(tester).engine.bombs, 0);
    expect(find.text('폭탄 0'), findsOneWidget);
    final data = tester.getSemantics(_bomb).getSemanticsData();
    expect(data.label, '폭탄 0');
    expect(data.flagsCollection.isEnabled, ui.Tristate.isFalse);
    handle.dispose();
    await unmount(tester);
  });

  testWidgets('키보드: 화살표를 누르는 동안 움직이고 Space는 폭탄, P는 멈춤', (tester) async {
    await open(tester);
    final e = page(tester).engine;
    final x = e.x;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await frames(tester, 320);
    expect(e.x, greaterThan(x + 60));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    final x2 = e.x;
    await frames(tester, 200);
    expect(e.x, x2);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(e.bombs, 1);
    // 누른 채로 멈추면 닫은 뒤에 혼자 움직이지 않는다.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
    await tester.tap(find.text('계속하기'));
    await frames(tester, 600);
    expect(e.x, x2);
    await unmount(tester);
  });

  testWidgets('멈춤 시트가 열린 동안 시간이 흐르지 않는다', (tester) async {
    await open(tester);
    final e = page(tester).engine;
    final g = await tester.startGesture(tester.getCenter(_sky), pointer: 31);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    final before = jsonEncode(e.toJson());
    await tester.pump(const Duration(seconds: 5));
    await g.moveBy(const Offset(50, 0));
    await g.up();
    expect(jsonEncode(e.toJson()), before);
    await tester.tap(find.text('계속하기'));
    await frames(tester, 800);
    expect(jsonEncode(e.toJson()), isNot(before));
    await unmount(tester);
  });

  testWidgets('앱이 가려지면 멈추고 저장, 돌아오면 멈춤 시트', (tester) async {
    final s = await open(tester);
    final e = page(tester).engine..score = 777;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    final t = e.stageTime;
    await tester.pump(const Duration(seconds: 3));
    expect(e.stageTime, t);
    expect((saved(s)!['state']! as Map)['score'], 777);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('뒤로 → 이어 하기: 같은 판, 멈춤 시트부터, 잠깐 보호', (tester) async {
    final s = await open(tester);
    page(tester).engine
      ..score = 4321
      ..stage = 3
      ..planes = 2;
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect((saved(s)!['progress']! as Map)['value'], 4321);
    await tapHomeResume(tester, GameId.shooter);
    expect(find.text('잠시 멈췄어요'), findsOneWidget);
    final e = page(tester).engine;
    expect([e.score, e.stage, e.planes], [4321, 3, 2]);
    expect(e.safe, resumeSafe);
    await tester.tap(find.text('계속하기'));
    await frames(tester, 500);
    expect(find.text('단계 3'), findsOneWidget);
    expect(find.text('4,321'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('손상된 저장이면 새 판으로 시작한다', (tester) async {
    final s = MemoryStorage({
      'save.shooter': saveJson(
        'shooter',
        progress: {'kind': 'score', 'value': 5},
        state: {'x': 'nope'},
      ),
    });
    await open(tester, storage: s);
    expect(find.text('잠시 멈췄어요'), findsNothing);
    expect(page(tester).engine.planes, 3);
    expect((saved(s)!['state']! as Map)['planes'], 3);
    await unmount(tester);
  });

  testWidgets('끝: 저장이 지워지고 최고 점수가 남는다. 다시 하기 → 새 판', (tester) async {
    final s = await open(tester);
    page(tester).engine
      ..score = 18750
      ..stage = 4
      ..planes = 1;
    aimAtMe(page(tester).engine);
    await frames(tester, 32);
    expect(page(tester).isOver, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('게임이 끝났어요'), findsOneWidget);
    expect(find.text('최고 점수 18,750 · 단계 4'), findsOneWidget);
    expect(saved(s), isNull);
    expect(s.values['records.shooter'], contains('18750'));
    await tester.tap(find.text('다시 하기'));
    await frames(tester, 600);
    final e = page(tester).engine;
    expect([e.planes, e.stage, page(tester).isOver], [3, 1, false]);
    expect(e.stageTime, greaterThan(0.2));
    expect(saved(s), isNotNull);
    await unmount(tester);
  });

  testWidgets('끝난 순간 규칙·뒤로를 눌러도 결과 카드와 겹치지 않는다', (tester) async {
    await open(tester);
    page(tester).engine.planes = 1;
    aimAtMe(page(tester).engine);
    await frames(tester, 32);
    await tester.tap(find.byTooltip('규칙 보기'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('비행기 슈팅 규칙'), findsNothing);
    expect(find.text('게임이 끝났어요'), findsOneWidget);
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();
    expect(currentHomeGame(tester), GameId.shooter);
    expect(find.textContaining('이어서'), findsNothing);
  });

  testWidgets('저장이 느려 카드가 늦어도 끝난 판에서는 규칙이 열리지 않고, 다시 하기가 가려지지 않는다', (
    tester,
  ) async {
    await open(tester, storage: SlowStorage());
    page(tester).engine.planes = 1;
    aimAtMe(page(tester).engine);
    await frames(tester, 32);
    expect(page(tester).isOver, isTrue);
    expect(find.text('게임이 끝났어요'), findsNothing, reason: '아직 카드 전');
    await tester.tap(find.byTooltip('규칙 보기'));
    await tester.pumpAndSettle();
    expect(find.text('비행기 슈팅 규칙'), findsNothing);
    await tester.tap(find.text('다시 하기'));
    await frames(tester, 600);
    expect(find.text('비행기 슈팅 규칙'), findsNothing);
    expect(page(tester).engine.stageTime, greaterThan(0.2));
    await unmount(tester);
  });

  testWidgets('맞으면 남은 비행기가 줄고, 대장이 나오면 위에 보인다', (tester) async {
    await open(tester);
    final e = page(tester).engine;
    aimAtMe(e);
    await frames(tester, 48);
    expect(find.bySemanticsLabel('남은 비행기 2대'), findsOneWidget);
    e
      ..foes.clear()
      ..stageTime = waveSeconds;
    await frames(tester, 48);
    expect(find.text('단계 1 · 대장'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('매 프레임 화면을 다시 만들지 않는다', (tester) async {
    await open(tester);
    page(tester).engine.safe = 2;
    final before = page(tester).buildCount;
    await frames(tester, 1600);
    expect(page(tester).buildCount - before, lessThan(12));
    await unmount(tester);
  });

  for (final size in const [
    Size(320, 568),
    Size(360, 640),
    Size(393, 852),
    Size(430, 932),
    Size(800, 600),
    Size(1024, 1366),
  ]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('넘침 없음: $size ×$scale', (tester) async {
        for (final locale in const [Locale('ko'), Locale('en')]) {
          await pumpGameApp(
            tester,
            storage: MemoryStorage(),
            games: shooterGames(),
            locale: locale,
            textScale: scale,
          );
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          await tester.pumpAndSettle();
          await tapHomeStart(tester, GameId.shooter, settle: false);
          await frames(tester, 500);
          page(tester).engine
            ..score = maxShooterScore
            ..stage = 9999
            ..statsRevision += 1;
          await frames(tester, 32);
          expect(tester.takeException(), isNull);
          final sky = tester.getRect(_sky);
          expect(sky.width / sky.height, closeTo(skyW / skyH, 0.01));
          expect(sky.width, greaterThan(150));
          final bomb = tester.getRect(_bomb);
          expect(bomb.shortestSide, greaterThanOrEqualTo(44));
          expect(bomb.right, lessThanOrEqualTo(size.width));
          expect(bomb.bottom, lessThanOrEqualTo(size.height));
          expect(bomb.top, greaterThanOrEqualTo(sky.bottom));
          await unmount(tester);
        }
      });
    }
  }

  // SHOTS=폴더 를 주면 눈으로 볼 PNG를 만든다(평소에는 건너뛴다).
  final shots = Platform.environment['SHOTS'];
  if (shots != null) {
    testWidgets('그림 저장', (tester) async {
      final font = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
      await font.load();
      Future<void> snap(String name) async {
        final view = tester.binding.renderViews.first;
        final layer = view.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(
            const Rect.fromLTWH(0, 0, 393 * 3, 852 * 3),
            pixelRatio: 0.5,
          );
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$shots/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
        });
      }

      await pumpGameApp(
        tester,
        storage: MemoryStorage(),
        games: shooterGames(),
        locale: const Locale('en'),
      );
      await snap('home');
      await tapHomeStart(tester, GameId.shooter, settle: false);
      await frames(tester, 300);
      final e = page(tester).engine;
      Foe f(FoeKind k, double x, double y) =>
          Foe(k, x, y, hp: k.hp, maxHp: k.hp, homeX: x, stopY: y, fireIn: 4);
      e
        ..power = 2
        ..score = 8450
        ..stage = 2
        ..foes.addAll([
          f(FoeKind.small, 70, 60),
          f(FoeKind.small, 112, 92),
          f(FoeKind.gunner, 276, 96),
        ])
        ..items.add(PowerItem(300, 330))
        ..bullets.addAll([
          FoeBullet(276, 146, 0, 50),
          FoeBullet(246, 246, 0, 50),
        ])
        ..statsRevision += 1;
      await frames(tester, 300);
      await snap('play');
      e
        ..foes.clear()
        ..stageTime = waveSeconds;
      await frames(tester, 3600);
      await snap('boss');
      await unmount(tester);
    });
  }
}
