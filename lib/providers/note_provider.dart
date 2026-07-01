import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/note.dart';
import '../services/hive_service.dart';

enum SortOption { dateCreated, dateModified, alphabetical }

class NoteProvider extends ChangeNotifier {
  List<Note> _allNotes = [];
  List<Note> _filteredNotes = [];
  SortOption _currentSort = SortOption.dateModified;
  bool _isGridView = false;
  String _searchQuery = '';
  NoteCategory? _selectedCategory;

  late final StreamSubscription _hiveSubscription;

  List<Note> get notes => _filteredNotes;
  bool get isGridView => _isGridView;
  SortOption get currentSort => _currentSort;
  NoteCategory? get selectedCategory => _selectedCategory;

  NoteProvider() {
    loadNotes();
    _hiveSubscription = HiveService.box.watch().listen((_) {
      loadNotes();
    });
  }

  @override
  void dispose() {
    _hiveSubscription.cancel();
    super.dispose();
  }

  void loadNotes() {
    try {
      _allNotes = HiveService.getAllNotes();
      _migrateOldNotes();
      _applyFiltersAndSort();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading notes: $e');
      _allNotes = [];
      _applyFiltersAndSort();
      notifyListeners();
    }
  }

  void _migrateOldNotes() {
    for (var note in _allNotes) {
      final content = note.content.trim();
      if (!content.startsWith('{') && !content.startsWith('[')) {
        final delta = {
          'ops': [
            {'insert': content}
          ]
        };
        final updated = note.copyWith(content: jsonEncode(delta));
        HiveService.updateNote(updated);
      }
    }
    _allNotes = HiveService.getAllNotes();
  }

  void _applyFiltersAndSort() {
    List<Note> filtered = _allNotes.where((note) {
      final query = _searchQuery.toLowerCase();
      return note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query);
    }).toList();

    if (_selectedCategory != null) {
      filtered = filtered.where((note) => note.category == _selectedCategory).toList();
    }

    filtered.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;

      switch (_currentSort) {
        case SortOption.dateCreated:
          return b.createdAt.compareTo(a.createdAt);
        case SortOption.dateModified:
          return b.updatedAt.compareTo(a.updatedAt);
        case SortOption.alphabetical:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });

    _filteredNotes = filtered;
  }

  // CRUD
  Future<void> addNote(Note note) async {
    await HiveService.addNote(note);
    loadNotes();
  }

  Future<void> updateNote(Note note) async {
    await HiveService.updateNote(note);
    loadNotes();
  }

  Future<void> deleteNote(String id) async {
    await HiveService.deleteNote(id);
    loadNotes();
  }

  void toggleView() {
    _isGridView = !_isGridView;
    notifyListeners();
  }

  void setSortOption(SortOption option) {
    if (_currentSort != option) {
      _currentSort = option;
      _applyFiltersAndSort();
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim();
    _applyFiltersAndSort();
    notifyListeners();
  }

  void setCategoryFilter(NoteCategory? category) {
    debugPrint('Setting category filter to: $category');
    _selectedCategory = category;
    _applyFiltersAndSort();
    debugPrint('Filtered notes count: ${_filteredNotes.length}');
    notifyListeners();
  }

  Note? getNoteById(String id) {
    try {
      return _allNotes.firstWhere((note) => note.id == id);
    } catch (_) {
      return null;
    }
  }

  void togglePinned(String id) {
    final note = getNoteById(id);
    if (note != null) {
      final updated = note.copyWith(isPinned: !note.isPinned, updatedAt: DateTime.now());
      updateNote(updated);
    }
  }

  void toggleFavorite(String id) {
    final note = getNoteById(id);
    if (note != null) {
      final updated = note.copyWith(isFavorite: !note.isFavorite, updatedAt: DateTime.now());
      updateNote(updated);
    }
  }

  void updateNoteColor(String id, int? colorValue) {
    final note = getNoteById(id);
    if (note != null) {
      final updated = note.copyWith(colorValue: colorValue, updatedAt: DateTime.now());
      updateNote(updated);
    }
  }
}