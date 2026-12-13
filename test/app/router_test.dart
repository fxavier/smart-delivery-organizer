import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_delivery_organizer/app/di.dart';
import 'package:smart_delivery_organizer/app/router.dart';
import 'package:smart_delivery_organizer/core/database/app_database.dart';
import 'package:smart_delivery_organizer/features/buildings/domain/building_repository.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/delivery_batch_repository.dart';
import 'package:smart_delivery_organizer/features/deliveries/domain/grouping/delivery_grouping_service.dart';
import 'package:smart_delivery_organizer/features/parcels/domain/parcel_repository.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/extraction/parcel_data_extractor.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/ocr_service.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_draft.dart';
import 'package:smart_delivery_organizer/features/scanning/domain/scan_log_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('route arguments', () {
    test('a named route with a missing or wrong argument fails loudly', () {
      for (final settings in const [
        RouteSettings(name: Routes.confirmParcel),
        RouteSettings(name: Routes.parcelDetails, arguments: 42),
        RouteSettings(name: '/does-not-exist'),
      ]) {
        expect(
          () => onGenerateRoute(settings),
          throwsArgumentError,
          reason: settings.name,
        );
      }
    });

    test('routes with the right argument build a page', () {
      for (final settings in const [
        RouteSettings(name: Routes.confirmParcel, arguments: ScanDraft()),
        RouteSettings(name: Routes.parcelDetails, arguments: 'p1'),
        RouteSettings(name: Routes.groups),
        RouteSettings(name: Routes.batches),
        RouteSettings(name: Routes.settings),
      ]) {
        expect(
          onGenerateRoute(settings),
          isA<PageRoute<void>>(),
          reason: settings.name,
        );
      }
    });

    test('the dashboard is the route for "/"', () {
      expect(
        onGenerateRoute(const RouteSettings(name: Routes.dashboard)),
        isA<PageRoute<void>>(),
      );
    });
  });

  test('every dependency a route needs resolves from DI', () async {
    await getIt.reset();
    await configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    // No ML Kit plugin in tests: close the database, skip platform disposal.
    addTearDown(() async {
      await getIt<AppDatabase>().close();
      await getIt.reset(dispose: false);
    });

    expect(getIt<ParcelRepository>(), isNotNull);
    expect(getIt<BuildingRepository>(), isNotNull);
    expect(getIt<DeliveryBatchRepository>(), isNotNull);
    expect(getIt<ScanLogRepository>(), isNotNull);
    // The bundled Coimbra street tables are loaded for proximity order.
    expect(
      getIt<DeliveryGroupingService>().positions.length,
      greaterThan(7000),
    );
    expect(getIt<ParcelDataExtractor>(), isNotNull);
    expect(getIt<OcrService>(), isNotNull);
  });
}
