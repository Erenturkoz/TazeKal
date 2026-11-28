import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taze_kal/app.dart';
import 'package:taze_kal/design/taze_motion.dart';
import 'package:taze_kal/domain/product.dart';
import 'mobile_flow_test.dart' show MemoryRepository, FakeNotifications;

class _FailingSaves extends MemoryRepository {
  bool fail = false;
  @override
  Future<void> save(Product product) async {
    if (fail) throw StateError('disk full');
    return super.save(product);
  }
}

Future<void> _stock(MemoryRepository repo) async {
  final now = calendarDay(DateTime.now());
  for (final (name, days) in [('Süt', 1), ('Peynir', 6)]) {
    await repo.save(
      Product(
        id: name,
        name: name,
        quantity: '1 paket',
        location: 'Buzdolabı',
        purchasedAt: now,
        expiresAt: addCalendarDays(now, days),
      ),
    );
  }
}

double _rowSize(WidgetTester tester, String name) => tester
    .widget<SizeTransition>(
      find
          .ancestor(of: find.text(name), matching: find.byType(SizeTransition))
          .first,
    )
    .sizeFactor
    .value;

void main() {
  testWidgets('Consumed row folds away before it leaves the list', (
    tester,
  ) async {
    final repo = MemoryRepository();
    await _stock(repo);
    await tester.pumpWidget(
      TazeKalApp(repository: repo, notifications: FakeNotifications()),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Süt: tükettim'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Süt: tükettim'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    final mid = _rowSize(tester, 'Süt');
    expect(mid, greaterThan(0));
    expect(mid, lessThan(1));
    await tester.pumpAndSettle();
    expect(repo.rows['Süt']!.status, 'consumed');
    expect(find.text('Süt'), findsNothing);
    expect(_rowSize(tester, 'Peynir'), 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A failed consume brings the row back', (tester) async {
    final repo = _FailingSaves();
    await _stock(repo);
    repo.fail = true;
    await tester.pumpWidget(
      TazeKalApp(repository: repo, notifications: FakeNotifications()),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Süt: tükettim'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Süt: tükettim'));
    await tester.pumpAndSettle();
    expect(repo.rows['Süt']!.status, 'active');
    expect(find.text('İşlem tamamlanamadı. Lütfen tekrar dene.'), findsOne);
    expect(_rowSize(tester, 'Süt'), 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Reduced motion turns transitions into instant changes', (
    tester,
  ) async {
    late Widget transition;
    const page = SizedBox(key: Key('page'));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(
            builder: (context) {
              transition = const TazePageTransitionsBuilder().buildTransitions(
                MaterialPageRoute<void>(builder: (_) => page),
                context,
                const AlwaysStoppedAnimation(.3),
                const AlwaysStoppedAnimation(0),
                page,
              );
              return const AnimatedCount(4);
            },
          ),
        ),
      ),
    );
    expect(identical(transition, page), isTrue);
    expect(find.byType(AnimatedSwitcher), findsNothing);
    expect(find.text('4'), findsOneWidget);
  });
}
