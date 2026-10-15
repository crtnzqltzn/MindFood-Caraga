import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app_controller.dart';
import 'app/mindfood_app.dart';
import 'shared/api/mindfood_api.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppController(MindFoodApi()),
      child: const MindFoodApp(),
    ),
  );
}
