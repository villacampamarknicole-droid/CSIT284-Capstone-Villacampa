import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/items.dart';
import '../services/database_service.dart';

class AddItemScreen extends StatefulWidget {
  final Item? existingItem;

  const AddItemScreen({super.key, this.existingItem});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _roomDetailController = TextEditingController();
  final _contactController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _databaseService = DatabaseService();
  final _picker = ImagePicker();

  String _selectedStatus = 'Lost';
  String _selectedCategory = 'Electronics';
  String _selectedBuilding = 'Library';
  Uint8List? _imageBytes;
  String? _encodedImageData;
  bool _isSaving = false;

  bool get _isEditing => widget.existingItem != null;

  final List<String> _categories = [
    'Electronics',
    'IDs & Cards',
    'Bags',
    'Keys',
    'Clothing',
    'Others',
  ];

  final List<String> _campusBuildings = [
    'Library',
    'Main Gate',
    'Cafeteria',
    'Student Union',
    'Science Hall',
    'Engineering Bldg',
    'Gymnasium',
    'Registrar / Admin',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingItem;
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.description;
      _contactController.text = existing.contact;

      if (_categories.contains(existing.category)) {
        _selectedCategory = existing.category;
      }
      if (existing.status == 'Lost' || existing.status == 'Found') {
        _selectedStatus = existing.status;
      }

      final parts = existing.location.split(' • ');
      if (parts.length > 1 && _campusBuildings.contains(parts.first.trim())) {
        _selectedBuilding = parts.first.trim();
        _roomDetailController.text = parts.sublist(1).join(' • ').trim();
      } else if (_campusBuildings.contains(existing.location.trim())) {
        _selectedBuilding = existing.location.trim();
      } else {
        _roomDetailController.text = existing.location;
      }

      final rawImg = existing.imageUrl?.trim() ?? '';
      if (rawImg.isNotEmpty) {
        _encodedImageData = rawImg;
        if (rawImg.startsWith('data:image')) {
          final commaIndex = rawImg.indexOf(',');
          if (commaIndex != -1 && commaIndex < rawImg.length - 1) {
            try {
              _imageBytes = base64Decode(rawImg.substring(commaIndex + 1));
            } catch (_) {
              _imageBytes = null;
            }
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _roomDetailController.dispose();
    _contactController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _composeLocation() {
    final room = _roomDetailController.text.trim();
    if (room.isEmpty) return _selectedBuilding;
    return '$_selectedBuilding • $room';
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 50,
        maxWidth: 640,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final nameParts = picked.name.split('.');
      final ext = nameParts.length > 1 ? nameParts.last.toLowerCase() : 'jpg';
      final mimeExt = (ext == 'png' || ext == 'webp') ? ext : 'jpeg';
      final dataUrl = 'data:image/$mimeExt;base64,${base64Encode(bytes)}';

      setState(() {
        _imageBytes = bytes;
        _encodedImageData = dataUrl;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick image: $e')),
      );
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        final updatedItem = widget.existingItem!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _selectedCategory,
          location: _composeLocation(),
          contact: _contactController.text.trim(),
          status: _selectedStatus,
          imageUrl: _encodedImageData ?? '',
        );

        await _databaseService.updateItem(updatedItem);

        if (!mounted) return;
        Navigator.pop(context, updatedItem);
      } else {
        final newItem = Item(
          id: '',
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _selectedCategory,
          location: _composeLocation(),
          contact: _contactController.text.trim(),
          status: _selectedStatus,
          imageUrl: _encodedImageData ?? '',
        );

        await _databaseService.addItem(newItem);

        if (!mounted) return;
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save post: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Post' : 'Report Lost / Found Item'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'Lost',
                    label: Text('Lost Item'),
                    icon: Icon(Icons.search),
                  ),
                  ButtonSegment(
                    value: 'Found',
                    label: Text('Found Item'),
                    icon: Icon(Icons.inventory_2),
                  ),
                ],
                selected: {_selectedStatus},
                onSelectionChanged: (selection) {
                  setState(() => _selectedStatus = selection.first);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Item Name (e.g., Silver Laptop, Student ID)',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter an item name'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedCategory = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedBuilding,
                decoration: const InputDecoration(labelText: 'Campus Area / Building'),
                items: _campusBuildings
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedBuilding = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roomDetailController,
                decoration: const InputDecoration(
                  labelText: 'Room / Floor / Landmark (optional)',
                  hintText: 'e.g., 2nd Floor Study Table, Room 405',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _contactController,
                decoration: const InputDecoration(
                  labelText: 'School Email / Phone / Office Contact',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter contact info'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description / Identifying Details (optional)',
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 190,
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                  color: scheme.surface,
                ),
                clipBehavior: Clip.antiAlias,
                child: _imageBytes != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(_imageBytes!, fit: BoxFit.cover),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                onPressed: () => setState(() {
                                  _imageBytes = null;
                                  _encodedImageData = null;
                                }),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 36,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Attach a photo of the item (optional)',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isSaving ? null : () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Gallery'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isSaving ? null : () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Camera'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _isSaving ? null : _submitForm,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEditing ? 'Save Changes' : 'Submit Post'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}