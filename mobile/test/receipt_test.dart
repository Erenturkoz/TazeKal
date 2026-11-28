import 'package:flutter_test/flutter_test.dart';
import 'package:taze_kal/domain/receipt.dart';

void main() {
  test(
    'Turkish receipt removes totals, payment, tax and prices, preserving package size',
    () {
      final items = parseReceipt('''FİŞ NO: 123
TARİH: 25.10.2026
SÜT 1 L %1 *42,50
2 x YOĞURT 500G 80,00
PİRİNÇ 1 KG 59,90 TL
TOPLAM 182,40
KDV 2,00
KREDİ KARTI 182,40
TEŞEKKÜRLER
2 x 12,50
0532 123 45 67''');
      expect(items.map((e) => e.name), [
        'SÜT 1 L',
        'YOĞURT 500G',
        'PİRİNÇ 1 KG',
      ]);
      expect(items[1].quantity, '2 adet');
    },
  );
  test('Repeated items remain separate and plain product text works', () {
    final items = parseReceipt('Süt\r\nSüt\nPirinç\n');
    expect(items.map((e) => e.name), ['Süt', 'Süt', 'Pirinç']);
    expect(parseReceipt('TOPLAM 12,00\n12,00\n'), isEmpty);
  });

  test('Sample receipt keeps only the 13 products', () {
    _expectSampleProducts(parseReceipt(_sampleRows));
  });

  test('Sample receipt read as separate columns keeps only products', () {
    _expectSampleProducts(parseReceipt(_sampleColumns));
  });

  test('Store, address and footer lines are dropped without a date line', () {
    final items = parseReceipt('''ÖRNEK MARKET
Deneme Mah. Test Sok. No:1
Atatürk Cad. No: 12/3
ÇANKAYA / ANKARA
Tel: 0312 123 45 67
V.D. ÇANKAYA VKN 1234567890
ÖRNEK GIDA SAN. VE TİC. LTD. ŞTİ.
SÜT 1 L 32,50
EKMEK 15,00
www.ornekmarket.com.tr
İYİ GÜNLER DİLERİZ
MALİ DEĞERİ YOKTUR''');
    expect(items.map((e) => e.name), ['SÜT 1 L', 'EKMEK']);
  });

  test('Bottom-dated receipt keeps items above the date', () {
    final items = parseReceipt('''SÜT 1 L
EKMEK
DOMATES
27.11.2026 18:42''');
    expect(items.map((e) => e.name), ['SÜT 1 L', 'EKMEK', 'DOMATES']);
  });
}

const _products = [
  'TAM YAĞLI SÜT 1 L',
  'BEYAZ PEYNİR 500 G',
  'YOĞURT 1 KG',
  'YUMURTA 10 LU',
  'TAVUK GÖĞÜS 1 KG',
  'DANA KIYMA 500 G',
  'DOMATES',
  'MUZ',
  'MAYDANOZ',
  'TEREYAĞI 250 G',
  'EKMEK',
  'PİRİNÇ 1 KG',
  'MAKARNA 500 G',
];

void _expectSampleProducts(List<ReceiptItem> items) {
  expect(items.map((e) => e.name), _products);
  expect(items[3].quantity, '2 adet');
  expect(
    items.where((e) => e.name != 'YUMURTA 10 LU').map((e) => e.quantity),
    everyElement('1 adet'),
  );
}

// Text of /fis-testi/ornek-fis.png, one receipt row per line.
const _sampleRows = '''ÖRNEK MARKET
Deneme Mah. Test Sok. No:1
ÇANKAYA / ANKARA
TARİH: 27.11.2026 SAAT: 18:42
FİŞ NO: 0042
----------------------------------------
TAM YAĞLI SÜT 1 L %1 *32,50
BEYAZ PEYNİR 500 G %1 *149,90
YOĞURT 1 KG %1 *54,75
2 X YUMURTA 10 LU %1 *179,80
TAVUK GÖĞÜS 1 KG %1 *189,00
DANA KIYMA 500 G %1 *275,00
DOMATES %1 *42,30
MUZ %1 *61,20
MAYDANOZ %1 *12,50
TEREYAĞI 250 G %1 *124,90
EKMEK %1 *15,00
PİRİNÇ 1 KG %1 *68,50
MAKARNA 500 G %1 *24,95
----------------------------------------
TOPKDV *12,18
TOPLAM *1230,30
NAKİT *1230,30
TEŞEKKÜR EDERİZ
*** TEST AMAÇLI ÖRNEK FİŞ ***''';

// The same receipt as the phone's text recognizer often returns it: the
// name, VAT and price columns come back as separate blocks.
const _sampleColumns = '''ÖRNEK MARKET
Deneme Mah. Test Sok. No:1
ÇANKAYA / ANKARA
TARİH: 27.11.2026
SAAT: 18:42
FİŞ NO: 0042
TAM YAĞLI SÜT 1 L
BEYAZ PEYNİR 500 G
YOĞURT 1 KG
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
%1
%1
*32,50
*149,90
*54,75
*179,80
TOPKDV
TOPLAM
NAKİT
*12,18
*1230,30
*1230,30
TEŞEKKÜR EDERİZ
*** TEST AMAÇLI ÖRNEK FİŞ ***''';
