import 'dart:async';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `flutter test`가 test 폴더의 모든 테스트 전에 자동으로 부르는 설정.
/// 휴대폰의 저장소와 패키지 정보 대신 메모리에 둔 가짜 값을 쓴다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SharedPreferences.setMockInitialValues({});
  PackageInfo.setMockInitialValues(
    appName: 'GAME',
    packageName: 'app.mie.game',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  await testMain();
}
