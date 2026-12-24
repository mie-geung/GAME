import 'dart:math';

import 'package:game/src/games/finale/finale_stage.dart';
import 'package:game/src/games/finale/stage_blocks.dart';
import 'package:game/src/games/finale/stage_cards.dart';
import 'package:game/src/games/finale/stage_last.dart';
import 'package:game/src/games/finale/stage_merge.dart';
import 'package:game/src/games/finale/stage_mines.dart';
import 'package:game/src/games/finale/stage_omok.dart';
import 'package:game/src/games/finale/stage_plane.dart';
import 'package:game/src/games/finale/stage_sudoku.dart';

/// 사람처럼 조금 늦게 반응하며 스테이지를 깨는 테스트 봇.
/// 스테이지의 공개 상태만 보고, 화면과 같은 입력만 쓴다.
class FinaleBot {
  FinaleBot(this.stage, [int seed = 7]) : _r = Random(seed);

  final FinaleStage stage;
  final Random _r;
  double _wait = 0.4;

  /// 최대 [seconds]초 동안 놀고 걸린 시간을 돌려준다.
  double play({double seconds = 180}) {
    const dt = 1 / 60;
    while (stage.isPlaying && stage.time < seconds) {
      _wait -= dt;
      if (_wait <= 0) _wait = act();
      stage.tick(dt);
    }
    return stage.time;
  }

  /// 한 번 행동하고 다음 행동까지 쉴 시간.
  double act() => switch (stage) {
    final BlocksStage s => _blocks(s),
    final SudokuStage s => _sudoku(s),
    final MinesStage s => _mines(s),
    final MergeStage s => _merge(s),
    final CardsStage s => _cards(s),
    final OmokStage s => _omok(s),
    final PlaneStage s => _plane(s),
    final LastStage s => _last(s),
    _ => 1,
  };

  double _blocks(BlocksStage s) {
    final danger = List.filled(s.cols, 0.0);
    final etas = List.filled(s.cols, 99.0);
    for (final p in s.falling) {
      for (final (cx, cy) in p.cells) {
        final eta = (p.bottom + cy - s.heroY - 0.7) / 7;
        if (p.bottom + cy + 1 > s.heroY && eta < 2) {
          danger[p.col + cx] = 1;
          etas[p.col + cx] = min(etas[p.col + cx], eta);
        }
      }
    }
    final side = s.side;
    bool bad(double x, double y) {
      for (final o in [x - 0.32, x + 0.32]) {
        final c = o.floor();
        if (c >= 0 && c < s.cols && danger[c] > 0) return true;
      }
      if (side != null && (y - side.row).abs() < 0.9 && side.warn < 1) {
        final ahead = (x - side.x) * side.dir > -2.4;
        // 앞을 막아 주는 더 높은 칸이 있으면 안전하다.
        var blocked = false;
        for (
          var c = x.floor() - side.dir;
          c >= 0 && c < s.cols;
          c -= side.dir
        ) {
          if ((c + 0.5 - side.x) * side.dir < 0) break;
          if (s.settled.contains((c, side.row))) blocked = true;
        }
        if (ahead && !blocked) return true;
      }
      return false;
    }

    var best = s.heroX;
    var bestV = -1e9;
    for (final dir in const [-1, 1]) {
      var h = s.heroY;
      var risk = 0.0;
      for (var k = 0; k < 10; k++) {
        final c = s.heroX.floor() + dir * k;
        if (c < 0 || c >= s.cols) break;
        // 지금 칸은 곧 내려앉을 높이로 본다(떨어지는 중에 망설이지 않게).
        final f = k == 0
            ? (s.big ? s.heights[c] : s.heroY.round())
            : s.floorFor(c, h);
        if (f == null) break;
        h = max(f.toDouble(), k == 0 && !s.big ? s.heroY : 0);
        final x = c + 0.5;
        var v = h * 2.0 - k * 0.7 + (s.big ? c * 0.35 : (c >= 5 ? 0.6 : 0));
        if (c == s.cols - 1 && s.heroY >= s.ledgeTop - 2.4) {
          v += 40 - k.toDouble();
        }
        if (bad(x, h)) v -= 60 - k * 2;
        // 지나가는 동안 맞을 칸이 있으면 그쪽으로 가지 않는다.
        if (k > 0 && etas[c] < (k + 1) / 5.4 + 0.25) risk += 50;
        if (k > 0 && bad(x, h)) risk += 45;
        v -= risk;
        if (v > bestV) {
          bestV = v;
          best = x;
        }
      }
    }
    final d = best - s.heroX;
    if (d.abs() < 0.12) {
      s.pointerUp(0, 0);
    } else {
      s.pointerDown(d < 0 ? 40 : 350, 500);
    }
    return 0.05;
  }

  double _sudoku(SudokuStage s) {
    if (s.heading != null) {
      return 0.03;
    }
    final d = s.hintFrom(s.at);
    if (d != null) s.swipe(d);
    return 0.28;
  }

  int _sweep = 0;
  double _mines(MinesStage s) {
    if (s.stepping) return 0.05;
    final r = s.row + 1;
    if (r >= s.rows) {
      s.walkTo(s.lane);
      return 0.2;
    }
    final reach = [
      for (var l = 0; l < s.lanes; l++)
        if (s.canStep(l)) l,
    ];
    final open = [
      for (final l in reach)
        if (!s.scanned.contains((r, l))) l,
    ];
    final safe = [
      for (final l in reach)
        if (s.scanned.contains((r, l)) && !s.isMine(r, l)) l,
    ];
    if (safe.isNotEmpty && (open.isEmpty || _sweep > 0)) {
      _sweep = 0;
      final l = safe.first;
      final x = s.screenX(l.toDouble(), 3.4);
      s.tap(x, 600);
      return 0.35;
    }
    if (open.isNotEmpty) {
      _sweep++;
      s.pointerDown(s.screenX(open.first.toDouble(), 3.4), 560);
      return 0.3;
    }
    return 0.1;
  }

  double _merge(MergeStage s) {
    final goalX = s.doorX, goalY = MergeStage.doorY;
    final mates = [
      for (final t in s.tiles)
        if (t.value == s.value) t,
    ];
    var best = 0.0, bestV = -1e9;
    for (var i = 0; i < 24; i++) {
      final a = i * pi / 12;
      final dx = cos(a), dy = sin(a);
      var v = 0.0;
      double dist(double px, double py, double ahead) {
        final nx = clampD(s.x + dx * ahead, 30, 363);
        final ny = clampD(s.y + dy * ahead, 180, 806);
        return sqrt(pow(px - nx, 2) + pow(py - ny, 2));
      }

      if (s.open) {
        v -= dist(goalX, goalY, 40);
      } else if (mates.isNotEmpty) {
        v -= mates.map((t) => dist(t.x, t.y, 40)).reduce(min);
      }
      for (final t in s.tiles) {
        if (t.value <= s.value) continue;
        final need = (s.sizeOf(t) + s.size) / 2 + 45;
        for (final ahead in const [25.0, 60.0, 100.0]) {
          final d = dist(t.x, t.y, ahead);
          if (d < need) v -= (need - d) * 9;
        }
      }
      for (final (hx, hy) in s.halvers) {
        if (!s.open && dist(hx, hy, 30) < 55) v -= 200;
      }
      if (v > bestV) {
        bestV = v;
        best = a;
      }
    }
    s.pointerDown(200, 500);
    s.pointerMove(200, 500, cos(best) * 20, sin(best) * 20);
    return 0.12;
  }

  double _cards(CardsStage s) {
    if (s.hopping || s.row >= s.rows) return 0.05;
    if (s.stood < 0.42 + _r.nextDouble() * 0.12) return 0.03;
    s.pointerDown(s.isRight(0) ? 90 : 300, 600);
    return 0.05;
  }

  bool _onBoard((double, double) p, [double gap = 0]) =>
      p.$1 > OmokStage.left + gap &&
      p.$1 < OmokStage.right - gap &&
      p.$2 > OmokStage.top + gap &&
      p.$2 < OmokStage.bottom - gap;

  /// 이 방향으로 날아가 맞은 돌이 떨어지고 나는 판에 남는 가장 약한 세기.
  double? _knock(OmokStage s, SlideStone t) {
    final dx = t.x - s.x, dy = t.y - s.y;
    final d = sqrt(dx * dx + dy * dy);
    final ux = dx / d, uy = dy / d;
    final gap = max(0.0, d - OmokStage.stoneR - OmokStage.heroR);
    for (var p = 50.0; p <= 120; p += 10) {
      final v = OmokStage.maxSpeed * p / OmokStage.maxPull;
      final n = v * v - 2 * 620 * gap;
      if (n < 60 * 60) continue;
      final c = sqrt(n);
      final push = OmokStage.pushOf(t) / 1.02;
      if (_onBoard(s.stopAt(t.x, t.y, ux * c * push, uy * c * push))) continue;
      final me = s.stopAt(
        s.x + ux * gap,
        s.y + uy * gap,
        ux * c * (1 - OmokStage.recoilOf(t)),
        uy * c * (1 - OmokStage.recoilOf(t)),
      );
      if (_onBoard(me, 12)) return p;
    }
    return null;
  }

  double _omok(OmokStage s) {
    if (!s.ready) return 0.05;
    double wobble() => (_r.nextDouble() - 0.5) * 0.08;
    void go(double dx, double dy, double power) {
      final a = atan2(dy, dx) + wobble();
      _shoot(s, cos(a), sin(a), power);
    }

    final threat = s.threat;
    if (threat != null && threat.left < 0.95) {
      final to = s.pushedTo!;
      if (!_onBoard(to, 6)) {
        final t = threat.stone;
        final p = _knock(s, t);
        if (p != null) {
          go(t.x - s.x, t.y - s.y, p);
          return 0.5;
        }
        // 방향이 굳으면 가운데에 가까운 쪽 옆으로 비킨다.
        if (threat.left > OmokStage.lockTime) return 0.05;
        final dx = s.x - t.x, dy = s.y - t.y;
        final d = max(1.0, sqrt(dx * dx + dy * dy));
        var sx = -dy / d, sy = dx / d;
        if (sx * (196.5 - s.x) + sy * (485 - s.y) < 0) {
          sx = -sx;
          sy = -sy;
        }
        go(sx, sy, 50);
        return 0.5;
      }
    }
    if (s.open) {
      final dx = 196.5 - s.x;
      if (dx.abs() > 26 || _blockedUp(s)) {
        // 옆으로 비켜 문 앞에 선다.
        if (dx.abs() > 26) {
          _shoot(
            s,
            dx,
            _blockedUp(s) && s.y < 700 ? 60 : -30,
            min(110, max(14, sqrt(dx.abs() / 596) * 120)),
          );
          return 0.5;
        }
      }
      _shoot(s, dx, OmokStage.top - s.y, 120);
      return 0.5;
    }
    final g = s.grid();
    (double, double, double)? best;
    var bestV = -1e9;
    for (final t in s.stones) {
      if (t.out != null) continue;
      final dx = t.x - s.x, dy = t.y - s.y;
      final d = sqrt(dx * dx + dy * dy);
      if (d < 1) continue;
      final p = _knock(s, t);
      if (p == null) continue;
      var v = -d * 0.5 - p;
      // 빗나가면 떨어지는 세기는 바로 앞에 있는 돌에만 쓴다.
      final k = p / d;
      if (!_onBoard(s.landing((-dx * k, -dy * k))) && d > 90) v -= 5000;
      // 줄이 길어진 돌을 먼저 친다.
      final c = ((t.x - OmokStage.px(0)) / OmokStage.pitch).round();
      final r = ((t.y - OmokStage.py(0)) / OmokStage.pitch).round();
      for (final (ax, ay) in const [(1, 0), (0, 1), (1, 1), (1, -1)]) {
        var n = 1;
        for (final sg in const [1, -1]) {
          for (
            var k = 1;
            g.containsKey((c + ax * k * sg, r + ay * k * sg));
            k++
          ) {
            n++;
          }
        }
        if (n >= 3) v += (n - 2) * 220;
      }
      if (v > bestV) {
        bestV = v;
        best = (dx, dy, p);
      }
    }
    if (best != null && bestV > -3000) {
      go(best.$1, best.$2, best.$3);
      return 0.55 + _r.nextDouble() * 0.3;
    }
    // 안전하게 칠 돌이 없으면 떨어지지 않게 가까운 돌 옆이나 가운데로 간다.
    final to = <(double, double)>[
      if (best != null) (best.$1, best.$2),
      (196.5 - s.x, 485 - s.y),
    ];
    for (final (dx, dy) in to) {
      final d = sqrt(dx * dx + dy * dy);
      if (d < 30) continue;
      final p = sqrt(min(max(d - 45, 12), 260) / 596) * 120;
      if (!_onBoard(s.landing((-dx / d * p, -dy / d * p)), 14)) continue;
      go(dx, dy, p);
      return 0.6;
    }
    return 0.3;
  }

  bool _blockedUp(OmokStage s) => s.stones.any(
    (t) => t.out == null && (t.x - 196.5).abs() < 30 && t.y < s.y,
  );

  void _shoot(OmokStage s, double dx, double dy, double power) {
    final d = max(1.0, sqrt(dx * dx + dy * dy));
    s.pointerDown(200, 500);
    final px = -dx / d * power, py = -dy / d * power;
    s.pointerMove(200 + px, 500 + py, px, py);
    s.pointerUp(200 + px, 500 + py);
  }

  double _plane(PlaneStage s) {
    var bx = s.x, by = s.y, bestV = -1e9;
    for (var i = 0; i < 40; i++) {
      final tx = i == 0 ? s.x : _r.nextDouble() * 1.8 - 0.9;
      final ty = i == 0 ? s.y : _r.nextDouble() * 1.8 - 0.9;
      var v =
          -(tx - s.x).abs() - (ty - s.y).abs() - (tx.abs() + ty.abs()) * 0.2;
      for (final b in s.bullets) {
        if (b.left > 1.0) continue;
        final d = sqrt(pow(b.tx - tx, 2) + pow(b.ty - ty, 2));
        if (d < 0.34) v -= (0.34 - d) * 60;
      }
      final c = s.chaser;
      if (c != null && c.t > ChaserLock.aimTime) {
        final d = sqrt(pow(c.x - tx, 2) + pow(c.y - ty, 2));
        if (d < 0.42) v -= 40;
      }
      if (v > bestV) {
        bestV = v;
        bx = tx;
        by = ty;
      }
    }
    s.steerTo(bx, by);
    return 0.12;
  }

  double _last(LastStage s) {
    final (c, r) = s.hole;
    s.pointerDown(
      LastStage.screenX(c + 0.5, r + 0.5),
      LastStage.floorY(r + 0.5),
    );
    return 0.45;
  }
}
