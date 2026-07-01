import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:dart_quill_delta/dart_quill_delta.dart' as delta_pkg;
import 'package:provider/provider.dart';
import '../models/note.dart';
import '../providers/note_provider.dart';
import '../widgets/custom_button.dart';

class AddNoteScreen extends StatefulWidget {
  const AddNoteScreen({super.key});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final _titleController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late quill.QuillController _quillController;
  late FocusNode _focusNode;
  late ScrollController _scrollController;

  NoteCategory _selectedCategory = NoteCategory.personal;
  int? _selectedColor;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _scrollController = ScrollController();
    _quillController = quill.QuillController(
      document: quill.Document(),
      selection: const TextSelection.collapsed(offset: 0),
    );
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
        title: const Text('New Note'),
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
                text: _isSaving ? 'Saving...' : 'Save Note',
                onPressed: _isSaving ? null : _saveNote,
                isPrimary: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveNote() async {
    // Validate title
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Prevent double-tap
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      // Prepare content as Delta JSON
      final delta = _quillController.document.toDelta();
      final deltaJson = jsonEncode(delta.toJson());
      final note = Note(
        title: _titleController.text.trim(),
        content: deltaJson,
        category: _selectedCategory,
        colorValue: _selectedColor,
      );

      // Save
      await Provider.of<NoteProvider>(context, listen: false).addNote(note);

      // Show success and go back
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note saved successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      // Show error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save note: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
