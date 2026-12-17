import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riova/core/mascot/rio_mascot.dart';
import 'package:riova/data/models/explorer.dart';
import 'package:riova/data/models/game.dart';
import 'package:riova/features/games/game_host.dart';
import 'package:riova/features/games/games_hub_screen.dart';
import 'package:riova/features/map/widgets/map_filters.dart';
import 'package:riova/features/map/widgets/place_card.dart';
import 'package:riova/features/map/widgets/place_marker.dart';
import 'package:riova/viewmodels/content_view_model.dart';
import 'package:riova/features/home/home_screen.dart';
import 'package:riova/features/onboarding/create_explorer_screen.dart';
import 'package:riova/features/place/place_screen.dart';
import 'package:riova/features/profile/profile_screen.dart';

import 'support/test_app.dart';

Future<ProviderContainer> _pump(WidgetTester tester, Widget child) =>
    pumpNarrow(
      tester,
      child,
      deps: TestDeps(
        profile: testProfile,
        // Nivel 8: todos los minijuegos extra desbloqueados.
        progress: const ExplorerProgress(gotitas: 2200),
      ),
    );

void main() {
  for (final game in GameId.values) {
    testWidgets('${game.name}: partida y diálogo de salida sin desbordes', (
      tester,
    ) async {
      final container = await _pump(tester, GameHost(gameName: game.name));

      // La pantalla de inicio del juego es una lista perezosa: hay que
      // desplazarse hasta que el botón se construya.
      await tester.scrollUntilVisible(find.text('¡Jugar!'), 300);
      await tester.tap(find.text('¡Jugar!'));
      await tester.pump(const Duration(milliseconds: 600));

      // Botón atrás de la barra → confirmación.
      await tester.tap(find.bySemanticsLabel('Salir del juego'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('¿Salir del juego?'), findsOneWidget);

      // La mascota del diálogo conserva su tamaño (64 dp), no el del diálogo.
      final mascot = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(RioMascot),
      );
      final box = find
          .descendant(of: mascot, matching: find.byType(SizedBox))
          .first;
      expect(tester.getSize(box).width, 64);

      await tester.tap(find.text('Seguir jugando'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('¿Salir del juego?'), findsNothing);

      // Libera el estado de la partida: así se cancelan sus relojes antes
      // de que el test verifique que no quedan temporizadores pendientes.
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump();
    });
  }

  for (final (name, screen) in [
    ('Inicio', const Scaffold(body: HomeScreen())),
    ('Juegos', const Scaffold(body: GamesHubScreen())),
    ('Perfil', const Scaffold(body: ProfileScreen())),
    ('Crear perfil', const CreateExplorerScreen()),
    ('La Tebaida', const PlaceScreen(placeId: 'tebaida')),
  ]) {
    testWidgets('$name se ve completo en pantalla angosta', (tester) async {
      final container = await _pump(tester, screen);
      // Recorre toda la pantalla para construir cada sección.
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
        await tester.pump(const Duration(milliseconds: 200));
      }
      // En la ficha de un lugar, recorre también cada pestaña.
      final tabs = find.byType(Tab);
      for (var t = 1; t < tabs.evaluate().length; t++) {
        await tester.tap(tabs.at(t));
        await tester.pump(const Duration(milliseconds: 600));
        for (var i = 0; i < 6; i++) {
          await tester.drag(
            find.byType(Scrollable).hitTestable().last,
            const Offset(0, -500),
          );
          await tester.pump(const Duration(milliseconds: 200));
        }
      }
      // Libera el estado: cancela, p. ej., la consulta periódica de los
      // sensores del río en la ficha de un lugar.
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.pump();
    });
  }

  testWidgets('Mapa: tarjeta del lugar y zonas caben en pantalla angosta', (
    tester,
  ) async {
    final container = await _pump(
      tester,
      Consumer(
        builder: (context, ref, _) {
          final content = ref.watch(catalogProvider);
          final place = content.placeById('tebaida')!;
          return Scaffold(
            body: Column(
              children: [
                ZoneChips(value: null, onChanged: (_) {}),
                const Spacer(),
                PlaceCard(
                  place: place,
                  state: PlaceState.available,
                  me: null,
                  stop: content.stopNumber(place),
                  reward: content.economy.visit,
                  onClose: () {},
                  onLearnMore: () {},
                  onRegister: () {},
                ),
              ],
            ),
          );
        },
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ESCANEAR'), findsOneWidget);
    expect(find.text('Sur'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump();
  });
}
