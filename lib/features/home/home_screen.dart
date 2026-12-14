import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../seller/edit_property_screen.dart';
import '../bookings/bookings_screen.dart';
import '../chat/chat_list_screen.dart';
import '../search/property_filter_screen.dart';
import '../favorites/favorites_screen.dart';
import '../../models/property_model.dart';
import '../../repositories/property_repository.dart';
import '../../services/auth_service.dart';
import '../../services/remote_config_service.dart';
import '../../services/notification_service.dart';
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

  PropertyFilters _filters = const PropertyFilters();

  final _searchController = TextEditingController();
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _editProperty(Property property) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditPropertyScreen(property: property)),
    );
  }

  bool get _hasActiveFilters =>
      _search.isNotEmpty ||
      _type != 'All' ||
      _filters.minPrice > 0 ||
      _filters.maxPrice.isFinite ||
      _filters.bedrooms > 0 ||
      _filters.amenities.isNotEmpty ||
      _filters.sort != 'Default';

  Future<void> _openFilters() async {
    final result = await Navigator.push<PropertyFilters>(
      context,
      MaterialPageRoute(
        builder: (_) => PropertyFilterScreen(initial: _filters),
      ),
    );

    if (result != null && mounted) {
      setState(() => _filters = result);
    }
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _search = '';
      _type = 'All';
      _filters = const PropertyFilters();
    });
  }

  Future<void> _addProperty() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddPropertyScreen()),
    );
  }

  Future<void> _archive(Property property) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive property?'),
        content: const Text(
          'This property will no longer appear in the marketplace.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _repository.archiveProperty(property.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Property archived successfully')),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to archive property')),
      );
    }
  }

  List<Property> _filterProperties(List<Property> source) {
    final properties = source.where((p) {
      final matchesType = _type == 'All' || p.type == _type;

      final matchesSearch = '${p.title} ${p.city} ${p.address}'
          .toLowerCase()
          .contains(_search);

      final matchesPrice =
          p.price >= _filters.minPrice && p.price <= _filters.maxPrice;

      final matchesBedrooms = p.bedrooms >= _filters.bedrooms;

      final matchesAmenities = _filters.amenities.every(
        (amenity) => p.amenities.contains(amenity),
      );

      return matchesType &&
          matchesSearch &&
          matchesPrice &&
          matchesBedrooms &&
          matchesAmenities;
    }).toList();

    switch (_filters.sort) {
      case 'Price: Low to High':
        properties.sort((a, b) => a.price.compareTo(b.price));
        break;

      case 'Price: High to Low':
        properties.sort((a, b) => b.price.compareTo(a.price));
        break;

      case 'Largest Area':
        properties.sort((a, b) => b.area.compareTo(a.area));
        break;
    }

    return properties;
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _explore(),
      isSeller ? _myListings() : const FavoritesScreen(),
      const ChatListScreen(),
      const BookingsScreen(),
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
        ValueListenableBuilder<String?>(
          valueListenable: NotificationService.announcement,
          builder: (context, message, child) {
            if (message == null) {
              return const SizedBox.shrink();
            }

            return Card(
              color: Colors.green.shade50,
              child: ListTile(
                leading: const Icon(
                  Icons.notifications_active,
                  color: AppTheme.primary,
                ),
                title: const Text('PropertyPulse notification'),
                subtitle: Text(message),
                trailing: IconButton(
                  tooltip: 'Dismiss notification',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    NotificationService.announcement.value = null;
                  },
                ),
              ),
            );
          },
        ),

        if (RemoteConfigService.announcement.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.campaign_outlined, color: AppTheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      RemoteConfigService.announcement,
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        Text(
          'Hello, ${widget.profile['name']}!',
          style: const TextStyle(fontSize: 16, color: AppTheme.primary),
        ),

        const SizedBox(height: 8),

        Text(
          isSeller ? 'Grow your property business.' : 'Find your dream home.',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: AppTheme.dark,
          ),
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search city or property',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _search = '';
                            });
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  setState(() {
                    _search = value.toLowerCase().trim();
                  });
                },
              ),
            ),

            const SizedBox(width: 10),

            IconButton.filled(
              tooltip: 'Advanced filters',
              onPressed: _openFilters,
              icon: const Icon(Icons.tune),
            ),
          ],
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

        if (_hasActiveFilters)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (_filters.minPrice > 0)
                  Chip(
                    label: Text(
                      'Min: \$${_filters.minPrice.toStringAsFixed(0)}',
                    ),
                  ),

                if (_filters.maxPrice.isFinite)
                  Chip(
                    label: Text(
                      'Max: \$${_filters.maxPrice.toStringAsFixed(0)}',
                    ),
                  ),

                if (_filters.bedrooms > 0)
                  Chip(label: Text('${_filters.bedrooms}+ bedrooms')),

                ..._filters.amenities.map(
                  (amenity) => Chip(label: Text(amenity)),
                ),

                if (_filters.sort != 'Default')
                  Chip(label: Text(_filters.sort)),

                TextButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Clear all'),
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.home_work_outlined,
                color: Colors.white,
                size: 42,
              ),

              const SizedBox(height: 14),

              Text(
                isSeller
                    ? 'Reach your next buyer.'
                    : 'Your next chapter starts here.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                isSeller
                    ? 'Publish and manage your property listings.'
                    : 'Discover properties that match your lifestyle.',
                style: const TextStyle(color: Colors.white70),
              ),

              if (isSeller) ...[
                const SizedBox(height: 16),

                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primary,
                  ),
                  onPressed: _addProperty,
                  icon: const Icon(Icons.add),
                  label: const Text('Create listing'),
                ),
              ],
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
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Unable to load properties. '
                  'Check your internet connection.',
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final properties = _filterProperties(snapshot.data!);

            if (properties.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off,
                      size: 60,
                      color: AppTheme.primary,
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'No matching properties found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      _hasActiveFilters
                          ? 'Try changing your search or filters.'
                          : 'Published properties will appear here.',
                      textAlign: TextAlign.center,
                    ),

                    if (_hasActiveFilters) ...[
                      const SizedBox(height: 16),

                      OutlinedButton(
                        onPressed: _resetFilters,
                        child: const Text('Reset filters'),
                      ),
                    ],
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${properties.length} '
                  '${properties.length == 1 ? 'property' : 'properties'} found',
                  style: const TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 14),

                ...properties.map(_propertyCard),
              ],
            );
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
                      child: const Icon(
                        Icons.house_outlined,
                        size: 70,
                        color: AppTheme.primary,
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: property.imageUrls.first,
                      fit: BoxFit.cover,
                      memCacheWidth: 800,

                      placeholder: (_, _) =>
                          const Center(child: CircularProgressIndicator()),

                      errorWidget: (_, _, _) => Container(
                        color: Colors.green.shade50,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                        ),
                      ),
                    ),
            ),

            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          price,
                          style: const TextStyle(
                            fontSize: 26,
                            color: AppTheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      Chip(label: Text(property.type)),
                    ],
                  ),

                  const SizedBox(height: 6),

                  Text(
                    property.title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 18),

                      const SizedBox(width: 4),

                      Expanded(child: Text(property.city)),
                    ],
                  ),

                  const Divider(height: 24),

                  Wrap(
                    spacing: 14,
                    runSpacing: 10,
                    children: [
                      _propertyFeature(
                        Icons.bed_outlined,
                        '${property.bedrooms} beds',
                      ),

                      _propertyFeature(
                        Icons.bathtub_outlined,
                        '${property.bathrooms} baths',
                      ),

                      _propertyFeature(
                        Icons.square_foot,
                        '${property.area.toStringAsFixed(0)} sq ft',
                      ),
                    ],
                  ),

                  if (property.amenities.isNotEmpty) ...[
                    const SizedBox(height: 14),

                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: property.amenities
                          .take(3)
                          .map(
                            (amenity) => Chip(
                              label: Text(
                                amenity,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _propertyFeature(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppTheme.primary),

        const SizedBox(width: 5),

        Text(label, style: const TextStyle(fontSize: 13)),
      ],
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
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.home_work_outlined,
                    size: 70,
                    color: AppTheme.primary,
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Create your first property listing.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18),
                  ),

                  const SizedBox(height: 16),

                  FilledButton.icon(
                    onPressed: _addProperty,
                    icon: const Icon(Icons.add),
                    label: const Text('Create listing'),
                  ),
                ],
              ),
            ),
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
                    Chip(
                      avatar: Icon(
                        property.status == 'published'
                            ? Icons.check_circle_outline
                            : property.status == 'draft'
                            ? Icons.edit_note
                            : Icons.archive_outlined,
                        size: 18,
                      ),
                      label: Text(property.status.toUpperCase()),
                    ),

                    const Spacer(),

                    // Edit property button
                    IconButton(
                      onPressed: () => _editProperty(property),
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit property',
                      color: AppTheme.primary,
                    ),

                    // Archive property button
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
        const CircleAvatar(
          radius: 48,
          backgroundColor: AppTheme.primary,
          child: Icon(Icons.person, size: 48, color: Colors.white),
        ),

        const SizedBox(height: 20),

        Text(
          '${widget.profile['name']}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        Center(
          child: Chip(
            label: Text(isSeller ? 'Seller Account' : 'Buyer Account'),
          ),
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

              const Divider(height: 1),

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

        const SizedBox(height: 24),

        const Text(
          'PropertyPulse v1.0.0',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}
