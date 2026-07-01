import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/note.dart';
import '../providers/note_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/note_card.dart';
import '../widgets/search_bar.dart';
import 'add_note_screen.dart';
import 'edit_note_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<NoteProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final notes = provider.notes;

    // Get the title to display
    String appBarTitle = 'My Notes';
    if (provider.selectedCategory != null) {
      appBarTitle = 'Notes - ${provider.selectedCategory!.name.toUpperCase()}';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
        actions: [
          // Theme toggle
          IconButton(
            icon: Icon(themeProvider.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => themeProvider.toggleTheme(!themeProvider.isDark),
          ),
          // Category filter
          PopupMenuButton<NoteCategory?>(
            icon: const Icon(Icons.filter_list),
            onSelected: provider.setCategoryFilter,
            itemBuilder: (context) {
              return [
                PopupMenuItem<NoteCategory?>(
                  value: null,
                  child: Row(
                    children: [
                      if (provider.selectedCategory == null)
                        const Icon(Icons.check, size: 18),
                      const SizedBox(width: 8),
                      const Text('All Categories'),
                    ],
                  ),
                ),
                ...NoteCategory.values.map((cat) => PopupMenuItem<NoteCategory?>(
                      value: cat,
                      child: Row(
                        children: [
                          if (provider.selectedCategory == cat)
                            const Icon(Icons.check, size: 18),
                          const SizedBox(width: 8),
                          Text(cat.name.toUpperCase()),
                        ],
                      ),
                    )),
              ];
            },
          ),
          // Toggle view
          IconButton(
            icon: Icon(provider.isGridView ? Icons.list : Icons.grid_view),
            onPressed: provider.toggleView,
          ),
          // Sort
          PopupMenuButton<SortOption>(
            icon: const Icon(Icons.sort),
            onSelected: provider.setSortOption,
            itemBuilder: (context) => const [
              PopupMenuItem(value: SortOption.dateModified, child: Text('Date Modified')),
              PopupMenuItem(value: SortOption.dateCreated, child: Text('Date Created')),
              PopupMenuItem(value: SortOption.alphabetical, child: Text('Alphabetical')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          const CustomSearchBar(),
          const SizedBox(height: 8),
          Expanded(
            child: notes.isEmpty
                ? const Center(child: Text('No notes yet. Tap + to create your first note.'))
                : provider.isGridView
                    ? GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 0.8,
                        ),
                        itemCount: notes.length,
                        itemBuilder: (context, index) {
                          final note = notes[index];
                          return NoteCard(
                            note: note,
                            onTap: () => _navigateToEdit(context, note),
                            onDelete: () => _showDeleteDialog(context, note.id),
                            onTogglePin: () => provider.togglePinned(note.id),
                            onToggleFavorite: () => provider.toggleFavorite(note.id),
                          );
                        },
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: notes.length,
                        itemBuilder: (context, index) {
                          final note = notes[index];
                          final card = NoteCard(
                            note: note,
                            onTap: () => _navigateToEdit(context, note),
                            onDelete: () => _showDeleteDialog(context, note.id),
                            onTogglePin: () => provider.togglePinned(note.id),
                            onToggleFavorite: () => provider.toggleFavorite(note.id),
                          );

                          if (kIsWeb) return card;

                          return Dismissible(
                            key: Key(note.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) => provider.deleteNote(note.id),
                            child: card,
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAdd(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _navigateToAdd(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AddNoteScreen()));
  }

  void _navigateToEdit(BuildContext context, Note note) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => EditNoteScreen(note: note)));
  }

  void _showDeleteDialog(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await Provider.of<NoteProvider>(context, listen: false).deleteNote(id);
              if (context.mounted) {
                Navigator.pop(ctx);
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}