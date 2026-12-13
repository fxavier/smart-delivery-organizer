import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/widgets/date_format.dart';
import '../../../core/widgets/status_chip.dart';
import '../../buildings/domain/building.dart';
import '../domain/floor.dart';
import '../domain/parcel.dart';
import '../domain/parcel_status_rules.dart';
import 'parcel_confirmation_screen.dart';
import 'parcel_details_cubit.dart';

class ParcelDetailsScreen extends StatelessWidget {
  const ParcelDetailsScreen({super.key});

  /// Production entry for [Routes.parcelDetails] (argument: parcel id).
  static Widget create(String parcelId) => BlocProvider(
    create:
        (_) => ParcelDetailsCubit(
          parcelId: parcelId,
          parcels: getIt(),
          buildings: getIt(),
        )..load(),
    child: const ParcelDetailsScreen(),
  );

  static String _actionLabel(ParcelStatus s) => switch (s) {
    ParcelStatus.delivered => 'Marcar entregue',
    ParcelStatus.failed => 'Marcar falhada',
    ParcelStatus.outForDelivery => 'Em distribuição',
    ParcelStatus.returned => 'Devolvida',
    ParcelStatus.pending => 'Voltar a pendente',
  };

  static IconData _actionIcon(ParcelStatus s) => switch (s) {
    ParcelStatus.delivered => Icons.check_circle,
    ParcelStatus.failed => Icons.cancel_outlined,
    ParcelStatus.outForDelivery => Icons.local_shipping_outlined,
    ParcelStatus.returned => Icons.keyboard_return,
    ParcelStatus.pending => Icons.undo,
  };

  Future<void> _changeStatus(
    BuildContext context,
    Parcel parcel,
    ParcelStatus target,
  ) async {
    final cubit = context.read<ParcelDetailsCubit>();
    final confirm = switch (target) {
      ParcelStatus.pending => (
        title: 'Voltar a pendente?',
        body:
            'A encomenda está marcada como '
            '"${parcelStatusLabel(parcel.status)}". Use esta opção apenas '
            'para corrigir um engano; a encomenda volta à lista de '
            'pendentes.',
        action: 'Voltar a pendente',
      ),
      ParcelStatus.returned => (
        title: 'Marcar como devolvida?',
        body:
            'A encomenda sai da distribuição e é devolvida ao remetente. '
            'Se marcar por engano, pode voltar a pendente.',
        action: 'Marcar devolvida',
      ),
      _ => null,
    };
    if (confirm != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(confirm.title),
              content: Text(confirm.body),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(confirm.action),
                ),
              ],
            ),
      );
      if (ok != true) return;
    }
    await cubit.updateStatus(target);
  }

  Future<void> _edit(BuildContext context, Parcel parcel) async {
    final cubit = context.read<ParcelDetailsCubit>();
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ParcelConfirmationScreen.edit(parcel)),
    );
    if (changed == true) await cubit.load();
  }

  Future<void> _reassign(BuildContext context, Parcel parcel) async {
    final cubit = context.read<ParcelDetailsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final List<Building> list;
    try {
      list = await cubit.buildings();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível carregar os prédios.')),
      );
      return;
    }
    if (!context.mounted) return;
    // Wrapped so that "Nenhum" (null) differs from a dismissed sheet.
    final choice = await showModalBottomSheet<({String? id})>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder:
          (ctx) => SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  const ListTile(title: Text('Alterar prédio')),
                  ListTile(
                    leading: const Icon(Icons.call_split),
                    title: const Text('Nenhum (separar)'),
                    selected: parcel.buildingId == null,
                    onTap: () => Navigator.pop(ctx, (id: null)),
                  ),
                  for (final b in list)
                    ListTile(
                      leading: const Icon(Icons.apartment),
                      title: Text('${b.street} ${b.buildingNumber}'),
                      subtitle: Text(
                        [
                          '${b.postalCode} ${b.city}',
                          if (b.entrance != null) 'Entrada ${b.entrance}',
                        ].join(' · '),
                      ),
                      selected: b.id == parcel.buildingId,
                      onTap: () => Navigator.pop(ctx, (id: b.id)),
                    ),
                ],
              ),
            ),
          ),
    );
    if (choice == null || choice.id == parcel.buildingId) return;
    await cubit.reassignBuilding(choice.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ParcelDetailsCubit, ParcelDetailsState>(
      listenWhen: (a, b) => b.error != null && a.error != b.error,
      listener:
          (context, state) => ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.error!.message))),
      builder: (context, state) {
        final parcel = state.parcel;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Encomenda'),
            actions: [
              if (parcel != null)
                IconButton(
                  tooltip: 'Editar',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: state.busy ? null : () => _edit(context, parcel),
                ),
            ],
          ),
          body:
              state.loading
                  ? const Center(child: CircularProgressIndicator())
                  : parcel == null
                  ? Center(child: Text(state.error?.message ?? ''))
                  : _body(context, state, parcel),
        );
      },
    );
  }

  Widget _body(BuildContext context, ParcelDetailsState state, Parcel p) {
    final text = Theme.of(context).textTheme;
    final actions = allowedStatusChanges(p.status);
    Widget row(String label, String? value) => ListTile(
      dense: true,
      title: Text(label, style: text.labelMedium),
      subtitle: Text(value ?? '—', style: text.bodyLarge),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text(p.recipientName, style: text.titleLarge)),
            StatusChip(p.status),
          ],
        ),
        if (p.requiresReview)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ReviewBadge(label: 'Requer revisão'),
            ),
          ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              row('Morada', '${p.street} ${p.buildingNumber}'),
              row('Código postal e localidade', '${p.postalCode} ${p.city}'),
              row('Bairro', p.neighbourhood),
              row('Piso', floorLabel(p.floor)),
              row('Porta / Lado', p.apartment),
              row('Entrada', p.entrance),
              row(
                'Prédio',
                p.buildingId == null ? 'Sem prédio associado' : 'Associado',
              ),
            ],
          ),
        ),
        Card(
          child: Column(
            children: [
              row('Número de seguimento', p.trackingNumber),
              row('Digitalizada em', formatDateTime(p.scannedAt)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final target in actions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child:
                target == ParcelStatus.delivered
                    ? FilledButton.icon(
                      onPressed:
                          state.busy
                              ? null
                              : () => _changeStatus(context, p, target),
                      icon: Icon(_actionIcon(target)),
                      label: Text(_actionLabel(target)),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    )
                    : OutlinedButton.icon(
                      onPressed:
                          state.busy
                              ? null
                              : () => _changeStatus(context, p, target),
                      icon: Icon(_actionIcon(target)),
                      label: Text(_actionLabel(target)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
          ),
        TextButton.icon(
          onPressed: state.busy ? null : () => _reassign(context, p),
          icon: const Icon(Icons.apartment),
          label: const Text('Alterar prédio'),
        ),
      ],
    );
  }
}
