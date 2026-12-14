import 'package:flutter/material.dart';

class PropertyFilters {
  final double minPrice;
  final double maxPrice;
  final int bedrooms;
  final Set<String> amenities;
  final String sort;

  const PropertyFilters({
    this.minPrice = 0,
    this.maxPrice = double.infinity,
    this.bedrooms = 0,
    this.amenities = const {},
    this.sort = 'Default',
  });
}

class PropertyFilterScreen extends StatefulWidget {
  final PropertyFilters initial;

  const PropertyFilterScreen({super.key, required this.initial});

  @override
  State<PropertyFilterScreen> createState() => _PropertyFilterScreenState();
}

class _PropertyFilterScreenState extends State<PropertyFilterScreen> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _min;
  late final TextEditingController _max;

  late int _bedrooms;
  late Set<String> _amenities;
  late String _sort;

  @override
  void initState() {
    super.initState();

    _min = TextEditingController(
      text: widget.initial.minPrice == 0
          ? ''
          : widget.initial.minPrice.toStringAsFixed(0),
    );

    _max = TextEditingController(
      text: widget.initial.maxPrice.isInfinite
          ? ''
          : widget.initial.maxPrice.toStringAsFixed(0),
    );

    _bedrooms = widget.initial.bedrooms;
    _amenities = {...widget.initial.amenities};
    _sort = widget.initial.sort;
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  String? _validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final number = double.tryParse(value.trim());

    if (number == null || !number.isFinite || number < 0) {
      return 'Enter a valid price';
    }

    return null;
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;

    final min = double.tryParse(_min.text) ?? 0;
    final max = double.tryParse(_max.text) ?? double.infinity;

    if (min > max) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum price cannot exceed maximum price'),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      PropertyFilters(
        minPrice: min,
        maxPrice: max,
        bedrooms: _bedrooms,
        amenities: {..._amenities},
        sort: _sort,
      ),
    );
  }

  void _reset() {
    setState(() {
      _min.clear();
      _max.clear();
      _bedrooms = 0;
      _amenities.clear();
      _sort = 'Default';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced filters'),
        actions: [TextButton(onPressed: _reset, child: const Text('Reset'))],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Find your perfect match',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            const Text(
              'Price range',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _min,
              keyboardType: TextInputType.number,
              validator: _validatePrice,
              decoration: const InputDecoration(
                labelText: 'Minimum price',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _max,
              keyboardType: TextInputType.number,
              validator: _validatePrice,
              decoration: const InputDecoration(
                labelText: 'Maximum price',
                prefixText: '\$ ',
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Minimum bedrooms',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: List.generate(6, (index) {
                return ChoiceChip(
                  label: Text(index == 0 ? 'Any' : '$index+'),
                  selected: _bedrooms == index,
                  onSelected: (_) {
                    setState(() => _bedrooms = index);
                  },
                );
              }),
            ),
            const SizedBox(height: 24),
            const Text(
              'Amenities',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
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
            const Text(
              'Sort properties',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _sort,
              items:
                  [
                    'Default',
                    'Price: Low to High',
                    'Price: High to Low',
                    'Largest Area',
                  ].map((value) {
                    return DropdownMenuItem(value: value, child: Text(value));
                  }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _sort = value);
                }
              },
            ),
            const SizedBox(height: 30),
            FilledButton.icon(
              onPressed: _apply,
              icon: const Icon(Icons.search),
              label: const Text('Apply filters'),
            ),
          ],
        ),
      ),
    );
  }
}
