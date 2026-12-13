import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../app/router.dart';
import '../../../core/widgets/date_format.dart';
import 'dashboard_cubit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  /// Production entry point: builds the cubit from the service locator.
  static Widget create() => BlocProvider(
    create: (_) => DashboardCubit(batches: getIt(), parcels: getIt()),
    child: const DashboardScreen(),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardCubit>().state;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Delivery'),
        actions: [
          IconButton(
            tooltip: 'Definições',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.pushNamed(context, Routes.settings),
          ),
        ],
      ),
      floatingActionButton:
          state is DashboardReady
              ? FloatingActionButton.extended(
                onPressed: () => Navigator.pushNamed(context, Routes.scanner),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Digitalizar encomenda'),
              )
              : null,
      body: switch (state) {
        DashboardLoading() => const Center(child: CircularProgressIndicator()),
        DashboardFailure(:final message) => _Failure(
          message: message,
          onRetry: context.read<DashboardCubit>().retry,
        ),
        DashboardNoBatch() => const _NoBatch(),
        DashboardReady(:final batch, :final summary) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(batch.name),
                subtitle: Text(
                  'Lote ativo · ${formatDate(batch.deliveryDate)}',
                ),
                trailing: TextButton(
                  onPressed: () => Navigator.pushNamed(context, Routes.batches),
                  child: const Text('Lotes'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _StatsGrid(summary: summary),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.pushNamed(context, Routes.groups),
              icon: const Icon(Icons.apartment),
              label: const Text('Grupos de entrega'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.pushNamed(context, Routes.batches),
              icon: const Icon(Icons.history),
              label: const Text('Lotes'),
            ),
          ],
        ),
      },
    );
  }
}

class _NoBatch extends StatelessWidget {
  const _NoBatch();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 56),
            const SizedBox(height: 12),
            Text('Sem lote ativo', style: text.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Crie o lote de entregas do dia para começar a digitalizar encomendas.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, Routes.batches),
              icon: const Icon(Icons.add),
              label: const Text('Criar lote'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 40) / 2;
    final tiles = [
      _Stat(
        key: const Key('stat-parcels'),
        label: 'Encomendas',
        value: summary.parcels,
        icon: Icons.inventory_2_outlined,
      ),
      _Stat(
        key: const Key('stat-buildings'),
        label: 'Prédios',
        value: summary.buildings,
        icon: Icons.apartment,
        note: summary.unmatched > 0 ? '+${summary.unmatched} sem prédio' : null,
      ),
      _Stat(
        key: const Key('stat-pending'),
        label: 'Pendentes',
        value: summary.pending,
        icon: Icons.schedule,
      ),
      _Stat(
        key: const Key('stat-delivered'),
        label: 'Entregues',
        value: summary.delivered,
        icon: Icons.check_circle_outline,
      ),
      _Stat(
        key: const Key('stat-review'),
        label: 'Para rever',
        value: summary.requiresReview,
        icon: Icons.flag_outlined,
        highlight: summary.requiresReview > 0,
      ),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final t in tiles) SizedBox(width: width, child: t)],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.note,
    this.highlight = false,
  });

  final String label;
  final int value;
  final IconData icon;
  final String? note;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      color: highlight ? scheme.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: highlight ? scheme.onErrorContainer : scheme.primary,
                ),
                const SizedBox(width: 6),
                Text(label, style: text.labelLarge),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (note != null) Text(note!, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Error message with a retry action.
class _Failure extends StatelessWidget {
  const _Failure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar novamente'),
        ),
      ],
    ),
  );
}
