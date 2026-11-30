import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../app/app_theme.dart';
import '../../shared/models/catalog_models.dart';
import '../../shared/widgets/gradient_card.dart';
import '../../shared/widgets/delicacy_artwork.dart';
import '../../shared/widgets/page_frame.dart';
import '../../shared/widgets/photo_preview.dart';
import 'delicacy_details.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.onIdentifyAnother,
    required this.onBrowse,
    required this.onHome,
  });
  final VoidCallback onIdentifyAnother;
  final VoidCallback onBrowse;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Consumer<AppController>(
    builder: (context, controller, _) {
      final response =
          controller.classificationResponse ?? const <String, dynamic>{};
      final status = (response['status'] ?? 'service_error').toString();
      final message =
          (response['message'] ??
                  controller.requestError ??
                  'The result could not be loaded right now.')
              .toString();
      final code = (response['code'] ?? '').toString();
      if (status == 'found' && response['delicacy'] is Map) {
        final record = DelicacyRecord.fromJson(
          Map<String, dynamic>.from(response['delicacy'] as Map),
        );
        final prediction = response['prediction'];
        final confidence = prediction is Map ? prediction['confidence'] : null;
        return _FoundResult(
          record: record,
          confidence: confidence,
          onIdentifyAnother: onIdentifyAnother,
          onHome: onHome,
        );
      }
      if (status == 'not_found') {
        return _OutcomeScreen(
          title: code == 'OTHER_IMAGE' ? 'No match found' : 'No match found',
          icon: Icons.search_off_rounded,
          color: MindFoodColors.caution,
          message: message.isEmpty
              ? 'This photo did not match a delicacy record with enough confidence.'
              : message,
          photo: controller.selectedImage == null
              ? null
              : PhotoPreview(file: controller.selectedImage!, height: 300),
          primaryLabel: 'Identify another',
          onPrimary: onIdentifyAnother,
          secondaryLabel: 'Browse delicacies',
          onSecondary: onBrowse,
        );
      }
      if (status == 'model_not_configured' || status == 'model_not_ready') {
        return _OutcomeScreen(
          title: 'Photo analysis is unavailable',
          icon: Icons.model_training_outlined,
          color: MindFoodColors.blue,
          message:
              '$message\n\nNo food has been identified. Check that the model files are installed and the API is running, then try again.',
          photo: controller.selectedImage == null
              ? null
              : PhotoPreview(file: controller.selectedImage!, height: 300),
          primaryLabel: 'Try another photo',
          onPrimary: onIdentifyAnother,
          secondaryLabel: 'Browse delicacies',
          onSecondary: onBrowse,
        );
      }
      return _OutcomeScreen(
        title: 'We could not process that photo',
        icon: Icons.cloud_off_outlined,
        color: MindFoodColors.red,
        message: message,
        photo: controller.selectedImage == null
            ? null
            : PhotoPreview(file: controller.selectedImage!, height: 280),
        primaryLabel: 'Try again',
        onPrimary: onIdentifyAnother,
        secondaryLabel: 'Back to Home',
        onSecondary: onHome,
      );
    },
  );
}

class _FoundResult extends StatelessWidget {
  const _FoundResult({
    required this.record,
    required this.confidence,
    required this.onIdentifyAnother,
    required this.onHome,
  });
  final DelicacyRecord record;
  final Object? confidence;
  final VoidCallback onIdentifyAnother;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<AppController>();
    final classifiedPhoto = controller.classifiedPhotoFor(record);
    final confidenceNumber = confidence is num
        ? (confidence as num).toDouble()
        : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: PageFrame(
        child: GradientCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Text(
                    'Classification result',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  OutlinedButton.icon(
                    onPressed: onIdentifyAnother,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: const Text('Identify another'),
                  ),
                ],
              ),
              if (confidenceNumber != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Model match score: ${(confidenceNumber * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(color: MindFoodColors.muted),
                ),
              ],
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 780;
                  final photo = DelicacyArtwork(
                    delicacyName: record.name,
                    classifiedPhoto: classifiedPhoto,
                    height: wide ? 400 : 300,
                  );
                  final details = DelicacyDetails(record: record);
                  return wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: photo),
                            const SizedBox(width: 24),
                            Expanded(flex: 6, child: details),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            photo,
                            const SizedBox(height: 22),
                            details,
                          ],
                        );
                },
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: onHome,
                icon: const Icon(Icons.home_outlined),
                label: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutcomeScreen extends StatelessWidget {
  const _OutcomeScreen({
    required this.title,
    required this.icon,
    required this.color,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
    this.photo,
  });
  final String title;
  final IconData icon;
  final Color color;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;
  final Widget? photo;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(vertical: 26),
    child: PageFrame(
      child: GradientCard(
        padding: const EdgeInsets.all(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 800;
            final photoContent = photo ?? const _MissingPhoto();
            final messageContent = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 40),
                const SizedBox(height: 14),
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: onPrimary,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(primaryLabel),
                    ),
                    OutlinedButton.icon(
                      onPressed: onSecondary,
                      icon: const Icon(Icons.menu_book_outlined),
                      label: Text(secondaryLabel),
                    ),
                  ],
                ),
              ],
            );
            return wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: photoContent),
                      const SizedBox(width: 28),
                      Expanded(flex: 6, child: messageContent),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      photoContent,
                      const SizedBox(height: 22),
                      messageContent,
                    ],
                  );
          },
        ),
      ),
    ),
  );
}

class _MissingPhoto extends StatelessWidget {
  const _MissingPhoto();

  @override
  Widget build(BuildContext context) => Container(
    height: 260,
    decoration: BoxDecoration(
      color: const Color(0xFFF4F6FA),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFD9E0EA)),
    ),
    child: const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            color: MindFoodColors.muted,
            size: 34,
          ),
          SizedBox(height: 8),
          Text(
            'No photo preview is available',
            style: TextStyle(color: MindFoodColors.muted),
          ),
        ],
      ),
    ),
  );
}
