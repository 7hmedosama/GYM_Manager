import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym/core/widgets/stat_card.dart';

void main() {
  testWidgets('StatCard fits in 320px screen (ratio 0.88) without RenderFlex overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.88,
              children: const [
                StatCard(
                  title: 'ينتهي قريباً (7 أيام)',
                  value: '128',
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.orange,
                ),
                StatCard(
                  title: 'إجمالي المصروفات',
                  value: '15,500 ج.م',
                  icon: Icons.trending_down_rounded,
                  iconColor: Colors.red,
                ),
                StatCard(
                  title: 'صافي التدفق النقدي',
                  value: '42,000 ج.م',
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: Colors.green,
                ),
                StatCard(
                  title: 'أعضاء مسجلون هذا الشهر',
                  value: '45',
                  icon: Icons.person_add_outlined,
                  iconColor: Colors.blue,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('StatCard fits in 360px screen (ratio 0.92) without RenderFlex overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.92,
              children: const [
                StatCard(
                  title: 'ينتهي قريباً (7 أيام)',
                  value: '128',
                  icon: Icons.warning_amber_rounded,
                  iconColor: Colors.orange,
                ),
                StatCard(
                  title: 'إجمالي المصروفات',
                  value: '15,500 ج.م',
                  icon: Icons.trending_down_rounded,
                  iconColor: Colors.red,
                ),
                StatCard(
                  title: 'صافي التدفق النقدي',
                  value: '42,000 ج.م',
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: Colors.green,
                ),
                StatCard(
                  title: 'أرصدة غير مدفوعة',
                  value: '1,250 ج.م',
                  icon: Icons.money_off_rounded,
                  iconColor: Colors.orange,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('StatCard fits with 1.25x text scaling without RenderFlex overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.25),
          ),
          child: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.92,
                children: const [
                  StatCard(
                    title: 'ينتهي قريباً (7 أيام)',
                    value: '128',
                    icon: Icons.warning_amber_rounded,
                    iconColor: Colors.orange,
                  ),
                  StatCard(
                    title: 'إجمالي المصروفات',
                    value: '15,500 ج.م',
                    icon: Icons.trending_down_rounded,
                    iconColor: Colors.red,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('StatCard works unconstrained in single Column without crashing', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  StatCard(
                    title: 'أعضاء مسجلون هذا الشهر',
                    value: '45',
                    icon: Icons.person_add_outlined,
                    iconColor: Colors.blue,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
