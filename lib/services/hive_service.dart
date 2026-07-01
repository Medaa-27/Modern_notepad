import 'package:hive_flutter/hive_flutter.dart';
import '../models/note.dart';

class HiveService {
  static const String notesBox = 'notesBox';

  static Future<void> init() async {
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(NoteAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(NoteCategoryAdapter());
    }

    // Clear old box with corrupted data
    if (await Hive.boxExists(notesBox)) {
      await Hive.deleteBoxFromDisk(notesBox);
    }

    await Hive.openBox<Note>(notesBox);
  }

  static Box<Note> get box => Hive.box<Note>(notesBox);

  static Future<void> addNote(Note note) async {
    await box.put(note.id, note);
  }

  static Future<void> updateNote(Note note) async {
    await box.put(note.id, note);
  }

  static Future<void> deleteNote(String id) async {
    await box.delete(id);
  }

  static List<Note> getAllNotes() {
    return box.values.toList();
  }

  static Note? getNoteById(String id) {
    return box.get(id);
  }
}