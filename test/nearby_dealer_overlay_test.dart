import 'package:solufine/core/services/nearby_dealer/dealer_unlock_bridge.dart';
import 'package:flutter/material.dart';
import 'package:solufine/core/theme/app_theme_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solufine/core/services/nearby_dealer/nearby_dealer_dialog.dart';
import 'package:solufine/main.dart' show dealerDialogMain;

void main() {
  testWidgets('Only restore an opted-in account without opening settings', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('solufine/dealer_unlock'),
      (call) async {
        calls.add(call);
        return true;
      },
    );
    final restore = DealerUnlockBridgeForNearByDealer.restoreOverlay;
    expect(await restore('42', null), isFalse);
    expect(await restore('42', false), isFalse);
    expect(calls, isEmpty);
    expect(await restore('42', true), isTrue);
    expect(calls.single.method, 'enableOverlay');
    expect(calls.single.arguments, {
      'userId': '42',
      'requestPermission': false,
    });
  });
  for (final action in ['View Dealers', 'Ask Later', 'Close']) {
    testWidgets('Dealer overlay handles $action', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('solufine/dealer_dialog'),
        (call) async {
          calls.add(call);
          return call.method == 'askLater' ? true : null;
        },
      );

      final palette = action == 'Close'
          ? AppThemeColors.charcoalDark
          : AppThemeColors.oceanBlue;
      dealerDialogMain(['3', palette.id]);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(NearbyDealerDialog), findsOneWidget);
      expect(
        tester.widget<Dialog>(find.byType(Dialog)).backgroundColor,
        palette.cardBackground,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.arrow_forward_rounded)).color,
        palette.onPrimary,
      );
      expect(find.text('03'), findsOneWidget);
      await tester.tap(
        action == 'Close'
            ? find.byIcon(Icons.close_rounded)
            : find.text(action),
      );
      await tester.pumpAndSettle();
      expect(calls.map((call) => call.method), [
        if (action == 'Ask Later') 'askLater',
        'finish',
      ]);
      expect(calls.last.arguments, action == 'View Dealers');
    });
  }
}
