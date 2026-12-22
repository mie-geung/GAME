import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/core/storage.dart';

Future<void> main() async {
  // 저장소 같은 플러그인은 Flutter 엔진이 준비된 뒤에 써야 한다.
  WidgetsFlutterBinding.ensureInitialized();

  // Inter 글꼴 라이선스. 라이선스 화면을 열 때만 파일을 읽는다.
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], text);
  });

  // 세로 화면만 쓴다.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // 저장소를 못 열어도 앱은 뜬다(그때는 이번 실행 동안만 기억).
  final storage = await openStorage();
  runApp(GameApp(storage: storage));
}
