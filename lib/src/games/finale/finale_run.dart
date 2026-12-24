import 'dart:math';

import 'finale_stage.dart';
import 'stage_blocks.dart';
import 'stage_cards.dart';
import 'stage_last.dart';
import 'stage_merge.dart';
import 'stage_mines.dart';
import 'stage_omok.dart';
import 'stage_plane.dart';
import 'stage_sudoku.dart';

/// 이만큼 돌면 스테이지 고르기가 열린다.
const int finalePickLaps = 3;

/// 위 막대 진행 줄에 보이는 스테이지 수(마지막 판은 빼고 센다).
const int finaleDoors = 7;

/// 섞지 않은 순서. 스테이지 고르기 화면과, 순서가 없는 옛 저장이 쓴다.
const List<StageId> plainOrder = [
  StageId.blocks,
  StageId.sudoku,
  StageId.mines,
  StageId.merge,
  StageId.cards,
  StageId.omok,
  StageId.plane,
];

/// 스테이지를 새로 만든다.
FinaleStage createStage(StageId id, int lap, Random random) => switch (id) {
  StageId.blocks => BlocksStage(lap: lap, random: random),
  StageId.sudoku => SudokuStage(lap: lap, random: random),
  StageId.mines => MinesStage(lap: lap, random: random),
  StageId.merge => MergeStage(lap: lap, random: random),
  StageId.cards => CardsStage(lap: lap, random: random),
  StageId.omok => OmokStage(lap: lap, random: random),
  StageId.plane => PlaneStage(lap: lap, random: random),
  StageId.last => LastStage(lap: lap, random: random),
};

/// 어디까지 왔는지. 저장은 스테이지 단위라 이어 하면 그 스테이지 처음부터다.
class FinaleRun {
  const FinaleRun({
    this.lap = 1,
    this.stage = StageId.blocks,
    this.fails = 0,
    this.lapStart = false,
    this.order = plainOrder,
  });

  /// [lap]바퀴 처음(보통 1바퀴). 순서를 섞는다.
  factory FinaleRun.start(Random random, [int lap = 1]) =>
      FinaleRun._lap(lap, random, null);

  /// [lap]바퀴 처음. 일곱 스테이지가 한 번씩 나오게 섞고,
  /// 앞 바퀴의 마지막 스테이지([after])로는 시작하지 않는다.
  factory FinaleRun._lap(int lap, Random random, StageId? after) {
    final order = List.of(plainOrder)..shuffle(random);
    if (order.first == after) {
      final k = 1 + random.nextInt(order.length - 1);
      order[0] = order[k];
      order[k] = after!;
    }
    return FinaleRun(
      lap: lap,
      stage: order.first,
      order: List.unmodifiable(order),
      lapStart: lap > 1,
    );
  }

  final int lap;
  final StageId stage;

  /// 이번 바퀴에 스테이지가 나오는 순서(마지막 판은 빼고 일곱).
  final List<StageId> order;

  /// 이 스테이지에서 이어서 잡힌 횟수.
  final int fails;

  /// 한 바퀴를 막 끝내고 다음 바퀴를 기다리는 중인지.
  final bool lapStart;

  /// 두 번 이어서 잡히면 조금 느리게.
  double get pace => fails >= 4 ? 0.8 : (fails >= 2 ? 0.88 : 1);

  /// 이번 바퀴에서 몇 번째 스테이지인지(1~7). 마지막 판은 8.
  int get place => isLast ? finaleDoors + 1 : order.indexOf(stage) + 1;

  /// 1바퀴 세 번째 스테이지 → 13. 가장 멀리 간 곳 비교에 쓴다.
  int get reached => lap * 10 + place;

  bool get isLast => stage == StageId.last;

  FinaleRun failed() =>
      FinaleRun(lap: lap, stage: stage, fails: fails + 1, order: order);

  /// 문을 지나 다음 스테이지. 마지막 판 다음은 다음 바퀴의 처음.
  FinaleRun next(Random random) => isLast
      ? FinaleRun._lap(min(finaleLaps, lap + 1), random, order.last)
      : FinaleRun(
          lap: lap,
          stage: place < order.length ? order[place] : StageId.last,
          order: order,
        );

  Map<String, Object?> toJson() => {
    'lap': lap,
    'stage': stage.name,
    'fails': fails,
    'order': [for (final s in order) s.name],
  };

  /// 저장을 읽는다. 틀리면 null.
  static FinaleRun? fromJson(Map<String, Object?> json) {
    final lap = json['lap'], fails = json['fails'];
    if (lap is! int || lap < 1 || lap > finaleLaps) return null;
    if (fails is! int || fails < 0) return null;
    for (final s in StageId.values) {
      if (s.name == json['stage']) {
        return FinaleRun(
          lap: lap,
          stage: s,
          fails: min(fails, 99),
          order: _readOrder(json['order']),
        );
      }
    }
    return null;
  }

  /// 일곱 스테이지가 한 번씩 들어 있지 않으면 섞지 않은 순서로 읽는다.
  static List<StageId> _readOrder(Object? json) {
    if (json is! List || json.length != plainOrder.length) return plainOrder;
    final out = [
      for (final name in json)
        for (final s in plainOrder)
          if (s.name == name) s,
    ];
    return out.toSet().length == plainOrder.length
        ? List.unmodifiable(out)
        : plainOrder;
  }
}
