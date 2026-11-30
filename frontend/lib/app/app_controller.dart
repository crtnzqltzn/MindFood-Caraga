import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' show MaterialApp, Scaffold, Widget;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:mindfood_caraga/app/app_controller.dart';
import 'package:mindfood_caraga/app/app_theme.dart';
import 'package:mindfood_caraga/features/directory/directory_screen.dart';
import 'package:mindfood_caraga/shared/api/mindfood_api.dart';

Map<String, Object?> _record(String name, int id) => {
  'id': id,
  'name': name,
  'description': 'Description for $name',
  'ingredients': <String>[],
  'caution_message': 'Ask the vendor about ingredients.',
  'source_refs': <String>[],
  'image_ref': null,
  'allergens': <Map<String, Object?>>[],
};

http.Response _response(String name, int id) => http.Response(
  jsonEncode({
    'status': 'ok',
    'items': [_record(name, id)],
  }),
  200,
  headers: const {'content-type': 'application/json'},
);

void main() {
  test(
    'a slow old catalog response cannot replace the latest search',
    () async {
      final oldRequestStarted = Completer<void>();
      final releaseOldRequest = Completer<void>();
      final client = MockClient((request) async {
        final query = request.url.queryParameters['search'] ?? '';
        if (query == 'older query') {
          oldRequestStarted.complete();
          await releaseOldRequest.future;
          return _response("Bunta'a", 1);
        }
        return _response('Sayongsong', 2);
      });
      final controller = AppController(MindFoodApi(client: client));
      addTearDown(controller.dispose);

      final olderSearch = controller.loadCatalog('older query');
      await oldRequestStarted.future;
      await controller.loadCatalog('newer query');
      releaseOldRequest.complete();
      await olderSearch;

      expect(controller.catalogPhase, CatalogPhase.ready);
      expect(controller.catalogRecords, hasLength(1));
      expect(controller.catalogRecords.single.name, 'Sayongsong');
    },
  );

  testWidgets(
    'directory accepts a newer initial search while an old one is pending',
    (tester) async {
      final oldRequestStarted = Completer<void>();
      final newRequestStarted = Completer<void>();
      final releaseOldRequest = Completer<void>();
      final queries = <String>[];
      final client = MockClient((request) async {
        final query = request.url.queryParameters['search'] ?? '';
        queries.add(query);
        if (query == 'older query') {
          oldRequestStarted.complete();
          await releaseOldRequest.future;
          return _response("Bunta'a", 1);
        }
        if (query == 'newer query') {
          newRequestStarted.complete();
        }
        return _response('Sayongsong', 2);
      });
      final controller = AppController(MindFoodApi(client: client));
      addTearDown(controller.dispose);

      Widget buildScreen(String search) => ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          theme: MindFoodTheme.light,
          home: Scaffold(
            body: DirectoryScreen(
              initialSearch: search,
              onSelectRecord: (_) {},
            ),
          ),
        ),
      );

      await tester.pumpWidget(buildScreen('older query'));
      await tester.pump();
      await oldRequestStarted.future;

      await tester.pumpWidget(buildScreen('newer query'));
      await tester.pump();
      await newRequestStarted.future;
      await tester.pumpAndSettle();

      releaseOldRequest.complete();
      await tester.pumpAndSettle();

      expect(queries, ['older query', 'newer query']);
      expect(find.text('Sayongsong'), findsOneWidget);
      expect(find.text("Bunta'a"), findsNothing);
      expect(controller.catalogRecords.single.name, 'Sayongsong');
    },
  );
}
