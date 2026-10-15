import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../app/app_theme.dart';
import '../../shared/widgets/gradient_card.dart';
import '../../shared/widgets/page_frame.dart';
import '../../shared/widgets/photo_preview.dart';

const int _maxUploadBytes = 5 * 1024 * 1024;
const Set<String> _allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

typedef HomePhotoPicker = Future<XFile?> Function(ImageSource source);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onComplete, this.photoPicker});
  final VoidCallback onComplete;
  final HomePhotoPicker? photoPicker;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _selectionError;

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _selectionError = null);
    try {
      final picked = widget.photoPicker == null
          ? await _picker.pickImage(source: source)
          : await widget.photoPicker!(source);
      if (!mounted || picked == null) return;

      final extension = picked.name.split('.').last.toLowerCase();
      if (!_allowedExtensions.contains(extension)) {
        setState(() => _selectionError = 'Use a JPG, PNG, or WebP image.');
        return;
      }
      final size = await picked.length();
      if (!mounted) return;
      if (size > _maxUploadBytes) {
        setState(() => _selectionError =
            'This image is larger than 5 MB. Choose a smaller file.');
        return;
      }
      await context.read<AppController>().setSelectedImage(picked);
    } catch (_) {
      if (mounted) {
        setState(() => _selectionError =
            'The photo could not be opened. Check camera or file access and try again.');
      }
    }
  }

  Future<void> _identifyPhoto() async {
    await context.read<AppController>().classifySelected();
    if (mounted) widget.onComplete();
  }

  @override
  Widget build(BuildContext context) => Consumer<AppController>(
        builder: (context, controller, _) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: PageFrame(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 860;
                final isProcessing =
                    controller.requestPhase == RequestPhase.processing;
                final photo = controller.selectedImage;
                final uploadWorkflow = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (photo == null)
                      _UploadCallout(
                        isProcessing: isProcessing,
                        onUpload: () => _pickPhoto(ImageSource.gallery),
                        onCapture: () => _pickPhoto(ImageSource.camera),
                      ),
                    if (_selectionError != null) ...[
                      const SizedBox(height: 12),
                      _InlineNotice(message: _selectionError!, isError: true),
                    ],
                    if (photo != null) ...[
                      const SizedBox(height: 18),
                      _SelectedPhotoCard(
                        file: photo,
                        isWide: wide,
                        isProcessing: isProcessing,
                        onReplace: () => _pickPhoto(ImageSource.gallery),
                        onIdentify: _identifyPhoto,
                      ),
                    ],
                  ],
                );

                if (wide) {
                  final leftColumnWidth = (constraints.maxWidth - 24) * 5 / 11;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                          width: leftColumnWidth,
                          child: const _WelcomeHeading()),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _WelcomeDescription(),
                                const SizedBox(height: 22),
                                const _HowItWorksCard(),
                                const SizedBox(height: 16),
                                const _PhotoTipsCard(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(flex: 6, child: uploadWorkflow),
                        ],
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _WelcomeCopy(),
                    const SizedBox(height: 22),
                    uploadWorkflow,
                    const SizedBox(height: 20),
                    const _HowItWorksCard(),
                    const SizedBox(height: 16),
                    const _PhotoTipsCard(),
                  ],
                );
              },
            ),
          ),
        ),
      );
}

class _WelcomeCopy extends StatelessWidget {
  const _WelcomeCopy();

  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WelcomeHeading(),
          SizedBox(height: 10),
          _WelcomeDescription(),
        ],
      );
}

class _WelcomeHeading extends StatelessWidget {
  const _WelcomeHeading();

  @override
  Widget build(BuildContext context) => Text(
        'Discover a delicacy.\nKnow what is in it.',
        style: Theme.of(context).textTheme.headlineLarge,
      );
}

class _WelcomeDescription extends StatelessWidget {
  const _WelcomeDescription();

  @override
  Widget build(BuildContext context) => Text(
        'Explore the flavors of Caraga with a photo or search by name. Food and allergen details appear only when verified records are connected.',
        style: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(color: MindFoodColors.muted),
      );
}

class _UploadCallout extends StatelessWidget {
  const _UploadCallout({
    required this.isProcessing,
    required this.onUpload,
    required this.onCapture,
  });
  final bool isProcessing;
  final VoidCallback onUpload;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('home-upload-card'),
        child: GradientCard(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          radius: 28,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.add_photo_alternate_outlined,
                      size: 24, color: MindFoodColors.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Add your image',
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                constraints: const BoxConstraints(minHeight: 112),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FD),
                  border: Border.all(color: const Color(0xFFD8E0EE)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_upload_outlined,
                        size: 34, color: MindFoodColors.blue),
                    SizedBox(height: 8),
                    Text(
                      'Upload or capture a Caraga delicacy photo',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 5),
                    Text('JPG, PNG, or WebP · up to 5 MB',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12, color: MindFoodColors.muted)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: isProcessing ? null : onUpload,
                icon: const Icon(Icons.upload_rounded),
                label: const Text('Upload image'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: isProcessing ? null : onCapture,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Capture image'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Use one clear food item. The photo is processed for this request and is not saved by the prototype.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12, height: 1.45, color: MindFoodColors.muted),
              ),
            ],
          ),
        ),
      );
}

class _SelectedPhotoCard extends StatelessWidget {
  const _SelectedPhotoCard({
    required this.file,
    required this.isWide,
    required this.isProcessing,
    required this.onReplace,
    required this.onIdentify,
  });
  final XFile file;
  final bool isWide;
  final bool isProcessing;
  final VoidCallback onReplace;
  final VoidCallback onIdentify;

  @override
  Widget build(BuildContext context) => GradientCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_outline,
                    color: MindFoodColors.success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: 'Choose a different image',
                  onPressed: isProcessing ? null : onReplace,
                  icon: const Icon(Icons.swap_horiz_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PhotoPreview(file: file, height: isWide ? 320 : 230),
            const SizedBox(height: 9),
            const Text('Selected photo · not saved by this prototype',
                style: TextStyle(color: MindFoodColors.muted, fontSize: 12)),
            if (isProcessing) ...[
              const SizedBox(height: 16),
              Semantics(
                label: 'Processing image. Please wait.',
                liveRegion: true,
                child: const LinearProgressIndicator(),
              ),
              const SizedBox(height: 9),
              const Text('Uploading and checking the model status…',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: MindFoodColors.muted)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: isProcessing ? null : onIdentify,
              icon: const Icon(Icons.auto_awesome_outlined),
              label: Text(isProcessing
                  ? 'Processing image…'
                  : 'Identify this delicacy'),
            ),
          ],
        ),
      );
}

class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context) => GradientCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How it works', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            const _StepRow(
              number: '01',
              title: 'Upload your image',
              detail: 'Choose a photo or capture one with your camera.',
              icon: Icons.add_photo_alternate_outlined,
            ),
            const _StepRow(
              number: '02',
              title: 'Image analysis',
              detail: 'The prototype checks the image and model status.',
              icon: Icons.center_focus_strong_outlined,
            ),
            const _StepRow(
              number: '03',
              title: 'Review verified details',
              detail: 'A result appears only when model and records are ready.',
              icon: Icons.fact_check_outlined,
              last: true,
            ),
          ],
        ),
      );
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.detail,
    required this.icon,
    this.last = false,
  });
  final String number;
  final String title;
  final String detail;
  final IconData icon;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F6FC),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: MindFoodColors.blue, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$number  $title',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(detail, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
}

class _PhotoTipsCard extends StatelessWidget {
  const _PhotoTipsCard();

  @override
  Widget build(BuildContext context) => GradientCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('For a clearer photo',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            const _TipRow(
              icon: Icons.light_mode_outlined,
              title: 'Good lighting',
              detail: 'Avoid strong shadows and glare.',
            ),
            const SizedBox(height: 12),
            const _TipRow(
              icon: Icons.crop_free_rounded,
              title: 'Center the delicacy',
              detail: 'Keep the food in focus and in frame.',
            ),
            const SizedBox(height: 12),
            const _TipRow(
              icon: Icons.filter_1_outlined,
              title: 'One subject at a time',
              detail: 'A single food item is easier to review.',
            ),
          ],
        ),
      );
}

class _TipRow extends StatelessWidget {
  const _TipRow(
      {required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: MindFoodColors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: Theme.of(context).textTheme.bodyMedium,
                children: [
                  TextSpan(
                      text: '$title\n',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(
                      text: detail,
                      style: const TextStyle(color: MindFoodColors.muted)),
                ],
              ),
            ),
          ),
        ],
      );
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isError
                ? const Color(0xFFFFEEEE)
                : MindFoodColors.successBackground,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(isError ? Icons.error_outline : Icons.info_outline,
                  color: isError ? MindFoodColors.red : MindFoodColors.success),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
}
