import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../app/app_theme.dart';
import '../../shared/models/catalog_models.dart';
import '../../shared/widgets/gradient_card.dart';
import '../../shared/widgets/page_frame.dart';
import '../result/delicacy_details.dart';

const List<String> _scopeLabels = [
  'Binaga',
  "Bunta'a",
  'Sayongsong',
  'Kinilaw na Isda',
  'Palagsing',
];

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({
    super.key,
    required this.initialSearch,
    required this.onSelectRecord,
    required this.onSelectScope,
  });
  final String initialSearch;
  final ValueChanged<DelicacyRecord> onSelectRecord;
  final ValueChanged<String> onSelectScope;

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late final TextEditingController _searchController;
  String _submittedSearch = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearch);
    _submittedSearch = widget.initialSearch.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppController>().loadCatalog(_submittedSearch);
    });
  }

  @override
  void didUpdateWidget(covariant DirectoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSearch != widget.initialSearch) {
      _searchController.text = widget.initialSearch;
      _submittedSearch = widget.initialSearch.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AppController>().loadCatalog(_submittedSearch);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    setState(() => _submittedSearch = _searchController.text.trim());
    context.read<AppController>().loadCatalog(_submittedSearch);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: PageFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Caraga delicacies', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Search by name. A name in project scope is not the same as a verified food record.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: MindFoodColors.muted),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _search(),
                      decoration: InputDecoration(
                        labelText: 'Search delicacies by name',
                        hintText: 'e.g. Sayongsong',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  _search();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _search,
                    child: const Text('Search'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Consumer<AppController>(
                builder: (context, controller, _) {
                  final query = _submittedSearch.toLowerCase();
                  final scopeMatches = _scopeLabels
                      .where((name) => query.isEmpty || name.toLowerCase().contains(query))
                      .toList();
                  final records = controller.catalogRecords;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (controller.catalogPhase == CatalogPhase.loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: LinearProgressIndicator(),
                        ),
                      if (controller.catalogPhase == CatalogPhase.unavailable)
                        _DirectoryNotice(message: controller.catalogMessage),
                      if (controller.catalogPhase == CatalogPhase.ready && records.isNotEmpty) ...[
                        Text('Verified dataset records', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 10),
                        ...records.map((record) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _RecordTile(
                                name: record.name,
                                subtitle: record.description,
                                onTap: () => widget.onSelectRecord(record),
                                verified: true,
                              ),
                            )),
                        const SizedBox(height: 18),
                      ],
                      Text('Classification scope labels', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 5),
                      Text(
                        'These five names are supplied project scope labels only; food details will appear after verified records are added.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      if (scopeMatches.isEmpty && records.isEmpty)
                        _NoResults(query: _submittedSearch, onClear: () {
                          _searchController.clear();
                          _search();
                          setState(() {});
                        })
                      else
                        ...scopeMatches.map((name) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _RecordTile(
                                name: name,
                                subtitle: 'Class label in scope · details not loaded',
                                onTap: () => widget.onSelectScope(name),
                                verified: false,
                              ),
                            )),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({
    required this.name,
    required this.subtitle,
    required this.onTap,
    required this.verified,
  });
  final String name;
  final String subtitle;
  final VoidCallback onTap;
  final bool verified;

  @override
  Widget build(BuildContext context) => GradientCard(
        padding: EdgeInsets.zero,
        radius: 18,
        borderWidth: 1.1,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: verified ? const Color(0xFFEAF7F0) : const Color(0xFFEAF1FC),
            child: Icon(
              verified ? Icons.verified_outlined : Icons.label_outline_rounded,
              color: verified ? MindFoodColors.success : MindFoodColors.blue,
            ),
          ),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      );
}

class _DirectoryNotice extends StatelessWidget {
  const _DirectoryNotice({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Semantics(
          liveRegion: true,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE9C98C)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, color: MindFoodColors.caution),
                const SizedBox(width: 10),
                Expanded(child: Text(message)),
              ],
            ),
          ),
        ),
      );
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query, required this.onClear});
  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => GradientCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.search_off_rounded, size: 40, color: MindFoodColors.muted),
            const SizedBox(height: 10),
            Text(
              query.isEmpty ? 'No delicacy records are available yet' : 'No delicacy found for “$query”',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Edit your search or browse the current project scope. No food facts are filled in until a verified record is added.',
              textAlign: TextAlign.center,
              style: TextStyle(color: MindFoodColors.muted),
            ),
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.clear_all_rounded),
              label: const Text('Clear search'),
            ),
          ],
        ),
      );
}

class DetailScreen extends StatelessWidget {
  const DetailScreen({
    super.key,
    required this.record,
    required this.scopeName,
    required this.onBack,
    required this.onHome,
  });
  final DelicacyRecord? record;
  final String? scopeName;
  final VoidCallback onBack;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: PageFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back to delicacies'),
              ),
              const SizedBox(height: 8),
              if (record != null)
                GradientCard(
                  child: DelicacyDetails(record: record!),
                )
              else
                GradientCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.dataset_outlined, size: 36, color: MindFoodColors.blue),
                      const SizedBox(height: 12),
                      Text(scopeName ?? 'Delicacy details',
                          style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 10),
                      Text(
                        'This is a classification-scope label only. A verified description, ingredient list, allergen record, and caution message have not been added yet.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'No food-safety conclusion is available from this placeholder.',
                        style: TextStyle(color: MindFoodColors.caution, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onHome,
                icon: const Icon(Icons.home_outlined),
                label: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      );
}
