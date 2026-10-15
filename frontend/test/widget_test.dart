import 'dart:convert';
import 'dart:ui' show Size;

import 'package:flutter/material.dart' show AppBar, Image, Key, MaterialApp;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:mindfood_caraga/app/app_controller.dart';
import 'package:mindfood_caraga/app/app_theme.dart';
import 'package:mindfood_caraga/app/mindfood_app.dart';
import 'package:mindfood_caraga/features/home/home_screen.dart';
import 'package:mindfood_caraga/shared/api/mindfood_api.dart';
import 'package:mindfood_caraga/shared/widgets/photo_preview.dart';

const _tinyPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFklEQVR4nGO8tcWfgYGBiYGBgYGBAQAXEQHhNKEy0wAAAABJRU5ErkJggg==';

void _useLogicalViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
}

void _resetLogicalViewport(WidgetTester tester) {
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
}

Future<void> _pumpPickerResult(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
      'home opens pickers directly and shows a preview only after selection',
      (tester) async {
    _useLogicalViewport(tester, const Size(390, 844));
    addTearDown(() => _resetLogicalViewport(tester));
    final selectedFile = XFile.fromData(
      base64Decode(_tinyPngBase64),
      name: 'sample.png',
      path: 'sample.png',
      mimeType: 'image/png',
    );
    final openedSources = <ImageSource>[];

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(MindFoodApi()),
        child: MaterialApp(
          theme: MindFoodTheme.light,
          home: HomeScreen(
            onComplete: () {},
            photoPicker: (source) async {
              openedSources.add(source);
              return source == ImageSource.camera ? selectedFile : null;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Upload image'), findsOneWidget);
    expect(find.text('Capture image'), findsOneWidget);
    expect(find.byType(PhotoPreview), findsNothing);
    expect(find.text('Your photo preview will appear here'), findsNothing);
    expect(find.text('Identify this delicacy'), findsNothing);
    expect(find.text('Browse Caraga delicacies'), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const Key('home-upload-card'))).dy,
      lessThan(tester.getTopLeft(find.text('How it works')).dy),
    );
    expect(
      tester.getTopLeft(find.text('How it works')).dy,
      lessThan(tester.getTopLeft(find.text('For a clearer photo')).dy),
    );

    await tester.tap(find.text('Upload image'));
    await tester.pumpAndSettle();
    expect(openedSources, [ImageSource.gallery]);
    expect(find.byType(PhotoPreview), findsNothing);
    expect(
        find.text('Discover a delicacy.\nKnow what is in it.'), findsOneWidget);

    await tester.tap(find.text('Capture image'));
    await _pumpPickerResult(tester);
    expect(openedSources.last, ImageSource.camera);
    final homeContext = tester.element(find.byType(HomeScreen));
    final controller = Provider.of<AppController>(homeContext, listen: false);
    expect(controller.selectedImage?.name, 'sample.png');
    expect(find.textContaining('could not be opened'), findsNothing);
    expect(find.textContaining('Use a JPG'), findsNothing);
    expect(find.byType(PhotoPreview), findsOneWidget);
    expect(find.byKey(const Key('home-upload-card')), findsNothing);
    expect(find.text('Identify this delicacy'), findsOneWidget);
    expect(find.text('How it works'), findsOneWidget);
    expect(find.text('For a clearer photo'), findsOneWidget);
    expect(find.text('Upload image'), findsNothing);
    expect(find.text('Capture image'), findsNothing);
    expect(
        find.text('Discover a delicacy.\nKnow what is in it.'), findsOneWidget);

    _useLogicalViewport(tester, const Size(320, 720));
    await tester.pump();
    expect(tester.takeException(), isNull,
        reason: '320px phone dashboard should not overflow.');
  });

  testWidgets(
      'mobile drawer keeps browsing and omits identify and guest footer',
      (tester) async {
    _useLogicalViewport(tester, const Size(390, 844));
    addTearDown(() => _resetLogicalViewport(tester));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(MindFoodApi()),
        child: const MindFoodApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Browse Caraga delicacies'), findsNothing);
    final appBar = find.byType(AppBar);
    final appBarWidget = tester.widget<AppBar>(appBar);
    expect(appBarWidget.toolbarHeight, 96);
    expect(appBarWidget.titleSpacing, 26);
    final logo = find.descendant(of: appBar, matching: find.byType(Image));
    expect(tester.getSize(logo).width, 210);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('Caraga Delicacies'), findsOneWidget);
    expect(find.text('Identify a delicacy'), findsNothing);
    expect(find.text('Guest access · No account required'), findsNothing);
  });

  testWidgets(
      'desktop upload card aligns with description and header stays inset',
      (tester) async {
    _useLogicalViewport(tester, const Size(1280, 800));
    addTearDown(() => _resetLogicalViewport(tester));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(MindFoodApi()),
        child: const MindFoodApp(),
      ),
    );
    await tester.pumpAndSettle();

    final uploadCard = find.byKey(const Key('home-upload-card'));
    final description = find.text(
      'Explore the flavors of Caraga with a photo or search by name. Food and allergen details appear only when verified records are connected.',
    );
    expect(
      tester.getTopLeft(uploadCard).dy,
      closeTo(tester.getTopLeft(description).dy, 1),
    );

    final appBar = find.byType(AppBar);
    final appBarWidget = tester.widget<AppBar>(appBar);
    final headerInset = appBarWidget.titleSpacing ?? 0.0;
    final appBarWidth = tester.getSize(appBar).width;
    expect(headerInset, 82);
    final logo = find.descendant(of: appBar, matching: find.byType(Image));
    expect(tester.getSize(logo).width, 280);
    expect(tester.getTopLeft(logo).dx, closeTo(headerInset, 1));
    final menuRight =
        tester.getTopRight(find.byTooltip('Open navigation menu')).dx;
    expect(menuRight, lessThanOrEqualTo(appBarWidth - headerInset + 1));
    expect(menuRight, greaterThan(appBarWidth - headerInset - 9));
    expect(tester.takeException(), isNull);
  });
}
