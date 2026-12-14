import 'dart:math';

import '../features/deliveries/domain/delivery_batch_repository.dart';
import '../features/parcels/domain/parcel.dart';
import '../features/parcels/domain/parcel_repository.dart';

/// Fills an empty database with mock data for demos and manual testing.
/// Runs only with `flutter run --dart-define=SEED=true`; a database that
/// already has batches is left untouched.
Future<void> seedMockData(
  DeliveryBatchRepository batches,
  ParcelRepository parcels, {
  DateTime? today,
}) async {
  if ((await batches.watchAll().first).isNotEmpty) return;
  final rnd = Random(42); // ponytail: fixed seed, same data on every device
  final now = today ?? DateTime.now();
  final day = DateTime(now.year, now.month, now.day);
  var tracking = 0;

  Future<void> fill(String batchId, int count, {required bool done}) async {
    for (var i = 0; i < count; i++) {
      final (street, postal, bairro) = _streets[rnd.nextInt(_streets.length)];
      final floor = _floors[rnd.nextInt(_floors.length)];
      final draft = ParcelDraft(
        // Every 15th parcel has no barcode, like a damaged label.
        trackingNumber:
            i % 15 == 14
                ? null
                : '0521${(++tracking).toString().padLeft(10, '0')}',
        barcodeFormat: i % 15 == 14 ? null : 'CODE_128',
        recipientName:
            '${_first[rnd.nextInt(_first.length)]} ${_last[rnd.nextInt(_last.length)]}',
        street: street,
        // Few door numbers per street, so buildings collect several parcels.
        buildingNumber: '${1 + rnd.nextInt(8) * 3}',
        postalCode: postal,
        city: 'Coimbra',
        floor: floor,
        apartment:
            floor == null || floor == 'CAVE'
                ? null
                : ['ESQ', 'DTO', 'FRENTE', 'A', 'B'][rnd.nextInt(5)],
        entrance:
            rnd.nextInt(10) == 0 ? 'Bloco ${'ABC'[rnd.nextInt(3)]}' : null,
        neighbourhood: bairro,
        requiresReview: rnd.nextInt(12) == 0,
      );
      final p = await parcels.create(draft, batchId: batchId);
      final status =
          done
              ? (rnd.nextInt(10) < 8
                  ? ParcelStatus.delivered
                  : ParcelStatus.failed)
              : _todayStatuses[rnd.nextInt(_todayStatuses.length)];
      if (status != ParcelStatus.pending) {
        await parcels.updateStatus(p.id, status);
      }
    }
  }

  final current = await batches.create(
    name: 'Entregas de hoje',
    deliveryDate: day,
  );
  await fill(current.id, 160, done: false);
  for (var d = 1; d <= 3; d++) {
    final old = await batches.create(
      name: 'Entregas de há $d dia${d == 1 ? '' : 's'}',
      deliveryDate: day.subtract(Duration(days: d)),
    );
    await fill(old.id, 40 + rnd.nextInt(30), done: true);
  }
  await batches.setActive(current.id);
}

/// Today's batch is mostly still to deliver.
const _todayStatuses = [
  ParcelStatus.pending,
  ParcelStatus.pending,
  ParcelStatus.pending,
  ParcelStatus.pending,
  ParcelStatus.outForDelivery,
  ParcelStatus.outForDelivery,
  ParcelStatus.delivered,
  ParcelStatus.failed,
  ParcelStatus.returned,
];

/// Real Coimbra streets (present in assets/geo, so proximity order works).
/// Postal codes and bairros are plausible, not authoritative.
const _streets = [
  ('Rua da Sofia', '3000-389', 'Baixa'),
  ('Rua Ferreira Borges', '3000-180', 'Baixa'),
  ('Rua Visconde da Luz', '3000-414', 'Baixa'),
  ('Avenida Fernão de Magalhães', '3000-175', 'Baixa'),
  ('Avenida Emídio Navarro', '3000-150', 'Baixa'),
  ('Rua Olímpio Nicolau Rui Fernandes', '3000-303', 'Baixa'),
  ('Avenida João das Regras', '3040-256', 'Santa Clara'),
  ('Rua da Matemática', '3000-247', 'Alta'),
  ('Avenida Sá da Bandeira', '3000-351', 'Alta'),
  ('Calçada Martim de Freitas', '3000-456', 'Alta'),
  ('Praça da República', '3000-343', 'Praça da República'),
  ('Rua Alexandre Herculano', '3000-019', 'Praça da República'),
  ('Rua Antero de Quental', '3000-032', 'Praça da República'),
  ('Rua Pedro Monteiro', '3000-329', 'Praça da República'),
  ('Rua Augusta', '3000-061', 'Celas'),
  ('Rua Lourenço de Almeida Azevedo', '3000-250', 'Celas'),
  ('Avenida Calouste Gulbenkian', '3000-090', 'Celas'),
  ('Rua Infanta Dona Sancha', '3030-240', 'Celas'),
  ('Rua Infanta Dona Tereza', '3030-244', 'Celas'),
  ('Praceta da Avenida Dias da Silva', '3030-074', 'Olivais'),
  ('Rua Lourenço Chaves de Almeida', '3030-321', 'Olivais'),
  ('Rua Infanta Dona Maria', '3030-330', 'Olivais'),
  ('Rua do Teodoro', '3030-213', 'Arregaça'),
];

const _floors = [
  null,
  'CAVE',
  'RC',
  'RC',
  '1',
  '1',
  '2',
  '2',
  '3',
  '4',
  '5',
  '6',
];

const _first = [
  'Ana',
  'João',
  'Maria',
  'Pedro',
  'Inês',
  'Rui',
  'Sofia',
  'Miguel',
  'Beatriz',
  'Tiago',
  'Catarina',
  'Nuno',
  'Rita',
  'Diogo',
  'Marta',
  'Hugo',
  'Joana',
  'Carlos',
  'Filipa',
  'Luís',
  'Teresa',
  'André',
  'Helena',
  'Bruno',
];

const _last = [
  'Silva',
  'Santos',
  'Ferreira',
  'Pereira',
  'Oliveira',
  'Costa',
  'Rodrigues',
  'Martins',
  'Sousa',
  'Fernandes',
  'Gonçalves',
  'Gomes',
  'Lopes',
  'Marques',
  'Almeida',
  'Ribeiro',
  'Pinto',
  'Carvalho',
  'Teixeira',
  'Moreira',
];
