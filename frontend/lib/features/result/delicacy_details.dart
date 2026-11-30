import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_theme.dart';
import '../../shared/models/catalog_models.dart';
import '../../shared/widgets/gradient_card.dart';

class DelicacyDetails extends StatelessWidget {
  const DelicacyDetails({super.key, required this.record});
  final DelicacyRecord record;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(record.name, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 20),
      _DetailSection(
        title: 'Description',
        child: Text(
          record.description.trim().isEmpty
              ? 'No verified description is available in this record.'
              : record.description,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
      _DetailSection(
        title: 'Ingredients',
        child: record.ingredients.isEmpty
            ? const Text('No ingredient list is recorded for this delicacy.')
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: record.ingredients
                    .map(
                      (value) => Chip(
                        label: Text(value),
                        backgroundColor: const Color(0xFFF2F5FA),
                        side: BorderSide.none,
                      ),
                    )
                    .toList(),
              ),
      ),
      _DetailSection(
        title: 'Allergen information',
        child: record.allergens.isEmpty
            ? const Text(
                'No allergen associations are recorded in this dataset entry. This does not mean the delicacy is allergen-free.',
              )
            : Column(
                children: record.allergens
                    .map((allergen) => _AllergenRow(allergen: allergen))
                    .toList(),
              ),
      ),
      GradientCard(
        padding: const EdgeInsets.all(16),
        radius: 18,
        background: MindFoodColors.cautionBackground,
        borderWidth: 1.1,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: MindFoodColors.caution,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Caution',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(record.cautionMessage),
                ],
              ),
            ),
          ],
        ),
      ),
      _DetailSection(
        title: '\nMore info',
        child: _SourceLinks(record: record),
      ),
    ],
  );
}

class _SourceLinks extends StatelessWidget {
  const _SourceLinks({required this.record});

  final DelicacyRecord record;

  @override
  Widget build(BuildContext context) {
    final links = <({Uri uri, String title})>[];
    for (var index = 0; index < record.sourceRefs.length; index++) {
      final uri = Uri.tryParse(record.sourceRefs[index].trim());
      if (uri == null ||
          uri.scheme.toLowerCase() != 'https' ||
          uri.host.isEmpty) {
        continue;
      }
      final storedTitle = index < record.sourceTitles.length
          ? record.sourceTitles[index].trim()
          : '';
      links.add((
        uri: uri,
        title: storedTitle.isEmpty ? uri.host : storedTitle,
      ));
    }

    if (links.isEmpty) {
      return const Text('No source references are recorded for this delicacy.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final link in links)
          Tooltip(
            message: 'Open ${link.title}',
            child: TextButton.icon(
              onPressed: () =>
                  launchUrl(link.uri, mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(link.title),
            ),
          ),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 19),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 7),
        child,
      ],
    ),
  );
}

class _AllergenRow extends StatelessWidget {
  const _AllergenRow({required this.allergen});
  final AllergenRecord allergen;

  @override
  Widget build(BuildContext context) {
    final contains = allergen.presence == 'CONTAINS';
    final validPresence = contains || allergen.presence == 'MAY_CONTAIN';
    final color = contains ? MindFoodColors.red : MindFoodColors.caution;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: contains
            ? const Color(0xFFFFF0F0)
            : MindFoodColors.cautionBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                allergen.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (validPresence)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    allergen.presence,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else
                const Text(
                  'Presence label unavailable',
                  style: TextStyle(color: MindFoodColors.caution),
                ),
            ],
          ),
          if (allergen.notes?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Text(allergen.notes!),
          ],
        ],
      ),
    );
  }
}
