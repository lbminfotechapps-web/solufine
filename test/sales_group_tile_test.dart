import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solufine/features/assign_target_point_wise/data/models/target_group_model.dart';
import 'package:solufine/features/sales_targrt_achievement/presentation/widgets/sales_group_tile.dart';

void main() {
  testWidgets('tap a group to reveal and collapse its API amounts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final group = TargetGroupModel.fromJson({
      'fld_group_type': 'A',
      'fld_product_group_id': '1',
      'fld_group_points_assign': '2380',
      'fld_group_points': '11',
      'fld_dispatch_amt': '2400',
      'fld_return_amt': '0',
      'fld_deduction_amt': '20',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [SalesGroupTile(group: group.copyWith())],
          ),
        ),
      ),
    );
    expect(find.text('₹2,380'), findsOneWidget);
    expect(find.text('11 pts'), findsOneWidget);
    expect(find.text('Dispatch'), findsNothing);
    await tester.tap(find.text('Group A'));
    await tester.pumpAndSettle();
    for (final text in [
      'Dispatch',
      '₹2,400',
      'Returns',
      '₹0',
      'Deduction',
      '₹20',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    await tester.tap(find.text('Group A'));
    await tester.pumpAndSettle();
    expect(find.text('Dispatch'), findsNothing);
  });

  testWidgets('missing amounts display a dash instead of crashing', (
    tester,
  ) async {
    const group = TargetGroupModel(
      groupType: 'B',
      productGroupId: '2',
      pointAssign: '0',
      groupPoints: '0',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SalesGroupTile(group: group)),
      ),
    );
    await tester.tap(find.text('Group B'));
    await tester.pumpAndSettle();
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('₹0'), findsOneWidget);
  });
}
