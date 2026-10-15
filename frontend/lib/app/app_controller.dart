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
      requestError = error is MindFoodApiException
          ? error.message
          : 'The service could not be reached. Check your connection and try again.';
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
    catalogPhase = CatalogPhase.loading;
    catalogMessage = '';
    notifyListeners();
    try {
      final response = await _api.searchDelicacies(search);
      final rawItems = response['items'];
      if (response['status'] == 'ok' && rawItems is List) {
        catalogRecords = rawItems
            .whereType<Map>()
            .map((item) => DelicacyRecord.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        catalogPhase = CatalogPhase.ready;
      } else {
        catalogRecords = const [];
        catalogPhase = CatalogPhase.unavailable;
        catalogMessage = (response['message'] ?? 'Verified delicacy records are not available yet.')
            .toString();
      }
    } catch (error) {
      catalogRecords = const [];
      catalogPhase = CatalogPhase.unavailable;
      catalogMessage = error is MindFoodApiException
          ? error.message
          : 'The delicacy directory could not be reached right now.';
    }
    notifyListeners();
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
