import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/property_model.dart';
import '../../repositories/property_repository.dart';
import '../../services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../seller/add_property_screen.dart';
import '../properties/property_details_screen.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const HomeScreen({super.key, required this.profile});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  String _search = '';
  String _type = 'All';

  final _repository = PropertyRepository();

  late final Stream<List<Property>> _published;
  late final Stream<List<Property>> _owned;

  bool get isSeller => widget.profile['role'] == 'seller';

  @override
  void initState() {
    super.initState();
    _published = _repository.getPublishedProperties();
    _owned = _repository.getSellerProperties(
      FirebaseAuth.instance.currentUser!.uid,
    );
  }

  Future<void> _addProperty() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddPropertyScreen()),
    );
  }

  Future<void> _archive(Property property) async {
    try {
      await _repository.archiveProperty(property.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to archive property')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _explore(),
      isSeller ? _myListings() : _pending('Saved properties'),
      _pending('Messages'),
      _pending('Bookings'),
      _profile(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'PropertyPulse',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (isSeller)
            IconButton(
              tooltip: 'Create listing',
              onPressed: _addProperty,
              icon: const Icon(Icons.add_circle_outline),
            ),
        ],
      ),
      body: screens[_index],
      floatingActionButton: isSeller && _index == 1
          ? FloatingActionButton.extended(
              onPressed: _addProperty,
              icon: const Icon(Icons.add),
              label: const Text('New listing'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          setState(() => _index = index);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(
              isSeller ? Icons.home_work_outlined : Icons.favorite_outline,
            ),
            label: isSeller ? 'Listings' : 'Saved',
          ),
          const NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Bookings',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _explore() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Hello, ${widget.profile['name']}!',
          style: const TextStyle(fontSize: 16, color: AppTheme.primary),
        ),
        const SizedBox(height: 8),
        const Text(
          'Find your dream home.',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: AppTheme.dark,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search city or property',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) {
            setState(() => _search = value.toLowerCase().trim());
          },
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'House', 'Apartment', 'Condo', 'Townhouse'].map((
              type,
            ) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(type),
                  selected: _type == type,
                  onSelected: (_) {
                    setState(() => _type = type);
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.home_work_outlined, color: Colors.white, size: 42),
              SizedBox(height: 14),
              Text(
                'Your next chapter starts here.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Discover properties that match your lifestyle.',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const Text(
          'Explore properties',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        StreamBuilder<List<Property>>(
          stream: _published,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Unable to load properties.');
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final properties = snapshot.data!.where((p) {
              final matchesType = _type == 'All' || p.type == _type;

              final matchesSearch = '${p.title} ${p.city} ${p.address}'
                  .toLowerCase()
                  .contains(_search);

              return matchesType && matchesSearch;
            }).toList();

            if (properties.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(30),
                child: Column(
                  children: [
                    Icon(Icons.search_off, size: 48),
                    SizedBox(height: 12),
                    Text('No matching properties found.'),
                  ],
                ),
              );
            }

            return Column(children: properties.map(_propertyCard).toList());
          },
        ),
      ],
    );
  }

  Widget _propertyCard(Property property) {
    final price = NumberFormat.currency(
      symbol: '\$',
      decimalDigits: 0,
    ).format(property.price);

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PropertyDetailsScreen(property: property),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 190,
              width: double.infinity,
              child: property.imageUrls.isEmpty
                  ? Container(
                      color: Colors.green.shade50,
                      child: const Icon(Icons.house_outlined, size: 70),
                    )
                  : CachedNetworkImage(
                      imageUrl: property.imageUrls.first,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => const Icon(Icons.broken_image),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    price,
                    style: const TextStyle(
                      fontSize: 26,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    property.title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(property.city),
                  const SizedBox(height: 12),
                  Text(
                    '${property.bedrooms} beds • '
                    '${property.bathrooms} baths • '
                    '${property.area.toStringAsFixed(0)} sq ft',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _myListings() {
    return StreamBuilder<List<Property>>(
      stream: _owned,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load your listings'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final properties = snapshot.data!;

        if (properties.isEmpty) {
          return const Center(
            child: Text('Create your first property listing.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          itemCount: properties.length,
          itemBuilder: (context, index) {
            final property = properties[index];

            return Column(
              children: [
                _propertyCard(property),
                Row(
                  children: [
                    Chip(label: Text(property.status)),
                    const Spacer(),
                    if (property.status != 'archived')
                      TextButton.icon(
                        onPressed: () => _archive(property),
                        icon: const Icon(Icons.archive_outlined),
                        label: const Text('Archive'),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
            );
          },
        );
      },
    );
  }

  Widget _profile() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const CircleAvatar(radius: 48, child: Icon(Icons.person, size: 48)),
        const SizedBox(height: 20),
        Text(
          '${widget.profile['name']}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Email'),
                subtitle: Text('${widget.profile['email']}'),
              ),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Account type'),
                subtitle: Text('${widget.profile['role']}'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () async {
            try {
              await AuthService().logout();
            } catch (_) {
              if (!mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Sign out failed')));
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }

  Widget _pending(String title) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.construction_outlined, size: 50),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 24)),
          const Text('Feature under development'),
        ],
      ),
    );
  }
}
