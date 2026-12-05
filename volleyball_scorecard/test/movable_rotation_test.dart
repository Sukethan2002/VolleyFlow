import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:volleyball_scorecard/theme/app_theme.dart';
import 'package:volleyball_scorecard/widgets/movable_rotation_overlay.dart';

void main() {
  const key = ValueKey('movable-rotation-button');
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  Future<void> show(WidgetTester t, Size size, VoidCallback open) async {
    await t.binding.setSurfaceSize(size);
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: AppBar(title: const Text('Header')),
          bottomNavigationBar: const SizedBox(
            height: 90,
            child: Text('Footer'),
          ),
          body: MovableRotationOverlay(
            visible: true,
            onPressed: open,
            child: const SizedBox.expand(child: Text('Live scoring')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  void insideBody(WidgetTester t) {
    final button = t.getRect(find.byKey(key));
    final area = t.getRect(find.byType(MovableRotationOverlay));
    expect(button.left, greaterThanOrEqualTo(area.left));
    expect(button.top, greaterThanOrEqualTo(area.top));
    expect(button.right, lessThanOrEqualTo(area.right));
    expect(button.bottom, lessThanOrEqualTo(area.bottom));
  }

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1280, 800),
  ]) {
    testWidgets(
      'free drag stays inside header/footer boundaries on $size; tap opens',
      (t) async {
        var opened = 0;
        await show(t, size, () => opened++);
        final start = t.getTopLeft(find.byKey(key));
        await t.drag(find.byKey(key), const Offset(-85, -120));
        await t.pumpAndSettle();
        final moved = t.getTopLeft(find.byKey(key));
        expect(moved.dx, lessThan(start.dx));
        expect(moved.dy, lessThan(start.dy));
        expect(opened, 0);
        for (final delta in [
          const Offset(-3000, -3000),
          const Offset(3000, 3000),
        ]) {
          await t.drag(find.byKey(key), delta);
          await t.pumpAndSettle();
          insideBody(t);
        }
        await t.tap(find.byTooltip('Rotation'));
        await t.pumpAndSettle();
        expect(opened, 1);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'position persists on reopening and adapts to a different orientation',
    (t) async {
      await show(t, const Size(390, 844), () {});
      await t.drag(find.byKey(key), const Offset(-120, -300));
      await t.pumpAndSettle();
      final moved = t.getTopLeft(find.byKey(key));
      final saved =
          jsonDecode(
                (await SharedPreferencesAsync().getString(
                  'rotation_button_position_v1',
                ))!,
              )
              as Map;
      expect(saved['x'], inExclusiveRange(0, 1));
      expect(saved['y'], inExclusiveRange(0, 1));
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      await show(t, const Size(390, 844), () {});
      expect(t.getTopLeft(find.byKey(key)).dx, closeTo(moved.dx, 0.01));
      expect(t.getTopLeft(find.byKey(key)).dy, closeTo(moved.dy, 0.01));
      await t.binding.setSurfaceSize(const Size(844, 390));
      await t.pumpAndSettle();
      insideBody(t);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'keyboard and narrow window keep the button reachable; corrupt preference is ignored',
    (t) async {
      await SharedPreferencesAsync().setString(
        'rotation_button_position_v1',
        '{invalid',
      );
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetViewInsets);
      await show(t, const Size(320, 568), () {});
      t.view.viewInsets = const FakeViewPadding(bottom: 260);
      await t.pumpAndSettle();
      insideBody(t);
      expect(t.getRect(find.byKey(key)).bottom, lessThanOrEqualTo(308));
      t.view.viewInsets = const FakeViewPadding();
      await t.binding.setSurfaceSize(const Size(80, 260));
      await t.pumpAndSettle();
      insideBody(t);
      expect(t.takeException(), isNull);
    },
  );
}
