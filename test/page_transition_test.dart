import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/shared/utils/page_transitions.dart';

/// The home page, a `flutter_modular` route, moves away while a page opens
/// over it. If it stood still, the texts of both pages would overlap.
class _HomeModule extends Module {
  @override
  void routes(RouteManager r) {
    r.child(
      '/',
      child: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('upper')),
              ),
            ),
            child: const Text('home'),
          ),
        ),
      ),
    );
  }
}

void main() {
  tearDown(Modular.destroy);

  testWidgets(
    'the home page moves when a page opens and closes over it',
    (tester) async {
      await tester.pumpWidget(
        ModularApp(
          module: _HomeModule(),
          child: Builder(
            builder: (_) => MaterialApp.router(
              theme: ThemeData(pageTransitionsTheme: appPageTransitions),
              routerConfig: Modular.routerConfig,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final home = find.text('home');
      final start = tester.getTopLeft(home);

      await tester.tap(home);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getTopLeft(home).dx, lessThan(start.dx));

      await tester.pumpAndSettle();
      expect(find.text('upper'), findsOneWidget);
      Navigator.of(tester.element(find.text('upper'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getTopLeft(home).dx, lessThan(start.dx));

      await tester.pumpAndSettle();
      expect(tester.getTopLeft(home), start);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
