import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/place.dart';
import 'content_view_model.dart';
import 'explorer_view_model.dart';

/// Actividades de la ficha de un sector: la lista "Soy Guardián" y la
/// pregunta "¡Demuestra lo que aprendiste!".
@immutable
class PlaceActivityState {
  const PlaceActivityState({
    this.checked = const {},
    this.wrongOption,
    this.misses = 0,
  });

  /// Compromisos marcados de la lista.
  final Set<int> checked;

  /// Última opción incorrecta de la pregunta.
  final int? wrongOption;
  final int misses;
}

class PlaceActivityViewModel extends Notifier<PlaceActivityState> {
  PlaceActivityViewModel(this.placeId);

  final String placeId;

  @override
  PlaceActivityState build() => const PlaceActivityState();

  Place? get _place => ref.read(catalogProvider).placeById(placeId);

  /// Marca o desmarca el compromiso [i]. Al completar la lista devuelve el
  /// premio (vacío si ya se había ganado antes).
  RewardOutcome? toggleCheck(int i) {
    final checked = {...state.checked};
    checked.contains(i) ? checked.remove(i) : checked.add(i);
    state = PlaceActivityState(
      checked: checked,
      wrongOption: state.wrongOption,
      misses: state.misses,
    );
    final place = _place;
    final total = ref.read(catalogProvider).guardianActions.length;
    if (place == null || checked.length != total) return null;
    return ref.read(explorerProvider.notifier).completeChecklist(place);
  }

  /// Responde la pregunta del sector. Si acierta devuelve el premio (más
  /// gotitas si fue al primer intento); si no, `null`.
  RewardOutcome? answer(int option) {
    final place = _place;
    if (place == null) return null;
    if (option == place.quiz.answer) {
      return ref
          .read(explorerProvider.notifier)
          .answerQuiz(place, firstTry: state.misses == 0);
    }
    state = PlaceActivityState(
      checked: state.checked,
      wrongOption: option,
      misses: state.misses + 1,
    );
    return null;
  }
}

final placeActivityProvider = NotifierProvider.autoDispose
    .family<PlaceActivityViewModel, PlaceActivityState, String>(
      PlaceActivityViewModel.new,
    );
