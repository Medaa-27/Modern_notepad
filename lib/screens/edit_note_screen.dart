import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:dart_quill_delta/dart_quill_delta.dart' as delta_pkg;
import 'package:provider/provider.dart';
import '../models/note.dart';
import '../providers/note_provider.dart';
import '../widgets/custom_button.dart';

class EditNoteScreen extends StatefulWidget {
  final Note note;
  const EditNoteScreen({super.key, required this.note});

  @override
  State<EditNoteScreen> createState() => _EditNoteScreenState();
}

class _EditNoteScreenState extends State<EditNoteScreen> {
  late TextEditingController _titleController;
  late quill.QuillController _quillController;
  late FocusNode _focusNode;
  late ScrollController _scrollController;

  late NoteCategory _selectedCategory;
  late int? _selectedColor;
  final _formKey = GlobalKey<FormState>();

  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note.title);
    _selectedCategory = widget.note.category;
    _selectedColor = widget.note.colorValue;
    _focusNode = FocusNode();
    _scrollController = ScrollController();

    try {
      final deltaJson = jsonDecode(widget.note.content);
      final deltaObj = delta_pkg.Delta.fromJson(deltaJson);
      _quillController = quill.QuillController(
        document: quill.Document.fromDelta(deltaObj),
        selection: const TextSelection.collapsed(offset: 0),
      );
    } catch (_) {
      _quillController = quill.QuillController(
        document: quill.Document(),
        selection: const TextSelection.collapsed(offset: 0),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _quillController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _pickColor() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pick a color'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _selectedColor != null ? Color(_selectedColor!) : Colors.white,
            onColorChanged: (color) => setState(() => _selectedColor = color.toARGB32()),
            showLabel: true,
            pickerAreaHeightPercent: 0.8,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _selectedColor = null);
              Navigator.pop(ctx);
            },
            child: const Text('Remove Color'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Note'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<NoteCategory>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                items: NoteCategory.values.map((cat) => DropdownMenuItem(
                      value: cat,
                      child: Text(cat.name.toUpperCase()),
                    )).toList(),
                onChanged: (v) => setState(() => _selectedCategory = v!),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  const Text('Background Color:'),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: _pickColor,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _selectedColor != null ? Color(_selectedColor!) : Colors.transparent,
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _selectedColor == null ? const Icon(Icons.color_lens, size: 24) : null,
                    ),
                  ),
                  if (_selectedColor != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _selectedColor = null),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              quill.QuillSimpleToolbar(
                controller: _quillController,
                config: const quill.QuillSimpleToolbarConfig(
                  showBoldButton: true,
                  showItalicButton: true,
                  showUnderLineButton: true,
                  showListBullets: true,
                  showListNumbers: true,
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: quill.QuillEditor(
                  controller: _quillController,
                  focusNode: _focusNode,
                  scrollController: _scrollController,
                  config: const quill.QuillEditorConfig(
                    placeholder: 'Write your note...',
                    expands: true,
                    autoFocus: true,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              CustomButton(
                text: _isUpdating ? 'Updating...' : 'Update Note',
                onPressed: _isUpdating ? null : _updateNote,
                isPrimary: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _updateNote() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      final delta = _quillController.document.toDelta();
      final deltaJson = jsonEncode(delta.toJson());
      final updated = widget.note.copyWith(
        title: _titleController.text.trim(),
        content: deltaJson,
        updatedAt: DateTime.now(),
        category: _selectedCategory,
        colorValue: _selectedColor,
      );

      await Provider.of<NoteProvider>(context, listen: false).updateNote(updated);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note updated successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update note: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }
}
