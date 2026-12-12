import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/router.dart';
import '../../../core/widgets/status_chip.dart';
import '../../parcels/domain/parcel.dart';
import '../domain/grouping/delivery_group.dart';
import 'delivery_groups_cubit.dart';

class DeliveryGroupsScreen extends StatelessWidget {
  const DeliveryGroupsScreen({super.key});

  /// Production entry for [Routes.groups].
  static Widget create() => BlocProvider(
    create:
        (_) => DeliveryGroupsCubit(
          batches: getIt(),
          parcels: getIt(),
          grouping: getIt(),
        ),
    child: const DeliveryGroupsScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DeliveryGroupsCubit>().state;
    final cubit = context.read<DeliveryGroupsCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Grupos de entrega')),
      body: switch (state.status) {
        GroupsStatus.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        GroupsStatus.noBatch => const Center(child: Text('Sem lote ativo.')),
        GroupsStatus.failure => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.errorMessage ?? '', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: cubit.retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
        GroupsStatus.ready => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                key: const Key('groups-search'),
                onChanged: cubit.search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Pesquisar destinatário, n.º de seguimento ou rua',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  _filter(cubit, state, null, 'Todas'),
                  for (final s in ParcelStatus.values)
                    _filter(cubit, state, s, parcelStatusLabel(s)),
                ],
              ),
            ),
            Expanded(
              child:
                  state.groups.isEmpty
                      ? Center(
                        child: Text(
                          state.totalParcels == 0
                              ? 'Ainda não há encomendas neste lote.'
                              : 'Nenhuma encomenda corresponde à pesquisa.',
                        ),
                      )
                      : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                        itemCount: state.groups.length,
                        itemBuilder:
                            (_, i) => _BuildingCard(group: state.groups[i]),
                      ),
            ),
          ],
        ),
      },
    );
  }

  Widget _filter(
    DeliveryGroupsCubit cubit,
    DeliveryGroupsState state,
    ParcelStatus? status,
    String label,
  ) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: FilterChip(
      label: Text(label),
      selected: state.statusFilter == status,
      onSelected: (_) => cubit.filterStatus(status),
    ),
  );
}

class _BuildingCard extends StatelessWidget {
  const _BuildingCard({required this.group});

  final BuildingGroup group;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final count = group.parcelCount;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(group.key),
        leading: Icon(
          group.buildingId == null ? Icons.help_outline : Icons.apartment,
        ),
        title: Text(group.addressLabel),
        subtitle: Row(
          children: [
            Text(count == 1 ? '1 encomenda' : '$count encomendas'),
            if (group.buildingId == null) ...[
              const SizedBox(width: 8),
              const Text('· sem prédio'),
            ],
            if (group.hasReview) ...[
              const SizedBox(width: 8),
              const ReviewBadge(),
            ],
          ],
        ),
        children: [
          for (final floor in group.floors) ...[
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(floor.label, style: text.labelLarge),
            ),
            for (final p in floor.parcels) _ParcelRow(parcel: p),
          ],
        ],
      ),
    );
  }
}

class _ParcelRow extends StatelessWidget {
  const _ParcelRow({required this.parcel});

  final Parcel parcel;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (parcel.apartment != null) parcel.apartment!,
      parcel.trackingNumber ?? 'Sem n.º de seguimento',
    ].join(' · ');
    return ListTile(
      dense: true,
      title: Row(
        children: [
          Flexible(child: Text(parcel.recipientName)),
          if (parcel.requiresReview) ...[
            const SizedBox(width: 6),
            const Icon(Icons.flag, size: 16),
          ],
        ],
      ),
      subtitle: Text(details),
      trailing: StatusChip(parcel.status),
      onTap:
          () => Navigator.pushNamed(
            context,
            Routes.parcelDetails,
            arguments: parcel.id,
          ),
    );
  }
}
