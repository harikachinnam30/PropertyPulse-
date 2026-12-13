import 'package:cloud_firestore/cloud_firestore.dart';

class Property {
  final String id;
  final String sellerId;
  final String title;
  final String description;
  final String city;
  final String address;
  final String type;
  final double price;
  final int bedrooms;
  final int bathrooms;
  final double area;
  final List<String> amenities;
  final List<String> imageUrls;
  final String status;

  const Property({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.city,
    required this.address,
    required this.type,
    required this.price,
    required this.bedrooms,
    required this.bathrooms,
    required this.area,
    required this.amenities,
    required this.imageUrls,
    required this.status,
  });

  factory Property.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;

    return Property(
      id: doc.id,
      sellerId: data['sellerId'] as String,
      title: data['title'] as String,
      description: data['description'] as String,
      city: data['city'] as String,
      address: data['address'] as String,
      type: data['type'] as String,
      price: (data['price'] as num).toDouble(),
      bedrooms: (data['bedrooms'] as num).toInt(),
      bathrooms: (data['bathrooms'] as num).toInt(),
      area: (data['area'] as num).toDouble(),
      amenities: List<String>.from(data['amenities'] ?? []),
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      status: data['status'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sellerId': sellerId,
      'title': title,
      'description': description,
      'city': city,
      'address': address,
      'type': type,
      'price': price,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'area': area,
      'amenities': amenities,
      'imageUrls': imageUrls,
      'status': status,
    };
  }
}
