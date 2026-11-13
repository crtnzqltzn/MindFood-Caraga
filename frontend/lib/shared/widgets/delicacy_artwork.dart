import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_theme.dart';
import 'photo_preview.dart';

class DelicacyArtwork extends StatelessWidget {
  const DelicacyArtwork({
    super.key,
    required this.delicacyName,
    this.classifiedPhoto,
    this.height = 200,
    this.compact = false,
  });

  final String delicacyName;
  final XFile? classifiedPhoto;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (classifiedPhoto != null) {
      return PhotoPreview(file: classifiedPhoto!, height: height);
    }

    final normalizedName = delicacyName.trim().toLowerCase().replaceAll(
      '’',
      "'",
    );

    final String? imageAsset;
    if (normalizedName == 'sayongsong') {
      imageAsset = 'assets/delicacies/sayongsong.jpg';
    } else if (normalizedName == 'kinilaw na isda') {
      imageAsset = 'assets/delicacies/kinilaw_na_isda.jpg';
    } else if (normalizedName == "bunta'a") {
      imageAsset = 'assets/delicacies/buntaa.jpg';
    } else {
      imageAsset = null;
    }

    if (imageAsset != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          imageAsset,
          width: double.infinity,
          height: height,
          fit: BoxFit.cover,
          semanticLabel: 'Photo of $delicacyName',
          errorBuilder: (context, error, stackTrace) => Container(
            height: height,
            width: double.infinity,
            color: const Color(0xFFF0F2F6),
            alignment: Alignment.center,
            child: const Text('Image could not be loaded'),
          ),
        ),
      );
    }

    final style = _ArtworkStyle.forName(delicacyName);
    return Semantics(
      image: true,
      label:
          'Illustrative artwork for $delicacyName; no record photo is available',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                style.base,
                style.base.withValues(alpha: 0.72),
                Colors.white,
              ],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -height * 0.12,
                top: -height * 0.20,
                child: Container(
                  width: height * 0.76,
                  height: height * 0.76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: style.accent.withValues(alpha: 0.12),
                  ),
                ),
              ),
              Positioned(
                left: -height * 0.10,
                bottom: -height * 0.28,
                child: Container(
                  width: height * 0.65,
                  height: height * 0.65,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: style.accent.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: compact ? height * 0.58 : height * 0.43,
                      height: compact ? height * 0.58 : height * 0.43,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.82),
                        border: Border.all(
                          color: style.accent.withValues(alpha: 0.26),
                        ),
                      ),
                      child: Icon(
                        style.icon,
                        size: compact ? height * 0.34 : height * 0.25,
                        color: style.accent,
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 12),
                      Text(
                        delicacyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(color: MindFoodColors.ink),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Illustrative artwork',
                        style: TextStyle(
                          color: MindFoodColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArtworkStyle {
  const _ArtworkStyle(this.icon, this.base, this.accent);

  final IconData icon;
  final Color base;
  final Color accent;

  factory _ArtworkStyle.forName(String name) {
    final key = name.trim().toLowerCase();
    if (key == "bunta'a" || key == 'bunta’a') {
      return const _ArtworkStyle(
        Icons.soup_kitchen_outlined,
        Color(0xFFFFF0DB),
        Color(0xFFAA5B0A),
      );
    }
    if (key == 'sayongsong') {
      return const _ArtworkStyle(
        Icons.cake_outlined,
        Color(0xFFFFF4D6),
        Color(0xFF9A6C00),
      );
    }
    if (key == 'kinilaw na isda' || key == 'kinilaw') {
      return const _ArtworkStyle(
        Icons.restaurant_outlined,
        Color(0xFFFFE8EA),
        Color(0xFFB3293A),
      );
    }
    return const _ArtworkStyle(
      Icons.restaurant_outlined,
      Color(0xFFF0F2F6),
      MindFoodColors.blue,
    );
  }
}
