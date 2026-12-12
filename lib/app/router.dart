import 'package:flutter/material.dart';

import '../features/deliveries/presentation/dashboard_screen.dart';
import '../features/deliveries/presentation/delivery_batch_screen.dart';
import '../features/deliveries/presentation/delivery_groups_screen.dart';
import '../features/parcels/presentation/parcel_confirmation_screen.dart';
import '../features/parcels/presentation/parcel_details_screen.dart';
import '../features/scanning/domain/scan_draft.dart';
import '../features/scanning/presentation/scanner_page.dart';
import 'di.dart';
import '../features/settings/presentation/settings_screen.dart';

/// Route names. Arguments per route are documented next to each name.
abstract final class Routes {
  static const dashboard = '/';
  static const scanner = '/scanner';

  /// argument: ScanDraft
  static const confirmParcel = '/parcel/confirm';

  /// argument: String parcelId
  static const parcelDetails = '/parcel';
  static const groups = '/groups';
  static const batches = '/batches';
  static const settings = '/settings';
}

/// Builds the page for a named route. A wrong or missing argument, or an
/// unknown name, is a programming error and fails loudly instead of silently
/// opening another dashboard.
Route<dynamic> onGenerateRoute(RouteSettings settings) {
  final args = settings.arguments;
  final Widget page = switch (settings.name) {
    Routes.dashboard || null => DashboardScreen.create(),
    Routes.scanner => ScannerPage(
      ocrService: getIt(),
      extractor: getIt(),
      parcelRepository: getIt(),
      scanLogRepository: getIt(),
    ),
    Routes.confirmParcel when args is ScanDraft =>
      ParcelConfirmationScreen.create(args),
    Routes.parcelDetails when args is String => ParcelDetailsScreen.create(
      args,
    ),
    Routes.groups => DeliveryGroupsScreen.create(),
    Routes.batches => DeliveryBatchScreen.create(),
    Routes.settings => const SettingsScreen(),
    final name =>
      throw ArgumentError.value(args, 'arguments', 'invalid for route $name'),
  };
  return MaterialPageRoute<void>(settings: settings, builder: (_) => page);
}
