import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/explorer.dart';
import 'explorer_view_model.dart';

/// Formulario "Crear explorador" (pasaporte de aventura).
@immutable
class CreateExplorerState {
  const CreateExplorerState({
    this.avatar = ExplorerAvatar.oso,
    this.age = 7,
    this.saving = false,
  });

  final ExplorerAvatar avatar;
  final int age;
  final bool saving;

  CreateExplorerState copyWith({
    ExplorerAvatar? avatar,
    int? age,
    bool? saving,
  }) => CreateExplorerState(
    avatar: avatar ?? this.avatar,
    age: age ?? this.age,
    saving: saving ?? this.saving,
  );
}

class CreateExplorerViewModel extends Notifier<CreateExplorerState> {
  static const minNameLength = 2;

  @override
  CreateExplorerState build() => const CreateExplorerState();

  /// Mensaje de error del nombre, o `null` si es válido.
  static String? validateName(String? name) =>
      (name == null || name.trim().length < minNameLength)
      ? '¡Escribe tu nombre para tu pasaporte!'
      : null;

  void setAvatar(ExplorerAvatar avatar) =>
      state = state.copyWith(avatar: avatar);

  void setAge(int age) => state = state.copyWith(age: age);

  /// Crea el perfil. Devuelve `false` si el nombre no es válido o ya se está
  /// guardando.
  Future<bool> submit(String name) async {
    if (state.saving || validateName(name) != null) return false;
    state = state.copyWith(saving: true);
    await ref
        .read(explorerProvider.notifier)
        .createProfile(
          ExplorerProfile(
            name: name.trim(),
            avatar: state.avatar,
            age: state.age,
          ),
        );
    return true;
  }
}

final createExplorerProvider =
    NotifierProvider.autoDispose<CreateExplorerViewModel, CreateExplorerState>(
      CreateExplorerViewModel.new,
    );
