// Run with `flutter test tool/receipt_preview_test.dart`.
// Renders the receipt review screen for the sample receipt into
// design/previews/fis-kontrol*.png.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taze_kal/design/taze_theme.dart';
import 'package:taze_kal/screens/receipt_screen.dart';
import 'package:taze_kal/services/receipt_scanner.dart';

class _NoScanner implements ReceiptScanner {
  @override
  Future<String?> scan(ReceiptSource source) async => null;
  @override
  Future<String?> recover() async => null;
}

// The sample receipt as the phone's text recognizer returns it.
const sample = '''ÖRNEK MARKET
Deneme Mah. Test Sok. No:1
ÇANKAYA / ANKARA
TARİH: 27.11.2026
SAAT: 18:42
FİŞ NO: 0042
TAM YAĞLI SÜT 1 L
YOĞURT 1 KG
BEYAZ PEYNİR 500 G
2 X YUMURTA 10 LU
TAVUK GÖĞÜS 1 KG
DANA KIYMA 500 G
DOMATES
MUZ
MAYDANOZ
TEREYAĞI 250 G
EKMEK
PİRİNÇ 1 KG
MAKARNA 500 G
%1
*32,50
TOPKDV
TOPLAM
NAKİT
TEŞEKKÜR EDERİZ
*** TEST AMAÇLI ÖRNEK FİŞ ***''';

void main() {
  testWidgets('Render receipt review preview', (tester) async {
    final config = File('.dart_tool/package_config.json').absolute;
    final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
    final flutterPackage = packages.firstWhere((p) => p['name'] == 'flutter');
    final sdk = Directory.fromUri(
      config.uri.resolve(flutterPackage['rootUri'] as String),
    ).parent.parent.path;
    final fontDir = Directory('$sdk/bin/cache/artifacts/material_fonts');
    File font(String name) => fontDir.listSync().whereType<File>().firstWhere(
      (f) => f.uri.pathSegments.last.toLowerCase() == name,
    );
    final fonts = FontLoader('Roboto');
    for (final n in [
      'roboto-regular.ttf',
      'roboto-bold.ttf',
      'roboto-medium.ttf',
    ]) {
      fonts.addFont(
        Future.value(ByteData.sublistView(font(n).readAsBytesSync())),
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
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();

    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull, reason: name);
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('design/previews/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    for (final dark in [false, true]) {
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: TazeTheme.create(dark ? Brightness.dark : Brightness.light),
            locale: const Locale('tr'),
            supportedLocales: const [Locale('tr')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: ReceiptScreen(
              key: UniqueKey(),
              scanner: _NoScanner(),
              initialText: sample,
              onSave: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ürün listesini hazırla'));
      await tester.pumpAndSettle();
      await capture(dark ? 'fis-kontrol-koyu' : 'fis-kontrol');
    }
  });
}
