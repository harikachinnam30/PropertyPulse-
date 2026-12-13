import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/property_model.dart';

class PropertyDetailsScreen extends StatelessWidget {
  final Property property;

  const PropertyDetailsScreen({super.key, required this.property});

  @override
  Widget build(BuildContext context) {
    final price = NumberFormat.currency(
      symbol: '\$',
      decimalDigits: 0,
    ).format(property.price);

    return Scaffold(
      appBar: AppBar(title: const Text('Property details')),
      body: ListView(
        children: [
          SizedBox(
            height: 280,
            child: property.imageUrls.isEmpty
                ? Container(
                    color: Colors.green.shade50,
                    child: const Icon(Icons.home_work_outlined, size: 90),
                  )
                : PageView(
                    children: property.imageUrls.map((url) {
                      return CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        placeholder: (_, _) =>
                            const Center(child: CircularProgressIndicator()),
                        errorWidget: (_, _, _) =>
                            const Icon(Icons.broken_image, size: 60),
                      );
                    }).toList(),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF245C48),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  property.title,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text('${property.address}, ${property.city}'),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text('${property.bedrooms} Beds')),
                    Chip(label: Text('${property.bathrooms} Baths')),
                    Chip(label: Text('${property.area} sq ft')),
                    Chip(label: Text(property.type)),
                  ],
                ),
                const Divider(height: 36),
                const Text(
                  'About this property',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(property.description),
                const Divider(height: 36),
                const Text(
                  'Amenities',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (property.amenities.isEmpty)
                  const Text('No amenities specified'),
                Wrap(
                  spacing: 8,
                  children: property.amenities
                      .map((a) => Chip(label: Text(a)))
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
