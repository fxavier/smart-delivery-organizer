import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../core/database/app_database.dart';
import '../features/buildings/data/building_repository_impl.dart';
import '../features/buildings/domain/building_repository.dart';
import '../features/deliveries/data/delivery_batch_repository_impl.dart';
import '../features/deliveries/domain/delivery_batch_repository.dart';
import '../features/deliveries/domain/geo/street_positions.dart';
import '../features/deliveries/domain/grouping/delivery_grouping_service.dart';
import '../features/parcels/data/parcel_repository_impl.dart';
import '../features/parcels/domain/parcel_repository.dart';
import '../features/scanning/data/ml_kit_ocr_service.dart';
import '../features/scanning/data/scan_log_repository_impl.dart';
import '../features/scanning/domain/extraction/parcel_data_extractor.dart';
import '../features/scanning/domain/ocr_service.dart';
import '../features/scanning/domain/scan_log_repository.dart';

final getIt = GetIt.instance;

/// Registers production dependencies. Everything is local: no network.
/// [database] lets tests swap in an in-memory database.
Future<void> configureDependencies({AppDatabase? database}) async {
  // Proximity order is optional: without the tables, streets stay in
  // alphabetical order and the app still starts.
  var positions = StreetPositions.empty;
  try {
    positions = StreetPositions.parse(
      streetsTsv: await rootBundle.loadString('assets/geo/coimbra_streets.tsv'),
      placesTsv: await rootBundle.loadString('assets/geo/coimbra_places.tsv'),
    );
  } on Object catch (e) {
    debugPrint('Street positions not loaded: $e');
  }
  getIt
    ..registerSingleton<AppDatabase>(
      database ?? AppDatabase(),
      dispose: (db) => db.close(),
    )
    ..registerLazySingleton<ParcelRepository>(
      () => ParcelRepositoryImpl(getIt()),
    )
    ..registerLazySingleton<BuildingRepository>(
      () => BuildingRepositoryImpl(getIt()),
    )
    ..registerLazySingleton<DeliveryBatchRepository>(
      () => DeliveryBatchRepositoryImpl(getIt()),
    )
    ..registerLazySingleton<ScanLogRepository>(
      () => ScanLogRepositoryImpl(getIt()),
    )
    ..registerLazySingleton(() => DeliveryGroupingService(positions: positions))
    ..registerLazySingleton(() => const ParcelDataExtractor())
    ..registerLazySingleton<OcrService>(
      MlKitOcrService.new,
      dispose: (s) => s.dispose(),
    );
}
