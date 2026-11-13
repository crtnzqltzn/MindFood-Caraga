import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../app/app_theme.dart';
import '../../shared/models/catalog_models.dart';
import '../../shared/widgets/delicacy_artwork.dart';
import '../../shared/widgets/gradient_card.dart';
import '../../shared/widgets/page_frame.dart';
import '../result/delicacy_details.dart';

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({
    super.key,
    required this.initialSearch,
    required this.onSelectRecord,
  });

  final String initialSearch;
  final ValueChanged<DelicacyRecord> onSelectRecord;

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late final TextEditingController _searchController;
  String _submittedSearch = '';
  bool _searchPending = false;
  int _searchGeneration = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearch);
    final initialSearch = widget.initialSearch.trim();
    _submittedSearch = initialSearch;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCatalog(initialSearch);
    });
  }

  @override
  void didUpdateWidget(covariant DirectoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSearch != widget.initialSearch) {
      _searchController.text = widget.initialSearch;
      final nextSearch = widget.initialSearch.trim();
      _submittedSearch = nextSearch;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadCatalog(nextSearch);
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog(String search) async {
    final requestGeneration = ++_searchGeneration;

    setState(() {
      _searchPending = true;
      _submittedSearch = search;
    });

    try {
      await context.read<AppController>().loadCatalog(search);
    } finally {
      if (mounted && requestGeneration == _searchGeneration) {
        setState(() => _searchPending = false);
      }
    }
  }

  void _search() {
    _loadCatalog(_searchController.text.trim());
  }

  void _clearSearch() {
    if (_searchPending) return;
    _searchController.clear();
    _loadCatalog('');
  }

  void _retry() {
    _loadCatalog(_submittedSearch);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Caraga Delicacies',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final searchField = TextField(
                enabled: !_searchPending,
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                onSubmitted: _searchPending ? null : (_) => _search(),
                decoration: InputDecoration(
                  labelText: 'Search a delicacy by name',
                  hintText: 'e.g. Sayongsong',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              );
              if (constraints.maxWidth < 460) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _searchPending ? null : _search,
                      child: Text(_searchPending ? 'Searching…' : 'Search'),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _searchPending ? null : _search,
                    child: Text(_searchPending ? 'Searching…' : 'Search'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Consumer<AppController>(
            builder: (context, controller, _) {
              final records = controller.catalogRecords;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.catalogPhase == CatalogPhase.loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _submittedSearch.isEmpty
                                  ? 'Loading delicacy records…'
                                  : 'Searching for “$_submittedSearch”…',
                            ),
                          ),
                          const SizedBox(height: 8),
                          const LinearProgressIndicator(),
                        ],
                      ),
                    ),
                  if (controller.catalogPhase == CatalogPhase.unavailable)
                    _DirectoryNotice(
                      message: controller.catalogMessage,
                      onRetry: _retry,
                    ),
                  if (controller.catalogPhase == CatalogPhase.ready &&
                      records.isEmpty)
                    _NoResults(query: _submittedSearch, onClear: _clearSearch),
                  if (controller.catalogPhase == CatalogPhase.ready &&
                      records.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...records.map(
                      (record) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RecordTile(
                          name: record.name,
                          subtitle: record.description,
                          artwork: DelicacyArtwork(
                            delicacyName: record.name,
                            classifiedPhoto: controller.classifiedPhotoFor(
                              record,
                            ),
                            height: 68,
                            compact: true,
                          ),
                          onTap: () => widget.onSelectRecord(record),
                        ),
                      ),
                    ),
                  ],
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
    required this.artwork,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final Widget artwork;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GradientCard(
    padding: EdgeInsets.zero,
    radius: 18,
    borderWidth: 1.1,
    child: Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: SizedBox(
          width: 68,
          height: 68,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: artwork,
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    ),
  );
}

class _DirectoryNotice extends StatelessWidget {
  const _DirectoryNotice({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: MindFoodColors.caution,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(message)),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ),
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
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 280),
      child: GradientCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 40,
              color: MindFoodColors.muted,
            ),
            const SizedBox(height: 10),
            Text(
              query.isEmpty
                  ? 'No verified delicacy records are available yet'
                  : 'No verified delicacy found for “$query”',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              query.isEmpty
                  ? 'The database is connected, but it has no delicacy records to show.'
                  : 'Try another name, or clear the search to view all loaded records.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: MindFoodColors.muted),
            ),
            if (query.isNotEmpty) ...[
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.clear_all_rounded),
                label: const Text('Clear search'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class DetailScreen extends StatelessWidget {
  const DetailScreen({
    super.key,
    required this.record,
    required this.onBack,
    required this.onHome,
  });

  final DelicacyRecord? record;
  final VoidCallback onBack;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    return SingleChildScrollView(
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DelicacyArtwork(
                      delicacyName: record!.name,
                      classifiedPhoto: controller.classifiedPhotoFor(record!),
                      height: 260,
                    ),
                    const SizedBox(height: 22),
                    DelicacyDetails(record: record!),
                  ],
                ),
              )
            else
              GradientCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.dataset_outlined,
                      size: 36,
                      color: MindFoodColors.blue,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Record not available',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'This delicacy record could not be loaded from the connected database. Return to the directory and try again.',
                      style: Theme.of(context).textTheme.bodyLarge,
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
}
