import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riova/data/models/explorer.dart';
import 'package:riova/features/games/games_hub_screen.dart';
import 'package:riova/viewmodels/rules/day_key.dart';

import 'support/test_app.dart';

void main() {
  testWidgets(
    'con la misión cumplida recomienda un juego sin ganar, no "Jugar otra vez"',
    (tester) async {
      final today = dayKey(DateTime.now());
      await pumpWithDeps(
        tester,
        const Scaffold(body: GamesHubScreen()),
        deps: TestDeps(
          profile: testProfile,
          progress: ExplorerProgress(
            gotitas: 55,
            completedGames: const {'rescata'},
            missionAccepted: today,
            missionCompleted: today,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text('Misión de hoy cumplida · ¡Mañana hay otra!'),
        findsOneWidget,
      );
      expect(find.text('SIGUIENTE AVENTURA'), findsOneWidget);
      expect(find.text('Jugar otra vez'), findsNothing);

      await tester.pumpWidget(const SizedBox());
    },
  );
}
