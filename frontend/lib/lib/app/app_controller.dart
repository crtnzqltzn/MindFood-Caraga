import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../shared/api/mindfood_api.dart';
import '../shared/models/catalog_models.dart';

enum RequestPhase { idle, processing, complete, failed }

enum CatalogPhase { idle, loading, ready, unavailable }

class AppController extends ChangeNotifier {
  AppController(this._api);
  final MindFoodApi _api;

  XFile? selectedImage;
  RequestPhase requestPhase = RequestPhase.idle;
  Map<String, dynamic>? classificationResponse;
  String? requestError;

  CatalogPhase catalogPhase = CatalogPhase.idle;
  List<DelicacyRecord> catalogRecords = const [];
  String catalogMessage = '';
  int _catalogRequestGeneration = 0;

  Future<void> setSelectedImage(XFile? image) async {
    selectedImage = image;
    classificationResponse = null;
    requestError = null;
    requestPhase = RequestPhase.idle;
    notifyListeners();
  }

  Future<void> classifySelected() async {
    final image = selectedImage;
    if (image == null) {
      requestError = 'Choose a photo before continuing.';
      requestPhase = RequestPhase.failed;
      notifyListeners();
      return;
    }

    requestError = null;
    classificationResponse = null;
    requestPhase = RequestPhase.processing;
    notifyListeners();
    try {
      classificationResponse = await _api.classify(image);
      requestPhase = RequestPhase.complete;
    } catch (error) {
      requestError = error is MindFoodApiException ? error.message : 'The service could not be reached. Check your connection and try again.';
      classificationResponse = {
        'status': 'service_error',
        'code': 'SERVICE_UNAVAILABLE',
        'message': requestError,
      };
      requestPhase = RequestPhase.failed;
    }
    notifyListeners();
  }

  Future<void> loadCatalog(String search) async {
    final requestGeneration = ++_catalogRequestGeneration;
    catalogPhase = CatalogPhase.loading;
    catalogMessage = '';
    notifyListeners();
    try {
      final response = await _api.searchDelicacies(search);
      if (requestGeneration != _catalogRequestGeneration) return;
      final rawItems = response['items'];
      if (response['status'] == 'ok' && rawItems is List) {
        catalogRecords = rawItems
            .whereType<Map>()
            .map(
              (item) =>
                  DelicacyRecord.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
        catalogPhase = CatalogPhase.ready;
      } else {
        catalogRecords = const [];
        catalogPhase = CatalogPhase.unavailable;
        catalogMessage =
            (response['message'] ??
                    'Verified delicacy records are not available yet.')
                .toString();
      }
    } catch (error) {
      if (requestGeneration != _catalogRequestGeneration) return;
      catalogRecords = const [];
      catalogPhase = CatalogPhase.unavailable;
      catalogMessage = error is MindFoodApiException
          ? error.message
          : 'The delicacy directory could not be reached right now.';
    }
    notifyListeners();
  }

  XFile? classifiedPhotoFor(DelicacyRecord record) {
    final photo = selectedImage;
    final response = classificationResponse;
    final rawDelicacy = response?['delicacy'];
    if (photo == null ||
        response == null ||
        response['status'] != 'found' ||
        rawDelicacy is! Map) {
      return null;
    }

    final matched = DelicacyRecord.fromJson(
      Map<String, dynamic>.from(rawDelicacy),
    );
    final sameRecord = record.id > 0 && matched.id > 0
        ? record.id == matched.id && record.name.trim() == matched.name.trim()
        : record.name.trim().toLowerCase() == matched.name.trim().toLowerCase();
    if (!sameRecord) return null;

    final prediction = response['prediction'];
    if (prediction is Map) {
      final label =
          prediction['label'] ??
          prediction['class_name'] ??
          prediction['class'];
      if (label is String &&
          label.trim().isNotEmpty &&
          label.trim().toLowerCase() != matched.name.trim().toLowerCase()) {
        return null;
      }
    }
    final topLevelLabel =
        response['prediction_label'] ?? response['class_name'];
    if (topLevelLabel is String &&
        topLevelLabel.trim().isNotEmpty &&
        topLevelLabel.trim().toLowerCase() !=
            matched.name.trim().toLowerCase()) {
      return null;
    }

    return photo;
  }

  void resetClassification() {
    selectedImage = null;
    classificationResponse = null;
    requestError = null;
    requestPhase = RequestPhase.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }
}
