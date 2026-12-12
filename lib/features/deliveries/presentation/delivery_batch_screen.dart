import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di.dart';
import '../../../core/widgets/date_format.dart';
import '../domain/delivery_batch.dart';
import 'delivery_batch_cubit.dart';

class DeliveryBatchScreen extends StatelessWidget {
  const DeliveryBatchScreen({super.key});

  /// Production entry for [Routes.batches].
  static Widget create() => BlocProvider(
    create: (_) => DeliveryBatchCubit(getIt()),
    child: const DeliveryBatchScreen(),
  );

  Future<void> _create(BuildContext context) async {
    final cubit = context.read<DeliveryBatchCubit>();
    final result = await showDialog<(String, DateTime)>(
      context: context,
      builder: (_) => const _NewBatchDialog(),
    );
    if (result == null) return;
    await cubit.create(name: result.$1, deliveryDate: result.$2);
  }

  Future<void> _delete(BuildContext context, DeliveryBatch batch) async {
    final cubit = context.read<DeliveryBatchCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Apagar lote?'),
            content: Text(
              'O lote "${batch.name}" e todas as suas encomendas serão '
              'apagados deste telemóvel. Esta ação não pode ser anulada.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                  foregroundColor: Theme.of(ctx).colorScheme.onError,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Apagar'),
              ),
            ],
          ),
    );
    if (ok == true) await cubit.delete(batch.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DeliveryBatchCubit, DeliveryBatchState>(
      listenWhen: (a, b) => b.error != null && a.error != b.error,
      listener:
          (context, state) => ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.error!.message))),
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Lotes de entregas')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _create(context),
            icon: const Icon(Icons.add),
            label: const Text('Novo lote'),
          ),
          body:
              state.loading
                  ? const Center(child: CircularProgressIndicator())
                  : state.batches.isEmpty
                  ? const Center(
                    child: Text('Ainda não existem lotes. Crie o primeiro.'),
                  )
                  : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                    itemCount: state.batches.length,
                    itemBuilder: (context, i) {
                      final b = state.batches[i];
                      final active = b.id == state.activeId;
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            active
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color:
                                active
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                          ),
                          title: Text(b.name),
                          subtitle: Text(
                            active
                                ? '${formatDate(b.deliveryDate)} · Ativo'
                                : formatDate(b.deliveryDate),
                          ),
                          onTap:
                              active
                                  ? null
                                  : () => context
                                      .read<DeliveryBatchCubit>()
                                      .setActive(b.id),
                          trailing: IconButton(
                            tooltip: 'Apagar lote',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(context, b),
                          ),
                        ),
                      );
                    },
                  ),
        );
      },
    );
  }
}

class _NewBatchDialog extends StatefulWidget {
  const _NewBatchDialog();

  @override
  State<_NewBatchDialog> createState() => _NewBatchDialogState();
}

class _NewBatchDialogState extends State<_NewBatchDialog> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  late final _name = TextEditingController(text: defaultBatchName(_date));

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 1),
      lastDate: DateTime(_date.year + 1, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      // Keep a custom name; follow the date when the name is the default.
      if (_name.text == defaultBatchName(_date)) {
        _name.text = defaultBatchName(picked);
      }
      _date = picked;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Novo lote'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('batch-name'),
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Nome',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: const Text('Data de entrega'),
            subtitle: Text(formatDate(_date)),
            onTap: _pickDate,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, (_name.text, _date)),
          child: const Text('Criar'),
        ),
      ],
    );
  }
}
