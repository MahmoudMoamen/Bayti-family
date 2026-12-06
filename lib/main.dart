import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await createDeps();
  final controller = controllerFor(deps);
  runApp(BaytiApp(controller: controller, tiles: deps.tiles));
  unawaited(controller.bootstrap());
}
