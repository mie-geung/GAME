import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// 출시용 플랫폼 파일 글자 검사(M5 계획 C).
/// iOS는 이 컨테이너·CI에서 빌드할 수 없어서, 손으로 고친 파일을 글자 수준으로 확인한다.

/// PNG 머리(IHDR)에서 폭·높이·색 형식을 읽는다(2 = RGB, 6 = RGBA).
({int width, int height, int colorType}) png(String path) {
  final bytes = File(path).readAsBytesSync();
  expect(bytes.sublist(0, 8), [
    137,
    80,
    78,
    71,
    13,
    10,
    26,
    10,
  ], reason: '$path는 PNG');
  expect(ascii.decode(bytes.sublist(12, 16)), 'IHDR', reason: path);
  final data = ByteData.sublistView(bytes);
  return (
    width: data.getUint32(16),
    height: data.getUint32(20),
    colorType: bytes[25],
  );
}

String read(String path) => File(path).readAsStringSync();

const densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

void main() {
  group('iOS', () {
    test('PrivacyInfo.xcprivacy: 추적 없음, 수집 없음, UserDefaults 이유 CA92.1', () {
      final s = read('ios/Runner/PrivacyInfo.xcprivacy');
      expect(
        RegExp(r'<key>NSPrivacyTracking</key>\s*<false/>').hasMatch(s),
        isTrue,
      );
      expect(
        RegExp(r'<key>NSPrivacyTrackingDomains</key>\s*<array/>').hasMatch(s),
        isTrue,
      );
      expect(
        RegExp(r'<key>NSPrivacyCollectedDataTypes</key>\s*<array/>')
            .hasMatch(s),
        isTrue,
      );
      expect(s, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
      expect(s, contains('<string>CA92.1</string>'));
      expect(s, isNot(contains('1C8F.1')), reason: '앱 그룹이 없음');
    });

    test('project.pbxproj: PrivacyInfo가 Resources에 들어가고, iPhone 전용', () {
      final s = read('ios/Runner.xcodeproj/project.pbxproj');
      String section(String name) {
        final a = s.indexOf('/* Begin $name section */');
        final b = s.indexOf('/* End $name section */');
        expect(a, greaterThan(0), reason: name);
        return s.substring(a, b);
      }

      const build = '4D5E00000000000000000001';
      const ref = '4D5E00000000000000000002';
      expect(
        section('PBXBuildFile'),
        contains(
          '$build /* PrivacyInfo.xcprivacy in Resources */ = '
          '{isa = PBXBuildFile; fileRef = $ref /* PrivacyInfo.xcprivacy */; };',
        ),
      );
      expect(
        section('PBXFileReference'),
        contains(
          '$ref /* PrivacyInfo.xcprivacy */ = {isa = PBXFileReference; '
          'lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy; '
          'sourceTree = "<group>"; };',
        ),
      );
      // Runner 그룹의 children에 파일 참조.
      final groups = section('PBXGroup');
      final runner = groups.substring(
        groups.indexOf('97C146F01CF9000F007C117D /* Runner */ = {'),
      );
      expect(
        runner.substring(0, runner.indexOf('};')),
        contains('$ref /* PrivacyInfo.xcprivacy */,'),
      );
      // Runner 타깃의 Resources 단계에 빌드 파일.
      final res = section('PBXResourcesBuildPhase');
      final phase = res.substring(
        res.indexOf('97C146EC1CF9000F007C117D /* Resources */ = {'),
      );
      expect(
        phase.substring(0, phase.indexOf('};')),
        contains('$build /* PrivacyInfo.xcprivacy in Resources */,'),
      );
      // 새 ID는 정해진 곳에만(빌드 파일 2번, 참조 3번).
      expect(build.allMatches(s).length, 2);
      expect(ref.allMatches(s).length, 3);
      expect('{'.allMatches(s).length, '}'.allMatches(s).length);
      expect('('.allMatches(s).length, ')'.allMatches(s).length);
      expect('TARGETED_DEVICE_FAMILY = 1;'.allMatches(s).length, 3);
      expect(s, isNot(contains('TARGETED_DEVICE_FAMILY = "1,2"')));
    });

    test('Info.plist: iPad 방향 없음, 암호화 신고 생략, 표시 이름 GAME, 세로만', () {
      final s = read('ios/Runner/Info.plist');
      // 앱스토어가 지원 언어를 영어·한국어로 알아보게 한다.
      expect(
        s.replaceAll(RegExp(r'\s'), ''),
        contains(
          '<key>CFBundleLocalizations</key><array>'
          '<string>en</string><string>ko</string></array>',
        ),
      );
      expect(s, isNot(contains('~ipad')));
      expect(
        RegExp(r'<key>ITSAppUsesNonExemptEncryption</key>\s*<false/>')
            .hasMatch(s),
        isTrue,
      );
      expect(
        RegExp(r'<key>CFBundleDisplayName</key>\s*<string>GAME</string>')
            .hasMatch(s),
        isTrue,
      );
      expect(s, contains('UIInterfaceOrientationPortrait'));
      expect(s, isNot(contains('Landscape')));
    });

    test('시작 화면은 흰 바탕 고정', () {
      final s = read('ios/Runner/Base.lproj/LaunchScreen.storyboard');
      expect(s, contains('red="1" green="1" blue="1"'));
    });

    test('아이콘: 밝은·다크·틴트 1024 세 장이 있고, 다크만 투명 바탕', () {
      const dir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final json =
          jsonDecode(read('$dir/Contents.json')) as Map<String, Object?>;
      final images = (json['images'] as List).cast<Map<String, Object?>>();
      final looks = <String, String>{};
      for (final img in images) {
        final appearances = (img['appearances'] as List?)
            ?.cast<Map<String, Object?>>();
        looks[(appearances?.single['value'] as String?) ?? 'light'] =
            img['filename'] as String;
      }
      expect(looks, {
        'light': 'Icon-App-1024x1024@1x.png',
        'dark': 'Icon-App-1024x1024-dark.png',
        'tinted': 'Icon-App-1024x1024-tinted.png',
      });
      for (final MapEntry(key: look, value: name) in looks.entries) {
        final p = png('$dir/$name');
        expect((p.width, p.height), (1024, 1024), reason: name);
        // 스토어에 쓰이는 밝은 그림은 투명하면 거절된다.
        expect(p.colorType, look == 'dark' ? 6 : 2, reason: name);
      }
    });
  });

  group('Android', () {
    const res = 'android/app/src/main/res';

    test('옛 아이콘 5개(48dp, RGB)·적응형 앞면 5개(108dp, RGBA)', () {
      for (final MapEntry(key: d, value: k) in densities.entries) {
        final legacy = png('$res/mipmap-$d/ic_launcher.png');
        expect(legacy.width, (48 * k).round(), reason: d);
        expect(legacy.height, (48 * k).round(), reason: d);
        expect(legacy.colorType, 2, reason: d);
        final fg = png('$res/mipmap-$d/ic_launcher_foreground.png');
        expect(fg.width, (108 * k).round(), reason: d);
        expect(fg.height, (108 * k).round(), reason: d);
        expect(fg.colorType, 6, reason: '$d 앞면은 투명 바탕');
      }
    });

    test('적응형 아이콘 XML: 흰 바탕 + 앞면 + monochrome', () {
      final s = read('$res/mipmap-anydpi-v26/ic_launcher.xml');
      expect(s, contains('@color/ic_launcher_background'));
      expect(
        s,
        contains(
          '<foreground android:drawable="@mipmap/ic_launcher_foreground"',
        ),
      );
      expect(
        s,
        contains(
          '<monochrome android:drawable="@mipmap/ic_launcher_foreground"',
        ),
      );
      final colors = read('$res/values/colors.xml');
      expect(
        colors,
        contains('<color name="ic_launcher_background">#FFFFFF</color>'),
      );
      expect(
        read('android/app/src/main/AndroidManifest.xml'),
        contains('android:icon="@mipmap/ic_launcher"'),
      );
    });

    test('시작 화면은 다크 모드에서도 흰색', () {
      expect(Directory('$res/values-night').existsSync(), isFalse);
      expect(
        read('$res/drawable-v21/launch_background.xml'),
        contains('@android:color/white'),
      );
      expect(
        read('$res/drawable/launch_background.xml'),
        contains('@android:color/white'),
      );
      expect(read('$res/values/styles.xml'), contains('Theme.Light'));
    });

    test('출시 서명: key.properties가 있으면 출시 키, 없으면 debug', () {
      final s = read('android/app/build.gradle.kts');
      expect(s, contains('rootProject.file("key.properties")'));
      expect(s, contains('signingConfigs.getByName("release")'));
      expect(s, contains('signingConfigs.getByName("debug")'));
      expect(s, contains('if (keystorePropertiesFile.exists())'));
      expect(s, isNot(contains('TODO')));
      expect(File('android/key.properties.example').existsSync(), isTrue);
    });

    test('비밀 값 파일이 저장소에 없다', () {
      expect(File('android/key.properties').existsSync(), isFalse);
      final secrets = Directory('.')
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .map((f) => f.path.replaceAll(r'\', '/'))
          .where((p) => !p.contains('/build/') && !p.contains('/.dart_tool/'))
          .where(
            (p) =>
                p.endsWith('.jks') ||
                p.endsWith('.keystore') ||
                p.endsWith('/key.properties'),
          );
      expect(secrets, isEmpty);
      final ignore = read('android/.gitignore');
      expect(ignore, contains('key.properties'));
      expect(ignore, contains('**/*.jks'));
    });
  });

  test('CI: 모든 액션이 커밋 SHA(40자)로 고정', () {
    final s = read('.github/workflows/ci.yaml');
    final uses = RegExp(r'uses:\s*(\S+)').allMatches(s).toList();
    expect(uses, isNotEmpty);
    for (final u in uses) {
      expect(
        RegExp(r'@[0-9a-f]{40}$').hasMatch(u.group(1)!),
        isTrue,
        reason: u.group(1),
      );
    }
    expect(s, contains('permissions:\n  contents: read'));
  });

  test('스토어 그림: 512 아이콘·1024×500 대표 그림(RGB)', () {
    final icon = png('store/icon-512.png');
    expect((icon.width, icon.height, icon.colorType), (512, 512, 2));
    final feature = png('store/feature-graphic.png');
    expect((feature.width, feature.height, feature.colorType), (1024, 500, 2));
  });

  test('출시 문서가 있다', () {
    for (final path in [
      'docs/privacy.md',
      'docs/store.md',
      'docs/trademark-check.md',
      'docs/accessibility.md',
      'docs/release.md',
      'tool/make_icons.py',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });
}
