import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_mompanion_mobile/config/dependencies.dart';
import 'package:iot_mompanion_mobile/ui/core/app_theme.dart';
import 'package:iot_mompanion_mobile/ui/devices/device_list_screen.dart';
import 'package:iot_mompanion_mobile/ui/devices/device_list_view_model.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'filters devices by search query, status chip, and group chip',
    (tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: providersLocal(),
          child: Builder(
            builder: (context) => MaterialApp(
              theme: AppTheme.light(),
              home: DeviceListScreen(
                viewModel: context.read<DeviceListViewModel>(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default seed has 8 devices.
      expect(find.byKey(const Key('device_card_DEV-A01')), findsOneWidget);
      expect(find.byKey(const Key('device_card_DEV-B01')), findsOneWidget);

      // Filter by status: offline.
      await tester.tap(find.byKey(const Key('status_chip_offline')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('device_card_DEV-A01')), findsNothing);
      expect(find.byKey(const Key('device_card_DEV-B01')), findsOneWidget);
      expect(find.byKey(const Key('device_card_DEV-C02')), findsOneWidget);

      // Reset status to all, then filter by group: Serre Nord.
      await tester.tap(find.byKey(const Key('status_chip_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('group_chip_Serre Nord')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('device_card_DEV-A01')), findsOneWidget);
      expect(find.byKey(const Key('device_card_DEV-B01')), findsNothing);

      // Search by ID.
      await tester.enterText(
        find.byKey(const Key('device_search_field')),
        'DEV-A03',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('device_card_DEV-A03')), findsOneWidget);
      expect(find.byKey(const Key('device_card_DEV-A01')), findsNothing);
    },
  );
}
