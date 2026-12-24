import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';
import 'scan.dart';

class HistoryScreen extends StatelessWidget {
  final int initialTab;
  const HistoryScreen({super.key, this.initialTab = 0});

  Widget _list(BuildContext context, List<HistoryItem> items, String empty) {
    final cs = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.inbox_rounded,
              size: 72, color: cs.primary.withValues(alpha: 0.4)),
          const SizedBox(height: 12),
          Text(empty, style: const TextStyle(fontSize: 16)),
        ]),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final it = items[i];
        return Dismissible(
          key: ValueKey(it.id),
          background: Container(
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              child: const Icon(Icons.delete, color: Colors.white)),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => appState.delete(it.id),
          child: Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              title: Text(it.source,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${it.translated}\n${it.from} → ${it.to} • ${fmtTime(it.time)}',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: IconButton(
                icon: Icon(it.favorite ? Icons.star_rounded : Icons.star_border_rounded,
                    color: it.favorite ? Colors.amber : null),
                onPressed: () => appState.toggleFav(it),
              ),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ResultScreen(item: it))),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('History & Favorites'),
          actions: [
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear history',
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Clear history?'),
                    content: const Text(
                        'All translations and favorites will be removed.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel')),
                      TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Clear')),
                    ],
                  ),
                );
                if (ok == true) appState.clearHistory();
              },
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [Tab(text: 'History'), Tab(text: 'Favorites')],
          ),
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (_, __) => TabBarView(children: [
            _list(context, appState.history, 'No translations yet.'),
            _list(context, appState.favorites, 'No favorites yet.'),
          ]),
        ),
      ),
    );
  }
}
