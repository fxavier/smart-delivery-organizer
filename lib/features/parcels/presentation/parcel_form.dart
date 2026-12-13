import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/floor.dart';
import '../domain/parcel.dart';
import '../domain/parcel_validator.dart';
import 'parcel_confirmation_cubit.dart';

/// Editable parcel fields, shared by scan confirmation and parcel editing.
/// Reads and writes the draft through the nearest [ParcelConfirmationCubit].
class ParcelForm extends StatefulWidget {
  const ParcelForm({super.key});

  @override
  State<ParcelForm> createState() => _ParcelFormState();
}

class _ParcelFormState extends State<ParcelForm> {
  static const _floorShortcuts = {
    'CAVE': 'Cave',
    'RC': 'R/C',
    '1': '1.º',
    '2': '2.º',
    '3': '3.º',
    '4': '4.º',
    '5': '5.º',
  };

  late final ParcelDraft _initial;
  late final Map<ParcelField, TextEditingController> _c;

  @override
  void initState() {
    super.initState();
    _initial = context.read<ParcelConfirmationCubit>().state.draft;
    final d = _initial;
    _c = {
      ParcelField.trackingNumber: TextEditingController(text: d.trackingNumber),
      ParcelField.recipientName: TextEditingController(text: d.recipientName),
      ParcelField.street: TextEditingController(text: d.street),
      ParcelField.buildingNumber: TextEditingController(text: d.buildingNumber),
      ParcelField.postalCode: TextEditingController(text: d.postalCode),
      ParcelField.city: TextEditingController(text: d.city),
      ParcelField.floor: TextEditingController(text: d.floor),
      ParcelField.apartment: TextEditingController(text: d.apartment),
      ParcelField.entrance: TextEditingController(text: d.entrance),
      ParcelField.neighbourhood: TextEditingController(text: d.neighbourhood),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _text(ParcelField f) => _c[f]!.text.trim();

  String? _optional(ParcelField f) {
    final t = _text(f);
    return t.isEmpty ? null : t;
  }

  void _emit({bool? requiresReview}) {
    final cubit = context.read<ParcelConfirmationCubit>();
    final tracking = _optional(ParcelField.trackingNumber);
    cubit.changed(
      ParcelDraft(
        trackingNumber: tracking,
        barcodeFormat:
            tracking == _initial.trackingNumber ? _initial.barcodeFormat : null,
        recipientName: _text(ParcelField.recipientName),
        street: _text(ParcelField.street),
        buildingNumber: _text(ParcelField.buildingNumber),
        postalCode: _text(ParcelField.postalCode),
        city: _text(ParcelField.city),
        floor: _optional(ParcelField.floor)?.toUpperCase(),
        apartment: _optional(ParcelField.apartment),
        entrance: _optional(ParcelField.entrance),
        neighbourhood: _optional(ParcelField.neighbourhood),
        requiresReview: requiresReview ?? cubit.state.draft.requiresReview,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ParcelConfirmationCubit>().state;
    final enabled = state.status != ConfirmationStatus.saving;

    Widget field(
      ParcelField f,
      String label, {
      TextInputType? keyboard,
      TextCapitalization caps = TextCapitalization.words,
      String? hint,
      String? helper,
    }) {
      final error = state.showErrors ? state.validation.errors[f] : null;
      final warning = state.fieldWarnings[f] ?? state.validation.warnings[f];
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          key: Key('field-${f.name}'),
          controller: _c[f],
          enabled: enabled,
          keyboardType: keyboard,
          textCapitalization: caps,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _emit(),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            border: const OutlineInputBorder(),
            errorText: error,
            helperText: warning ?? helper,
            helperMaxLines: 2,
            suffixIcon:
                warning != null && error == null
                    ? Icon(
                      Icons.warning_amber_rounded,
                      color: Theme.of(context).colorScheme.tertiary,
                    )
                    : null,
          ),
        ),
      );
    }

    final floor = state.draft.floor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field(
          ParcelField.trackingNumber,
          'Número de seguimento',
          caps: TextCapitalization.characters,
        ),
        field(ParcelField.recipientName, 'Destinatário *'),
        field(ParcelField.street, 'Rua *'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: field(
                ParcelField.buildingNumber,
                'Número *',
                caps: TextCapitalization.characters,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: field(
                ParcelField.postalCode,
                'Código postal *',
                keyboard: TextInputType.datetime,
                hint: '0000-000',
              ),
            ),
          ],
        ),
        field(ParcelField.city, 'Localidade *'),
        field(
          ParcelField.neighbourhood,
          'Bairro / Urbanização',
          hint: 'Ex.: Bairro Alto — agrupa as ruas próximas',
        ),
        field(
          ParcelField.floor,
          'Piso',
          caps: TextCapitalization.characters,
          hint: 'RC, CAVE, 1, 2…',
          helper: floor == null ? null : floorLabel(floor),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in _floorShortcuts.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: floor == e.key,
                  onSelected:
                      enabled
                          ? (_) {
                            _c[ParcelField.floor]!.text = e.key;
                            _emit();
                          }
                          : null,
                ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: field(
                ParcelField.apartment,
                'Porta / Lado',
                caps: TextCapitalization.characters,
                hint: 'ESQ, DTO, A…',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: field(
                ParcelField.entrance,
                'Entrada',
                caps: TextCapitalization.characters,
              ),
            ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Marcar para revisão'),
          subtitle: const Text('A encomenda fica assinalada na lista.'),
          value: state.draft.requiresReview,
          onChanged: enabled ? (v) => _emit(requiresReview: v) : null,
        ),
      ],
    );
  }
}
