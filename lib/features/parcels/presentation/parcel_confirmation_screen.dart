import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/router.dart';
import '../../scanning/domain/scan_draft.dart';
import '../domain/parcel.dart';
import 'parcel_confirmation_cubit.dart';
import 'parcel_form.dart';

/// Confirms a scanned parcel, or edits an existing one (same form).
class ParcelConfirmationScreen extends StatelessWidget {
  const ParcelConfirmationScreen({super.key});

  /// Production entry for [Routes.confirmParcel] (argument: ScanDraft).
  static Widget create(ScanDraft scan) => BlocProvider(
    create:
        (_) => ParcelConfirmationCubit.create(
          scan: scan,
          parcels: getIt(),
          batches: getIt(),
        ),
    child: const ParcelConfirmationScreen(),
  );

  /// Production entry for editing; pops `true` when saved.
  static Widget edit(Parcel parcel) => BlocProvider(
    create:
        (_) => ParcelConfirmationCubit.edit(parcel: parcel, parcels: getIt()),
    child: const ParcelConfirmationScreen(),
  );

  void _onState(BuildContext context, ParcelConfirmationState state) {
    if (state.status != ConfirmationStatus.saved) return;
    final messenger = ScaffoldMessenger.of(context);
    if (state.isEdit) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Alterações guardadas')),
      );
      Navigator.pop(context, true);
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('Encomenda guardada')),
      );
      Navigator.pushReplacementNamed(context, Routes.scanner);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ParcelConfirmationCubit, ParcelConfirmationState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: _onState,
      builder: (context, state) {
        final saving = state.status == ConfirmationStatus.saving;
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              state.isEdit ? 'Editar encomenda' : 'Confirmar encomenda',
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (state.hasExtractionWarnings)
                _Banner(
                  icon: Icons.warning_amber_rounded,
                  color: scheme.tertiaryContainer,
                  onColor: scheme.onTertiaryContainer,
                  title: 'Verifique os dados lidos da etiqueta.',
                  lines: state.generalWarnings,
                ),
              if (state.failure case final failure?)
                _Banner(
                  icon: Icons.error_outline,
                  color: scheme.errorContainer,
                  onColor: scheme.onErrorContainer,
                  title: failure.message,
                ),
              const ParcelForm(),
              if (state.rawText case final raw? when raw.isNotEmpty)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  child: ExpansionTile(
                    title: const Text('Texto original (OCR)'),
                    childrenPadding: const EdgeInsets.all(16),
                    expandedAlignment: Alignment.centerLeft,
                    children: [SelectableText(raw)],
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed:
                    saving
                        ? null
                        : () => context.read<ParcelConfirmationCubit>().save(),
                icon:
                    saving
                        ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.check),
                label: Text(
                  state.isEdit ? 'Guardar alterações' : 'Confirmar e guardar',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.color,
    required this.onColor,
    required this.title,
    this.lines = const [],
  });

  final IconData icon;
  final Color color;
  final Color onColor;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: onColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: onColor),
                  ),
                  for (final l in lines)
                    Text(l, style: TextStyle(color: onColor)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
