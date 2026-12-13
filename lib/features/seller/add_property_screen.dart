import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/property_model.dart';
import '../../repositories/property_repository.dart';

class AddPropertyScreen extends StatefulWidget {
  const AddPropertyScreen({super.key});

  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends State<AddPropertyScreen> {
  final _form = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _price = TextEditingController();
  final _area = TextEditingController();
  final _beds = TextEditingController();
  final _baths = TextEditingController();
  final _image = TextEditingController();

  String _type = 'House';
  bool _loading = false;
  final Set<String> _amenities = {};

  Future<void> _save(String status) async {
    if (!_form.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw StateError('Sign in required');

      final property = Property(
        id: '',
        sellerId: user.uid,
        title: _title.text.trim(),
        description: _description.text.trim(),
        city: _city.text.trim(),
        address: _address.text.trim(),
        type: _type,
        price: double.parse(_price.text),
        area: double.parse(_area.text),
        bedrooms: int.parse(_beds.text),
        bathrooms: int.parse(_baths.text),
        amenities: _amenities.toList(),
        imageUrls: _image.text.trim().isEmpty ? [] : [_image.text.trim()],
        status: status,
      );

      await PropertyRepository().createProperty(property);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to save listing. Please retry.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    bool numeric = false,
    bool integer = false,
    bool optional = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: numeric
            ? TextInputType.numberWithOptions(decimal: !integer)
            : TextInputType.text,
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          final text = value?.trim() ?? '';

          if (optional && text.isEmpty) return null;
          if (text.isEmpty) return 'Required';

          if (controller == _title && (text.length < 3 || text.length > 120)) {
            return 'Enter 3–120 characters';
          }

          if (controller == _description && text.length > 5000) {
            return 'Description is too long';
          }

          if (numeric) {
            final number = integer ? int.tryParse(text) : double.tryParse(text);

            if (number == null ||
                !number.isFinite ||
                number < 0 ||
                (!integer && number == 0)) {
              return 'Enter a valid number';
            }
          }

          if (controller == _image) {
            final uri = Uri.tryParse(text);
            if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
              return 'Enter a valid HTTPS image URL';
            }
          }

          return null;
        },
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _city,
      _address,
      _price,
      _area,
      _beds,
      _baths,
      _image,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create listing')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Tell us about your property',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _field('Property title', _title),
            _field('Description', _description),
            _field('City', _city),
            _field('Address', _address),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Property type'),
              items: ['House', 'Apartment', 'Condo', 'Townhouse']
                  .map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _type = value);
                }
              },
            ),
            const SizedBox(height: 14),
            _field('Price (USD)', _price, numeric: true),
            _field('Area (sq ft)', _area, numeric: true),
            _field('Bedrooms', _beds, numeric: true, integer: true),
            _field('Bathrooms', _baths, numeric: true, integer: true),
            _field('Image URL (optional)', _image, optional: true),
            const Text(
              'Amenities',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children:
                  [
                    'Parking',
                    'Pool',
                    'Gym',
                    'Garden',
                    'Balcony',
                    'Security',
                    'Pet Friendly',
                  ].map((amenity) {
                    return FilterChip(
                      label: Text(amenity),
                      selected: _amenities.contains(amenity),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _amenities.add(amenity);
                          } else {
                            _amenities.remove(amenity);
                          }
                        });
                      },
                    );
                  }).toList(),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : () => _save('published'),
              child: Text(_loading ? 'Saving...' : 'Publish property'),
            ),
            OutlinedButton(
              onPressed: _loading ? null : () => _save('draft'),
              child: const Text('Save as draft'),
            ),
          ],
        ),
      ),
    );
  }
}
