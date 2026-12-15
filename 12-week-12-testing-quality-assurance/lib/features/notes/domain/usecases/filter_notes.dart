import '../entities/note.dart';

class FilterNotes {
  const FilterNotes();

  List<Note> call(List<Note> notes, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return List<Note>.unmodifiable(notes);
    }

    return notes.where((note) {
      final titleMatch = note.title.toLowerCase().contains(normalized);
      final bodyMatch = note.body.toLowerCase().contains(normalized);
      return titleMatch || bodyMatch;
    }).toList();
  }
}
