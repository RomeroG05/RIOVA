import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/chunky_button.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/pressable.dart';
import '../../data/models/explorer.dart';
import '../../core/widgets/two_column_grid.dart';
import '../../viewmodels/create_explorer_view_model.dart';

/// Pantalla "Crear explorador" (Pasaporte de aventura).
class CreateExplorerScreen extends ConsumerStatefulWidget {
  const CreateExplorerScreen({super.key});

  @override
  ConsumerState<CreateExplorerScreen> createState() =>
      _CreateExplorerScreenState();
}

class _CreateExplorerScreenState extends ConsumerState<CreateExplorerScreen>
    with SingleTickerProviderStateMixin {
  final _name = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late final CreateExplorerViewModel _vm = ref.read(
    createExplorerProvider.notifier,
  );

  /// Pulso del botón cuando se "enciende" al escribir un nombre válido.
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  bool _canStart = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(_onNameChanged);
  }

  void _onNameChanged() {
    final ok = CreateExplorerViewModel.validateName(_name.text) == null;
    if (ok && !_canStart && !AppMotion.reduced(context)) {
      _pop.forward(from: 0);
      HapticFeedback.selectionClick();
    }
    if (ok != _canStart) setState(() => _canStart = ok);
  }

  @override
  void dispose() {
    _name.dispose();
    _pop.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    final created = await _vm.submit(_name.text);
    if (created && mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(createExplorerProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              EntranceFade(
                child: Text(
                  '¡Crea tu Perfil!',
                  textAlign: TextAlign.center,
                  style: t.displaySmall,
                ),
              ),
              const SizedBox(height: 20),
              const _Label(
                icon: Icons.pets_rounded,
                text: 'Elige tu avatar animal',
              ),
              const SizedBox(height: 12),
              TwoColumnGrid(
                spacing: 12,
                runSpacing: 10,
                children: [
                  for (final (i, a) in ExplorerAvatar.values.indexed)
                    EntranceFade(
                      index: 2 + i,
                      child: AvatarCard(
                        avatar: a,
                        selected: a == form.avatar,
                        onTap: () {
                          if (a != form.avatar) HapticFeedback.lightImpact();
                          _vm.setAvatar(a);
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const _Label(
                icon: Icons.badge_outlined,
                text: 'Nombre de explorador/a',
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                // El teclado puede ignorar la sugerencia anterior (p. ej. el
                // teclado físico del emulador): se fuerza en el texto.
                inputFormatters: const [_CapitalizeWords()],
                maxLength: 16,
                textInputAction: TextInputAction.done,
                style: t.titleMedium,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Ej: Sofía',
                  counterText: '',
                  suffixIcon: Icon(Icons.edit_outlined, color: AppColors.teal),
                ),
                validator: CreateExplorerViewModel.validateName,
              ),
              const SizedBox(height: 14),
              const _Label(
                icon: Icons.cake_outlined,
                text: '¿Cuántos años tienes?',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final age in const [5, 6, 7, 8, 9]) ...[
                    Expanded(
                      child: _AgeChip(
                        label: age == 9 ? '9+' : '$age',
                        selected: form.age == age,
                        onTap: () => _vm.setAge(age),
                      ),
                    ),
                    if (age != 9) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              AnimatedBuilder(
                animation: _pop,
                builder: (context, child) => Transform.scale(
                  scale: 1 + 0.06 * math.sin(_pop.value * math.pi),
                  child: child,
                ),
                // Apagado hasta que haya nombre: el texto dice qué falta.
                child: ChunkyButton(
                  label: _canStart
                      ? '¡Comenzar Aventura!'
                      : 'Escribe tu nombre',
                  tone: ChunkyTone.teal,
                  trailing: _canStart
                      ? Icons.rocket_launch_outlined
                      : Icons.edit_outlined,
                  height: 60,
                  radius: 20,
                  onPressed: form.saving || !_canStart ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Colores propios de cada animal (tarjeta y pasaporte).
extension AvatarLook on ExplorerAvatar {
  /// Color de acento: bordes, íconos y textos destacados.
  Color get accent => switch (this) {
    ExplorerAvatar.oso =>
      AppColors.dark ? const Color(0xFFC49A84) : const Color(0xFF795548),
    ExplorerAvatar.condor =>
      AppColors.dark ? const Color(0xFF9DB3BF) : const Color(0xFF546E7A),
    ExplorerAvatar.nutria =>
      AppColors.dark ? AppColors.cyan : AppColors.cyanDark,
    ExplorerAvatar.tortuga =>
      AppColors.dark ? AppColors.green : AppColors.greenDark,
    ExplorerAvatar.rana =>
      AppColors.dark ? const Color(0xFFA5D86A) : const Color(0xFF558B2F),
    ExplorerAvatar.jaguar =>
      AppColors.dark ? const Color(0xFFF4B860) : const Color(0xFFB26A00),
    ExplorerAvatar.guacamayo =>
      AppColors.dark ? const Color(0xFFF2777C) : const Color(0xFFC62828),
    ExplorerAvatar.lobo =>
      AppColors.dark ? const Color(0xFFF0A070) : const Color(0xFFBF5B1E),
    ExplorerAvatar.mariposa =>
      AppColors.dark ? const Color(0xFFB39DDB) : const Color(0xFF6A3FB5),
    ExplorerAvatar.mono =>
      AppColors.dark ? const Color(0xFFBCAAA4) : const Color(0xFF6D4C41),
  };

  /// Fondo suave de la tarjeta.
  Color get soft => switch (this) {
    ExplorerAvatar.oso =>
      AppColors.dark ? const Color(0xFF3A2C25) : const Color(0xFFF5EAE3),
    ExplorerAvatar.condor =>
      AppColors.dark ? const Color(0xFF26333B) : const Color(0xFFE7EDF1),
    ExplorerAvatar.nutria =>
      AppColors.dark ? const Color(0xFF123D4D) : const Color(0xFFDDF4FC),
    ExplorerAvatar.tortuga =>
      AppColors.dark ? const Color(0xFF1C3F28) : const Color(0xFFE2F6E7),
    ExplorerAvatar.rana =>
      AppColors.dark ? const Color(0xFF2A3D1A) : const Color(0xFFEDF7DC),
    ExplorerAvatar.jaguar =>
      AppColors.dark ? const Color(0xFF3F3018) : const Color(0xFFFFF2D9),
    ExplorerAvatar.guacamayo =>
      AppColors.dark ? const Color(0xFF41201F) : const Color(0xFFFDE5E4),
    ExplorerAvatar.lobo =>
      AppColors.dark ? const Color(0xFF412A1C) : const Color(0xFFFCEBDF),
    ExplorerAvatar.mariposa =>
      AppColors.dark ? const Color(0xFF2E2445) : const Color(0xFFF0E8FB),
    ExplorerAvatar.mono =>
      AppColors.dark ? const Color(0xFF35291F) : const Color(0xFFF1EAE4),
  };
}

class _Label extends StatelessWidget {
  const _Label({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 22, color: AppColors.teal),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Tarjeta seleccionable de avatar animal. Se reutiliza en "Cambiar avatar".
class AvatarCard extends StatelessWidget {
  const AvatarCard({
    super.key,
    required this.avatar,
    required this.selected,
    required this.onTap,
  });

  final ExplorerAvatar avatar;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final d = AppMotion.of(context, AppMotion.fast);
    final accent = avatar.accent;
    return Pressable(
      semanticLabel: '${avatar.label}${selected ? ', seleccionado' : ''}',
      onTap: onTap,
      child: AnimatedContainer(
        duration: d,
        curve: AppMotion.easeOut,
        padding: const EdgeInsets.fromLTRB(10, 12, 8, 12),
        decoration: BoxDecoration(
          // Cada animal tiene su color; el elegido lo muestra más intenso.
          color: selected
              ? avatar.soft
              : Color.lerp(AppColors.surfaceTint, avatar.soft, 0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? accent : accent.withValues(alpha: 0.22),
            width: selected ? 2.5 : 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedScale(
                  scale: selected ? 1.1 : 1,
                  duration: AppMotion.of(context, AppMotion.medium),
                  curve: AppMotion.playful,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? accent.withValues(alpha: 0.5)
                            : AppColors.surface,
                        width: 3,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      avatar.emoji,
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                ),
                Positioned(
                  right: -6,
                  top: -4,
                  child: AnimatedScale(
                    scale: selected ? 1 : 0.6,
                    duration: d,
                    curve: AppMotion.easeOut,
                    child: AnimatedOpacity(
                      opacity: selected ? 1 : 0,
                      duration: d,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    avatar.label,
                    style: t.titleSmall?.copyWith(height: 1.15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    avatar.habitat,
                    style: t.bodySmall?.copyWith(color: accent),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgeChip extends StatelessWidget {
  const _AgeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: '$label años',
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.green : AppColors.surfaceTint,
          borderRadius: BorderRadius.circular(18),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.green.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : const [],
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: selected ? AppColors.ink : AppColors.inkSoft),
        ),
      ),
    );
  }
}

/// Pone en mayúscula la primera letra de cada palabra del nombre
/// ("ana maría" → "Ana María"). No toca el resto de letras ni el cursor.
class _CapitalizeWords extends TextInputFormatter {
  const _CapitalizeWords();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = capitalizeWords(newValue.text);
    return text == newValue.text ? newValue : newValue.copyWith(text: text);
  }
}
