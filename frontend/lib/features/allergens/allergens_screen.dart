import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../app/app_theme.dart';
import '../../shared/models/catalog_models.dart';
import '../../shared/widgets/gradient_card.dart';
import '../../shared/widgets/page_frame.dart';

class AllergensScreen extends StatefulWidget {
  const AllergensScreen({super.key});

  @override
  State<AllergensScreen> createState() => _AllergensScreenState();
}

class _AllergensScreenState extends State<AllergensScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppController>().loadCatalog('');
    });
  }

  @override
  Widget build(BuildContext context) => Consumer<AppController>(
    builder: (context, controller, _) {
      final associations = <_AllergenAssociation>[];
      if (controller.catalogPhase == CatalogPhase.ready) {
        for (final record in controller.catalogRecords) {
          for (final allergen in record.allergens) {
            associations.add(_AllergenAssociation(record, allergen));
          }
        }
        associations.sort((a, b) {
          final allergenOrder = a.allergen.name.toLowerCase().compareTo(
            b.allergen.name.toLowerCase(),
          );
          return allergenOrder != 0
              ? allergenOrder
              : a.record.name.toLowerCase().compareTo(
                  b.record.name.toLowerCase(),
                );
        });
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: PageFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Allergen information',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'These links reflect allergen associations recorded in the connected PostgreSQL dataset. They are not a complete guarantee for every vendor or preparation.',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: MindFoodColors.muted),
              ),
              const SizedBox(height: 22),
              const _PresenceGuide(
                title: 'CONTAINS',
                body: 'The record explicitly lists the named allergen as present in the delicacy.',
                color: MindFoodColors.red,
              ),
              const SizedBox(height: 12),
              const _PresenceGuide(
                title: 'MAY_CONTAIN',
                body: 'The record notes a possible presence. Confirm ingredients and cross-contact details with the food preparer.',
                color: MindFoodColors.caution,
              ),
              const SizedBox(height: 24),
              Text(
                'Recorded delicacy links',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              if (controller.catalogPhase == CatalogPhase.loading)
                const _AllergenStatus(
                  icon: Icons.sync_rounded,
                  message: 'Loading allergen links from the database…',
                  showProgress: true,
                ),
              if (controller.catalogPhase == CatalogPhase.unavailable)
                _AllergenStatus(
                  icon: Icons.cloud_off_outlined,
                  message: controller.catalogMessage.isEmpty
                      ? 'The database is not available, so allergen links cannot be shown right now.'
                      : controller.catalogMessage,
                ),
              if (controller.catalogPhase == CatalogPhase.ready &&
                  associations.isEmpty)
                const _AllergenStatus(
                  icon: Icons.info_outline_rounded,
                  message: 'No allergen associations are recorded for the loaded delicacies. An absent association does not mean a food is allergen-free; check the ingredients and ask the vendor.',
                ),
              if (controller.catalogPhase == CatalogPhase.ready &&
                  associations.isNotEmpty)
                ...associations.map(
                  (association) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _AssociationCard(association: association),
                  ),
                ),
              const SizedBox(height: 10),
              const Text(
                'Always verify the specific ingredients, preparation method, and possible cross-contact with the food vendor.',
                style: TextStyle(
                  color: MindFoodColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AllergenAssociation {
  const _AllergenAssociation(this.record, this.allergen);

  final DelicacyRecord record;
  final AllergenRecord allergen;
}

class _PresenceGuide extends StatelessWidget {
  const _PresenceGuide({
    required this.title,
    required this.body,
    required this.color,
  });

  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) => GradientCard(
    padding: const EdgeInsets.all(16),
    radius: 18,
    borderWidth: 1.2,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 5,
          height: 46,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(body),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AssociationCard extends StatelessWidget {
  const _AssociationCard({required this.association});

  final _AllergenAssociation association;

  @override
  Widget build(BuildContext context) {
    final presence = association.allergen.presence;
    final contains = presence == 'CONTAINS';
    final validPresence = contains || presence == 'MAY_CONTAIN';
    final color = contains ? MindFoodColors.red : MindFoodColors.caution;

    return SizedBox(
      width: double.infinity,
      child: GradientCard(
        padding: const EdgeInsets.all(16),
        radius: 18,
        borderWidth: 1.1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  association.allergen.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (validPresence)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      presence,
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
            const SizedBox(height: 7),
            Text('Delicacy: ${association.record.name}'),
            if (association.allergen.notes?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(association.allergen.notes!),
            ],
          ],
        ),
      ),
    );
  }
}

class _AllergenStatus extends StatelessWidget {
  const _AllergenStatus({
    required this.icon,
    required this.message,
    this.showProgress = false,
  });

  final IconData icon;
  final String message;
  final bool showProgress;

  @override
  Widget build(BuildContext context) => GradientCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        if (showProgress) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 16),
        ] else ...[
          Icon(icon, size: 34, color: MindFoodColors.caution),
          const SizedBox(height: 10),
        ],
        Semantics(
          liveRegion: true,
          child: Text(message, textAlign: TextAlign.center),
        ),
      ],
    ),
  );
}
