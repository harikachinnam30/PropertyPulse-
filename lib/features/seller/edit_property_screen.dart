
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/property_model.dart';
import '../../repositories/property_repository.dart';

class EditPropertyScreen extends StatefulWidget {
  final Property property;

  const EditPropertyScreen({
    super.key,
    required this.property,
  });

  @override
  State<EditPropertyScreen> createState() =>
      _EditPropertyScreenState();
}

class _EditPropertyScreenState
    extends State<EditPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = PropertyRepository();

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _city;
  late final TextEditingController _address;
  late final TextEditingController _price;
  late final TextEditingController _area;
  late final TextEditingController _bedrooms;
  late final TextEditingController _bathrooms;

  final _imageController = TextEditingController();

  late String _type;
  late Set<String> _amenities;
  late List<String> _images;

  bool _saving = false;

  final _propertyTypes = [
    'House',
    'Apartment',
    'Condo',
    'Townhouse',
  ];

  final _availableAmenities = [
    'Parking',
    'Pool',
    'Gym',
    'Garden',
    'Balcony',
    'Security',
    'Pet Friendly',
  ];

  @override
  void initState() {
    super.initState();

    final p = widget.property;

    _title = TextEditingController(text: p.title);
    _description =
        TextEditingController(text: p.description);
    _city = TextEditingController(text: p.city);
    _address = TextEditingController(text: p.address);
    _price =
        TextEditingController(text: p.price.toString());
    _area =
        TextEditingController(text: p.area.toString());
    _bedrooms = TextEditingController(
      text: p.bedrooms.toString(),
    );
    _bathrooms = TextEditingController(
      text: p.bathrooms.toString(),
    );

    _type = p.type;
    _amenities = p.amenities.toSet();
    _images = List<String>.from(p.imageUrls);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _city.dispose();
    _address.dispose();
    _price.dispose();
    _area.dispose();
    _bedrooms.dispose();
    _bathrooms.dispose();
    _imageController.dispose();

    super.dispose();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _addImage() {
    final url = _imageController.text.trim();
    final uri = Uri.tryParse(url);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      _message('Enter a valid HTTPS image URL.');
      return;
    }

    if (_images.length >= 10) {
      _message('Maximum 10 images allowed.');
      return;
    }

    if (_images.contains(url)) {
      _message('This image has already been added.');
      return;
    }

    setState(() {
      _images.add(url);
      _imageController.clear();
    });
  }

  Future<void> _save(String status) async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null ||
        user.uid != widget.property.sellerId) {
      _message(
        'You are not authorized to edit this property.',
      );
      return;
    }

    if (_imageController.text.trim().isNotEmpty) {
      _message(
        'Add or clear the pending image URL first.',
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final updated = Property(
        id: widget.property.id,
        sellerId: widget.property.sellerId,
        title: _title.text.trim(),
        description: _description.text.trim(),
        city: _city.text.trim(),
        address: _address.text.trim(),
        type: _type,
        price: double.parse(_price.text.trim()),
        area: double.parse(_area.text.trim()),
        bedrooms: int.parse(_bedrooms.text.trim()),
        bathrooms: int.parse(_bathrooms.text.trim()),
        amenities: _amenities.toList(),
        imageUrls: List<String>.from(_images),
        status: status,
      );

      await _repository.updateProperty(updated);

      if (!mounted) return;

      _message(
        status == 'published'
            ? 'Property published successfully.'
            : 'Property updated successfully.',
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      _message('Unable to update property: $error');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool numeric = false,
    bool integer = false,
    int maxLines = 1,
    int? maxLength,
    int minLength = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        enabled: !_saving,
        keyboardType: numeric
            ? TextInputType.numberWithOptions(
                decimal: !integer,
              )
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';

          if (text.length < minLength) {
            return 'Enter a valid $label';
          }

          if (numeric) {
            if (integer) {
              final number = int.tryParse(text);

              if (number == null || number < 0) {
                return 'Enter a non-negative integer';
              }
            } else {
              final number = double.tryParse(text);

              if (number == null ||
                  !number.isFinite ||
                  number <= 0) {
                return 'Enter a positive number';
              }
            }
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Property'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Update your listing',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Current status: '
              '${widget.property.status.toUpperCase()}',
            ),

            const SizedBox(height: 24),

            _field(
              _title,
              'Property title',
              minLength: 3,
              maxLength: 120,
            ),

            _field(
              _description,
              'Description',
              maxLines: 4,
              maxLength: 5000,
            ),

            _field(_city, 'City'),

            _field(_address, 'Address'),

            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(
                labelText: 'Property type',
                border: OutlineInputBorder(),
              ),
              items: _propertyTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type),
                );
              }).toList(),
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _type = value);
                      }
                    },
            ),

            const SizedBox(height: 16),

            _field(
              _price,
              'Price (USD)',
              numeric: true,
            ),

            _field(
              _area,
              'Area (sq ft)',
              numeric: true,
            ),

            Row(
              children: [
                Expanded(
                  child: _field(
                    _bedrooms,
                    'Bedrooms',
                    numeric: true,
                    integer: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _field(
                    _bathrooms,
                    'Bathrooms',
                    numeric: true,
                    integer: true,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            const Text(
              'Amenities',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableAmenities.map((item) {
                return FilterChip(
                  label: Text(item),
                  selected: _amenities.contains(item),
                  onSelected: _saving
                      ? null
                      : (selected) {
                          setState(() {
                            if (selected) {
                              _amenities.add(item);
                            } else {
                              _amenities.remove(item);
                            }
                          });
                        },
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            Text(
              'Property Images (${_images.length}/10)',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Add HTTPS image links to create '
              'a property gallery.',
            ),

            const SizedBox(height: 16),

            TextField(
              controller: _imageController,
              enabled: !_saving,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Image URL',
                hintText: 'https://...',
                suffixIcon: IconButton(
                  onPressed: _saving ? null : _addImage,
                  icon: const Icon(Icons.add_circle),
                  tooltip: 'Add image',
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (_images.isEmpty)
              Container(
                height: 130,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.image_outlined, size: 40),
                      SizedBox(height: 8),
                      Text('No property images'),
                    ],
                  ),
                ),
              ),

            if (_images.isNotEmpty)
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(16),
                          child: CachedNetworkImage(
                            imageUrl: _images[index],
                            width: 180,
                            height: 150,
                            memCacheWidth: 600,
                            fit: BoxFit.cover,
                            placeholder: (_, _) =>
                                const SizedBox(
                              width: 180,
                              child: Center(
                                child:
                                    CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (_, _, _) =>
                                Container(
                              width: 180,
                              height: 150,
                              color: Colors.grey.shade200,
                              child: const Icon(
                                Icons.broken_image,
                              ),
                            ),
                          ),
                        ),

                        Positioned(
                          top: 5,
                          right: 5,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            child: IconButton(
                              tooltip: 'Remove image',
                              icon: const Icon(
                                Icons.close,
                                color: Colors.red,
                              ),
                              onPressed: _saving
                                  ? null
                                  : () {
                                      setState(() {
                                        _images.removeAt(
                                          index,
                                        );
                                      });
                                    },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

            const SizedBox(height: 30),

            FilledButton.icon(
              onPressed: _saving
                  ? null
                  : () => _save(widget.property.status),
              icon: const Icon(Icons.save_outlined),
              label: Text(
                _saving ? 'Saving...' : 'Save Changes',
              ),
            ),

            const SizedBox(height: 12),

            if (widget.property.status != 'published')
              FilledButton.icon(
                onPressed: _saving
                    ? null
                    : () => _save('published'),
                icon: const Icon(Icons.publish),
                label: const Text('Publish Property'),
              ),

            const SizedBox(height: 12),

            OutlinedButton(
              onPressed: _saving
                  ? null
                  : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
