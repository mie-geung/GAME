import 'package:flutter/widgets.dart';

import '../games/registry.dart';
import 'feedback.dart';
import 'game_id.dart';
import 'home_memory.dart';
import 'music.dart';
import 'records.dart';
import 'save_store.dart';
import 'settings.dart';

/// 앱 전체가 함께 쓰는 것(저장·기록·설정·피드백·홈 기억·게임 목록)을 아래 화면에 전한다.
/// 값이 바뀌는 것은 각 `ChangeNotifier`를 `ListenableBuilder`로 듣는다.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.saves,
    required this.records,
    required this.settings,
    required this.feedback,
    required this.music,
    required this.home,
    required this.games,
    required this.version,
    required super.child,
  });

  final SaveStore saves;
  final RecordsStore records;
  final GameSettings settings;
  final GameFeedback feedback;
  final GameMusic music;

  /// 홈에서 마지막으로 본 게임 페이지.
  final HomeMemory home;

  /// 모든 게임(꺼진 게임 포함).
  final List<GameInfo> games;

  /// 앱 버전 글자("1.0.0"). 설정 화면에서 쓴다.
  final Future<String> version;

  /// 목록에 보이는(켜진) 게임.
  List<GameInfo> get enabledGames => [
    for (final g in games)
      if (g.enabled) g,
  ];

  /// [id]의 게임 정보.
  GameInfo gameOf(GameId id) =>
      findGame(games, id) ?? findGame(gameRegistry, id)!;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope가 위젯 트리에 없어요.');
    return scope!;
  }

  /// 누르면 '버튼 누르기' 소리와 진동을 내고 [action]을 부르는 함수.
  /// [action]이 null이면(누를 수 없으면) null.
  static VoidCallback? withTap(BuildContext context, VoidCallback? action) {
    if (action == null) return null;
    return () {
      context.getInheritedWidgetOfExactType<AppScope>()?.feedback.tap();
      action();
    };
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      saves != oldWidget.saves ||
      records != oldWidget.records ||
      settings != oldWidget.settings ||
      feedback != oldWidget.feedback ||
      music != oldWidget.music ||
      home != oldWidget.home ||
      games != oldWidget.games ||
      version != oldWidget.version;
}
