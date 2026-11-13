import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_controller.dart';
import '../features/directory/directory_screen.dart';
import '../features/allergens/allergens_screen.dart';
import '../features/home/home_screen.dart';
import '../features/result/result_screen.dart';
import '../shared/models/catalog_models.dart';
import '../shared/widgets/page_frame.dart';
import '../shared/widgets/gradient_card.dart';
import 'app_theme.dart';

class MindFoodApp extends StatelessWidget {
  const MindFoodApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MindFood Caraga',
    debugShowCheckedModeBanner: false,
    theme: MindFoodTheme.light,
    home: const RootShell(),
  );
}

enum _AppPage { home, result, directory, detail, allergens, about }

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  _AppPage _page = _AppPage.home;
  DelicacyRecord? _selectedRecord;
  String _initialSearch = '';

  void _open(_AppPage page) {
    setState(() {
      _page = page;
      if (page != _AppPage.detail) _selectedRecord = null;
    });
  }

  void _showRecord(DelicacyRecord record) {
    setState(() {
      _selectedRecord = record;
      _page = _AppPage.detail;
    });
  }

  Widget _content() {
    switch (_page) {
      case _AppPage.home:
        return HomeScreen(onComplete: () => _open(_AppPage.result));
      case _AppPage.result:
        return ResultScreen(
          onIdentifyAnother: () {
            context.read<AppController>().resetClassification();
            _open(_AppPage.home);
          },
          onBrowse: () {
            _initialSearch = '';
            _open(_AppPage.directory);
          },
          onHome: () => _open(_AppPage.home),
        );
      case _AppPage.directory:
        return DirectoryScreen(
          initialSearch: _initialSearch,
          onSelectRecord: _showRecord,
        );
      case _AppPage.detail:
        return DetailScreen(
          record: _selectedRecord,
          onBack: () => _open(_AppPage.directory),
          onHome: () => _open(_AppPage.home),
        );
      case _AppPage.allergens:
        return const AllergensScreen();
      case _AppPage.about:
        return const _InfoScreen(
          title: 'About MindFood Caraga',
          icon: Icons.info_outline_rounded,
          intro: 'A guest-first guide to Caraga delicacies, their recorded ingredients, and allergen information.',
          children: [
            _InfoTile(
              title: 'Included delicacy data',
              body: "The project includes a repeatable PostgreSQL seed for the three supplied records: Bunta'a, Sayongsong, and Kinilaw na Isda, with the allergen links and source references supplied for them. Load the seed and connect PostgreSQL to make those records available in the app.",
              color: MindFoodColors.blue,
            ),
            _InfoTile(
              title: 'Image classification',
              body: "MindFood recognizes Bunta'a, Kinilaw na Isda, and Sayongsong from a photo using a trained EfficientNet-B0 model. A complete result appears only when the model score meets the minimum match threshold and a matching delicacy record is available.",
              color: MindFoodColors.red,
            ),
            _InfoTile(
              title: 'Food-safety note',
              body: 'Ingredient and allergen records may not cover every vendor or preparation. Confirm ingredients and possible cross-contact with the food preparer. The classifier and listed information do not guarantee food safety.',
              color: MindFoodColors.caution,
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 600;
    final toolbarHeight = isMobile ? 84.0 : 128.0;
    const maxContentWidth = 1180.0;
    final contentGutter = width < 600 ? 26.0 : 32.0;
    final centeredInset = ((width - maxContentWidth) / 2)
        .clamp(0.0, double.infinity)
        .toDouble();
    final headerOuterInset = centeredInset + (width < 600 ? 12.0 : 0.0);
    final horizontalInset = centeredInset + contentGutter;
    return Scaffold(
      key: _scaffoldKey,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Padding(
          padding: EdgeInsets.fromLTRB(
            headerOuterInset,
            isMobile ? 15.0 : 30.0,
            headerOuterInset,
            isMobile ? 15.0 : 30.0,
          ),
          child: GradientCard(
            padding: EdgeInsets.zero,
            radius: 22,
            borderWidth: 1.2,
            child: const SizedBox.expand(),
          ),
        ),
        toolbarHeight: toolbarHeight,
        titleSpacing: horizontalInset,
        title: Semantics(
          label: 'MindFood Caraga home',
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _open(_AppPage.home),
            child: Image.asset(
              'assets/brand/mindfood_logo_brand.png',
              width: width < 600 ? 210 : 280,
              height: isMobile ? 48 : 64,
              fit: BoxFit.cover,
              semanticLabel: 'MindFood Caraga',
            ),
          ),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: horizontalInset),
            child: IconButton.filledTonal(
              tooltip: 'Open navigation menu',
              onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
        ],
      ),
      endDrawer: _NavigationDrawer(
        onNavigate: (page) => _open(page),
        onSearch: (value) {
          setState(() {
            _initialSearch = value;
            _page = _AppPage.directory;
          });
        },
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/brand/mindfood_background_grid.png',
            fit: BoxFit.cover,
          ),
          Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + toolbarHeight,
            ),
            child: _content(),
          ),
        ],
      ),
    );
  }
}

class _NavigationDrawer extends StatefulWidget {
  const _NavigationDrawer({required this.onNavigate, required this.onSearch});
  final ValueChanged<_AppPage> onNavigate;
  final ValueChanged<String> onSearch;

  @override
  State<_NavigationDrawer> createState() => _NavigationDrawerState();
}

class _NavigationDrawerState extends State<_NavigationDrawer> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    final query = _searchController.text.trim();
    Navigator.of(context).pop();
    widget.onSearch(query);
  }

  @override
  Widget build(BuildContext context) => Drawer(
    width: MediaQuery.sizeOf(context).width < 420
        ? MediaQuery.sizeOf(context).width * 0.88
        : 360,
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    child: Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            MindFoodColors.blue,
            MindFoodColors.red,
            MindFoodColors.gold,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Image.asset(
                        'assets/brand/mindfood_logo_brand.png',
                        height: 66,
                        fit: BoxFit.cover,
                        alignment: Alignment.centerLeft,
                        semanticLabel: 'MindFood Caraga',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close navigation menu',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                GradientCard(
                  padding: const EdgeInsets.all(1.2),
                  radius: 16,
                  borderWidth: 1.2,
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _submitSearch(),
                    decoration: InputDecoration(
                      hintText: 'Search a delicacy',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                  ),
                ),
                const SizedBox(height: 18),
                _DrawerLink(
                  icon: Icons.home_outlined,
                  label: 'Home',
                  onTap: () => _choose(_AppPage.home),
                ),
                _DrawerLink(
                  icon: Icons.menu_book_outlined,
                  label: 'Caraga Delicacies',
                  onTap: () => _choose(_AppPage.directory),
                ),
                _DrawerLink(
                  icon: Icons.health_and_safety_outlined,
                  label: 'Allergens',
                  onTap: () => _choose(_AppPage.allergens),
                ),
                _DrawerLink(
                  icon: Icons.info_outline_rounded,
                  label: 'About',
                  onTap: () => _choose(_AppPage.about),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  void _choose(_AppPage page) {
    Navigator.of(context).pop();
    widget.onNavigate(page);
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(14),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(icon, color: MindFoodColors.blue),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      onTap: onTap,
    ),
  );
}

class _InfoScreen extends StatelessWidget {
  const _InfoScreen({
    required this.title,
    required this.icon,
    required this.intro,
    required this.children,
  });
  final String title;
  final IconData icon;
  final String intro;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 32, color: MindFoodColors.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(intro, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 26),
          ...children.map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: child,
            ),
          ),
        ],
      ),
    ),
  );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.title,
    required this.body,
    required this.color,
  });
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 5,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 7),
                Text(body, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
