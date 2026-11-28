// Run with `flutter test tool/motion_preview_test.dart`.
// Records frames of the main animations into build/motion/<clip>/NNN.png so
// they can be joined into a GIF. Preview data stays in memory.
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taze_kal/app.dart';
import 'package:taze_kal/domain/product.dart';
import '../test/mobile_flow_test.dart' show MemoryRepository, FakeNotifications;

void main() {
  testWidgets('Record animation frames', (tester) async {
    final config = File('.dart_tool/package_config.json').absolute;
    final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
    final flutterPackage = packages.firstWhere((p) => p['name'] == 'flutter');
    final sdk = Directory.fromUri(
      config.uri.resolve(flutterPackage['rootUri'] as String),
    ).parent.parent.path;
    // SDK sürümüne göre dosya adları büyük/küçük harf farklı olabilir.
    final fontDir = Directory('$sdk/bin/cache/artifacts/material_fonts');
    File font(String name) => fontDir.listSync().whereType<File>().firstWhere(
      (f) => f.uri.pathSegments.last.toLowerCase() == name,
    );
    final fonts = FontLoader('Roboto');
    for (final name in [
      'roboto-regular.ttf',
      'roboto-bold.ttf',
      'roboto-medium.ttf',
    ]) {
      fonts.addFont(
        Future.value(ByteData.sublistView(font(name).readAsBytesSync())),
      );
    }
    await fonts.load();
    // Astryx Matcha gövde fontu: uygulamayla gelen DM Sans.
    final dmSans = FontLoader('DM Sans');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      dmSans.addFont(
        Future.value(
          ByteData.sublistView(File('fonts/DMSans-$w.ttf').readAsBytesSync()),
        ),
      );
    }
    await dmSans.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            font('materialicons-regular.otf').readAsBytesSync(),
          ),
        ),
      );
    await icons.load();
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = calendarDay(DateTime.now());
    final repo = MemoryRepository();
    for (final (name, quantity, location, days) in [
      ('Günlük süt', '1 litre', 'Buzdolabı', 1),
      ('Avokado', '2 adet', 'Buzdolabı', 2),
      ('Yoğurt', '500 g', 'Buzdolabı', 4),
      ('Baldo pirinç', '1 kg', 'Kiler', 200),
      ('Bezelye', '450 g', 'Dondurucu', 120),
    ]) {
      await repo.save(
        Product(
          id: name,
          name: name,
          quantity: quantity,
          location: location,
          purchasedAt: addCalendarDays(now, -3),
          expiresAt: addCalendarDays(now, days),
        ),
      );
    }
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: TazeKalApp(repository: repo, notifications: FakeNotifications()),
      ),
    );
    await tester.pumpAndSettle();

    var frame = 0;
    Future<void> grab(String clip) async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(
          'build/motion/$clip/${(frame++).toString().padLeft(3, '0')}.png',
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    // Records [ms] of animation at ~30 fps, with a short still before/after.
    Future<void> record(
      String clip,
      Future<void> Function() action, {
      int ms = 600,
    }) async {
      frame = 0;
      for (var i = 0; i < 6; i++) {
        await grab(clip);
      }
      await action();
      for (var t = 0; t < ms; t += 33) {
        await tester.pump(const Duration(milliseconds: 33));
        await grab(clip);
      }
      await tester.pumpAndSettle();
      for (var i = 0; i < 10; i++) {
        await grab(clip);
      }
    }

    // 1. Storage tab: selected surface slides in, list settles.
    await record('depolama-sekmesi', () async {
      await tester.tap(find.text('Kiler').first);
      await tester.pump();
    });
    await tester.tap(find.text('Tümü').first);
    await tester.pumpAndSettle();

    // 2. Consume: tick fills, row folds, counts roll.
    await record('tukettim', () async {
      await tester.tap(find.byTooltip('Günlük süt: tükettim'));
      await tester.pump();
    }, ms: 700);

    // 3. Page push and pop: product form.
    await record('sayfa-gecisi', () async {
      await tester.tap(find.text('Avokado'));
      await tester.pump();
    }, ms: 450);
    await record('sayfa-gecisi-form', () async {
      await tester.tap(find.text('Düzenle'));
      await tester.pump();
    }, ms: 450);
    await record('sayfa-geri', () async {
      Navigator.of(tester.element(find.text('Ürünü düzenle'))).pop();
      await tester.pump();
    }, ms: 450);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    debugDisableShadows = true;
  });
}
