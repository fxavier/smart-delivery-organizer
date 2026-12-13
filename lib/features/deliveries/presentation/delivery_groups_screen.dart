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
                  hintText: 'Pesquisar destinatário, n.º, rua ou bairro',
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
                            (_, i) => _AreaSection(area: state.groups[i]),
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

String _count(int n, String one, String many) => n == 1 ? '1 $one' : '$n $many';

/// Bairro (or postal zone) header followed by its street cards.
class _AreaSection extends StatelessWidget {
  const _AreaSection({required this.area});

  final AreaGroup area;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final icon = switch (area.kind) {
      AreaKind.neighbourhood => Icons.holiday_village_outlined,
      AreaKind.postalZone => Icons.markunread_mailbox_outlined,
      AreaKind.unknown => Icons.help_outline,
    };
    final facts = [
      if (area.city.isNotEmpty) area.city,
      _count(area.streets.length, 'rua', 'ruas'),
      _count(area.parcelCount, 'encomenda', 'encomendas'),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: Icon(icon, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area.label,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        facts,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (area.hasReview) const ReviewBadge(),
              ],
            ),
          ),
          for (final street in area.streets) _StreetCard(street: street),
        ],
      ),
    );
  }
}

/// One street, collapsible; inside, its buildings in door-number order.
class _StreetCard extends StatelessWidget {
  const _StreetCard({required this.street});

  final StreetGroup street;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(street.key),
        shape: const Border(),
        leading: Icon(Icons.signpost_outlined, color: scheme.primary),
        title: Text(street.label),
        subtitle: Row(
          children: [
            Text(
              '${_count(street.buildings.length, 'prédio', 'prédios')} · '
              '${_count(street.parcelCount, 'encomenda', 'encomendas')}',
            ),
            if (street.hasReview) ...[
              const SizedBox(width: 8),
              const ReviewBadge(),
            ],
          ],
        ),
        children: [for (final b in street.buildings) _BuildingBlock(group: b)],
      ),
    );
  }
}

/// A building inside a street: door number, then floors and parcels.
class _BuildingBlock extends StatelessWidget {
  const _BuildingBlock({required this.group});

  final BuildingGroup group;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final first = group.floors.first.parcels.first;
    final number = first.buildingNumber.trim();
    final title = [
      number.isEmpty ? 'Sem número' : 'N.º $number',
      if (first.entrance?.trim().isNotEmpty ?? false) first.entrance!.trim(),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: scheme.primaryContainer.withValues(alpha: 0.5),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Icon(
                group.buildingId == null ? Icons.help_outline : Icons.apartment,
                size: 20,
                color: scheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                group.buildingId == null
                    ? 'sem prédio'
                    : _count(group.parcelCount, 'encomenda', 'encomendas'),
                style: text.labelMedium,
              ),
            ],
          ),
        ),
        for (final floor in group.floors) ...[
          Container(
            width: double.infinity,
            color: scheme.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: Text(floor.label, style: text.labelLarge),
          ),
          for (final p in floor.parcels) _ParcelRow(parcel: p),
        ],
      ],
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
