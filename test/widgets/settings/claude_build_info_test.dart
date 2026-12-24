import 'package:flauncher/widgets/settings/claude_build_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  testWidgets('shows version, build time and upstream commit', (tester) async {
    PackageInfo.setMockInitialValues(
        appName: '', packageName: '', version: '2026.12.22', buildNumber: '1', buildSignature: '');
    final build = DateTime(2026, 12, 25, 1, 2);
    final upstream = DateTime(2026, 12, 24, 23, 10);

    await tester.pumpWidget(MaterialApp(
      home: ClaudeBuildInfo(
        buildTime: build.millisecondsSinceEpoch ~/ 1000,
        upstreamTime: upstream.millisecondsSinceEpoch ~/ 1000,
        upstreamCommit: '50400c2',
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('LTvLauncher 2026.12.22 Claude'), findsOneWidget);
    expect(find.text('25.12.2026 01:02'), findsOneWidget);
    expect(find.text('24.12.2026 23:10  50400c2'), findsOneWidget);
  });

  testWidgets('shows nothing without build values', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ClaudeBuildInfo()));
    expect(find.byType(Text), findsNothing);
  });
}
