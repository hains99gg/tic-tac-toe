// Phase 1 — cấu hình nền tảng (đọc file dạng văn bản, contracts/game-core-api.md §7).
// Yêu cầu: NFR-009 (chỉ màn dọc), NFR-001 (Android tối thiểu API 26, iOS 15).
//
// Phần Android đã làm ở T-007 nên có thể xanh ngay; phần iOS chờ T-009 (Mac).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) {
  final f = File(path);
  expect(f.existsSync(), isTrue, reason: 'thiếu file $path');
  return f.readAsStringSync();
}

/// Danh sách `<string>` trong `<array>` ngay sau `<key>[key]</key>` của plist.
List<String>? _plistArray(String plist, String key) {
  final m = RegExp(
    '<key>${RegExp.escape(key)}</key>\\s*<array>(.*?)</array>',
    dotAll: true,
  ).firstMatch(plist);
  if (m == null) return null;
  return RegExp(r'<string>\s*(.*?)\s*</string>')
      .allMatches(m.group(1)!)
      .map((e) => e.group(1)!)
      .toList();
}

void main() {
  group('NFR-009 — chỉ màn dọc (cấu hình nền tảng)', () {
    test('test_NFR_009_android_activity_chinh_khoa_portrait', () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      final activity = RegExp(r'<activity\b[^>]*>', dotAll: true)
          .allMatches(manifest)
          .map((m) => m.group(0)!)
          .where((a) => a.contains('android:name=".MainActivity"'))
          .toList();
      expect(activity, hasLength(1), reason: 'không thấy MainActivity');
      expect(activity.single, contains('android:screenOrientation="portrait"'));
    });

    test('test_NFR_009_ios_iphone_chi_portrait', () {
      final plist = _read('ios/Runner/Info.plist');
      expect(_plistArray(plist, 'UISupportedInterfaceOrientations'), [
        'UIInterfaceOrientationPortrait',
      ]);
    });

    test('test_NFR_009_ios_ipad_chi_portrait', () {
      final plist = _read('ios/Runner/Info.plist');
      expect(_plistArray(plist, 'UISupportedInterfaceOrientations~ipad'), [
        'UIInterfaceOrientationPortrait',
      ]);
    });

    test('test_NFR_009_ios_UIRequiresFullScreen_true', () {
      final plist = _read('ios/Runner/Info.plist');
      expect(
        RegExp(r'<key>UIRequiresFullScreen</key>\s*<true\s*/>').hasMatch(plist),
        isTrue,
        reason: 'iPad chỉ tôn trọng khoá xoay khi UIRequiresFullScreen = true',
      );
    });
  });

  group('NFR-001 — phiên bản hệ điều hành tối thiểu', () {
    test('test_NFR_001_android_minSdk_26', () {
      final gradle = _read('android/app/build.gradle.kts');
      final m = RegExp(r'minSdk\s*=\s*(\d+)').allMatches(gradle).toList();
      expect(m, hasLength(1), reason: 'minSdk phải là một số cụ thể');
      expect(int.parse(m.single.group(1)!), 26);
    });

    test('test_NFR_001_ios_deployment_target_15', () {
      final pbx = _read('ios/Runner.xcodeproj/project.pbxproj');
      final targets = RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);')
          .allMatches(pbx)
          .map((m) => m.group(1))
          .toList();
      expect(targets, isNotEmpty);
      expect(targets.toSet(), {'15.0'});

      final podfile = File('ios/Podfile');
      if (podfile.existsSync()) {
        final m = RegExp(
          r'''^\s*platform\s*:ios\s*,\s*['"]([\d.]+)['"]''',
          multiLine: true,
        ).firstMatch(podfile.readAsStringSync());
        expect(m, isNotNull, reason: 'Podfile phải khai báo platform :ios');
        expect(m!.group(1), '15.0');
      }
    });
  });
}
