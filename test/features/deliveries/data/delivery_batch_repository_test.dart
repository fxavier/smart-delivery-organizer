import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/core/errors/app_exception.dart';
import 'package:smart_delivery_organizer/features/deliveries/data/delivery_batch_repository_impl.dart';

import '../../../core/database/test_clock.dart';

void main() {
  late AppDatabase db;
  late DeliveryBatchRepositoryImpl batches;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    batches = DeliveryBatchRepositoryImpl(db, clock: TestClock().now);
  });
  tearDown(() => db.close());

  final day = DateTime(2026, 3, 2);

  test('the first batch created becomes the active one', () async {
    final created = await batches.create(name: 'Segunda', deliveryDate: day);

    expect(created.name, 'Segunda');
    expect(created.deliveryDate, day);
    expect(await batches.watchActive().first, created);
  });

  test('no active batch before any is created', () async {
    expect(await batches.watchActive().first, isNull);
  });

  test('a later batch does not steal the active slot', () async {
    final first = await batches.create(name: 'A', deliveryDate: day);
    await batches.create(name: 'B', deliveryDate: day);

    expect(await batches.watchActive().first, first);
  });

  test('history lists batches newest first', () async {
    await batches.create(name: 'A', deliveryDate: day);
    await batches.create(name: 'B', deliveryDate: day);
    await batches.create(name: 'C', deliveryDate: day);

    final all = await batches.watchAll().first;
    expect(all.map((b) => b.name), ['C', 'B', 'A']);
  });

  test('switching the active batch is observed reactively', () async {
    final a = await batches.create(name: 'A', deliveryDate: day);
    final b = await batches.create(name: 'B', deliveryDate: day);

    final seen = expectLater(batches.watchActive(), emitsThrough(b));
    await batches.setActive(b.id);
    await seen;
    expect(await batches.watchActive().first, isNot(a));
  });

  test('activating an unknown batch fails with NotFoundException', () {
    expect(batches.setActive('missing'), throwsA(isA<NotFoundException>()));
  });
}
