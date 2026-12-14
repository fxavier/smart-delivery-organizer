import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'app/seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_PT');
  await configureDependencies();
  if (const bool.fromEnvironment('SEED')) {
    await seedMockData(getIt(), getIt());
  }
  runApp(const SmartDeliveryApp());
}
