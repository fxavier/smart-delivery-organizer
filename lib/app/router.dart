import 'package:flutter/material.dart';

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

Route<dynamic> onGenerateRoute(RouteSettings settings) {
  return MaterialPageRoute<void>(
    settings: settings,
    builder:
        (_) => const Scaffold(
          body: Center(child: Text('Smart Delivery Organizer')),
        ),
  );
}
