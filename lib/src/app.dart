import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'core/app_scope.dart';
import 'core/feedback.dart';
import 'core/home_memory.dart';
import 'core/music.dart';
import 'core/records.dart';
import 'core/save_store.dart';
import 'core/settings.dart';
import 'core/sound.dart';
import 'core/storage.dart';
import 'games/registry.dart';
import 'l10n/app_localizations.dart';
import 'screens/home_page.dart';
import 'theme/game_colors.dart';
import 'theme/game_theme.dart';

/// 앱의 뿌리. 저장소를 받아 저장·기록·설정을 만들고 홈을 띄운다.
class GameApp extends StatefulWidget {
  const GameApp({
    super.key,
    required this.storage,
    this.games,
    this.locale,
    this.versionLoader,
    this.sound,
  });

  final GameStorage storage;

  /// 게임 목록. null이면 [gameRegistry]. 테스트는 가짜 게임을 넣는다.
  final List<GameInfo>? games;

  /// 언어 고정(테스트용). null이면 기기 언어.
  final Locale? locale;

  /// 앱 버전 읽기. null이면 기기의 패키지 정보.
  final Future<String> Function()? versionLoader;

  /// 소리 내는 곳. null이면 휴대폰의 소리 기능.
  final SoundPlayer? sound;

  @override
  State<GameApp> createState() => _GameAppState();
}

class _GameAppState extends State<GameApp> {
  late final SaveStore _saves = SaveStore(widget.storage);
  late final RecordsStore _records = RecordsStore(widget.storage);
  late final GameSettings _settings = GameSettings(widget.storage);
  late final SoundPlayer _sound = widget.sound ?? DeviceSoundPlayer();
  late final GameFeedback _feedback = GameFeedback(_settings, _sound);
  late final GameMusic _music = GameMusic(
    _settings,
    _sound,
    firstQuiet: Random().nextInt(2),
  );
  late final HomeMemory _home = HomeMemory(widget.storage);
  late final Future<String> _version = _loadVersion();

  Future<String> _loadVersion() async {
    try {
      final loader = widget.versionLoader;
      if (loader != null) return await loader();
      return (await PackageInfo.fromPlatform()).version;
    } on Object {
      return '';
    }
  }

  @override
  void initState() {
    super.initState();
    _sound.prepare();
  }

  @override
  void dispose() {
    _music.dispose();
    _saves.dispose();
    _records.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      saves: _saves,
      records: _records,
      settings: _settings,
      feedback: _feedback,
      music: _music,
      home: _home,
      games: widget.games ?? gameRegistry,
      version: _version,
      child: MaterialApp(
        title: 'GAME',
        debugShowCheckedModeBanner: false,
        theme: buildGameTheme(),
        themeMode: ThemeMode.light,
        locale: widget.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        // 한국어가 아니면 영어로 보인다.
        localeResolutionCallback: (locale, supported) =>
            locale?.languageCode == 'ko'
            ? const Locale('ko')
            : const Locale('en'),
        // 어두운 화면(마지막 게임)에서 나오면 위 상태 글자를 다시 어둡게.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: lightScreenBars,
          child: child!,
        ),
        home: const HomePage(),
      ),
    );
  }
}
