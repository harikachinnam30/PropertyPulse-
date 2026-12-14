import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../services/analytics_service.dart';
import '../../services/remote_config_service.dart';

import '../valuation/valuation_screen.dart';
import '../recommendations/recommendation_section.dart';
import '../bookings/book_property_screen.dart';
import '../../models/property_model.dart';
import '../../repositories/favorites_repository.dart';
import '../../repositories/chat_repository.dart';
import '../../core/theme/app_theme.dart';
import '../chat/chat_screen.dart';

class PropertyDetailsScreen extends StatefulWidget {
  final Property property;

  const PropertyDetailsScreen({super.key, required this.property});

  @override
  State<PropertyDetailsScreen> createState() => _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends State<PropertyDetailsScreen> {
  final _favorites = FavoritesRepository();

  bool _openingChat = false;
  bool _saving = false;

  late final Stream<Set<String>> _saved;

  Property get property => widget.property;

  bool get isOwner =>
      FirebaseAuth.instance.currentUser?.uid == property.sellerId;

  bool get canInteract => !isOwner && property.status == 'published';

  @override
  void initState() {
    super.initState();

    _saved = _favorites.watchFavorites();

    // Track property views using Firebase Analytics.
    _track(() => AnalyticsService.propertyViewed(property.id));
  }

  // Analytics failures must not interrupt normal app features.
  void _track(Future<void> Function() event) {
    unawaited(_recordAnalytics(event));
  }

  Future<void> _recordAnalytics(Future<void> Function() event) async {
    try {
      await event();
    } catch (e) {
      debugPrint('Analytics unavailable: $e');
    }
  }

  // Add or remove favorite.
  Future<void> _toggleFavorite(bool wasSaved) async {
    if (_saving) return;

    setState(() => _saving = true);

    try {
      await _favorites.toggleFavorite(property.id);

      if (!wasSaved) {
        _track(AnalyticsService.favoriteAdded);
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update favorites')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // Open appointment booking screen.
  Future<void> _bookAppointment() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BookPropertyScreen(property: property)),
    );
  }

  // Open AI valuation screen.
  Future<void> _openValuation() async {
    if (!RemoteConfigService.valuationEnabled) {
      return;
    }

    _track(AnalyticsService.valuationRequested);

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ValuationScreen(property: property)),
    );
  }

  // Start conversation with seller.
  Future<void> _contactSeller() async {
    if (_openingChat) return;

    setState(() => _openingChat = true);

    try {
      final id = await ChatRepository().startChat(property);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: id, title: property.title),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Unable to contact seller')));
    } finally {
      if (mounted) {
        setState(() => _openingChat = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = NumberFormat.currency(
      symbol: '\$',
      decimalDigits: 0,
    ).format(property.price);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Property details'),
        actions: [
          if (canInteract)
            StreamBuilder<Set<String>>(
              stream: _saved,
              builder: (context, snapshot) {
                final saved = snapshot.data?.contains(property.id) ?? false;

                return IconButton(
                  tooltip: saved ? 'Remove favorite' : 'Save property',
                  icon: Icon(
                    saved ? Icons.favorite : Icons.favorite_border,
                    color: saved ? Colors.red : null,
                  ),
                  onPressed: !snapshot.hasData || _saving
                      ? null
                      : () => _toggleFavorite(saved),
                );
              },
            ),
        ],
      ),

      body: ListView(
        children: [
          // Property image gallery.
          SizedBox(
            height: 280,
            child: property.imageUrls.isEmpty
                ? Container(
                    color: Colors.green.shade50,
                    child: const Icon(
                      Icons.home_work_outlined,
                      size: 90,
                      color: AppTheme.primary,
                    ),
                  )
                : PageView.builder(
                    itemCount: property.imageUrls.length,
                    itemBuilder: (context, index) {
                      return CachedNetworkImage(
                        imageUrl: property.imageUrls[index],
                        fit: BoxFit.cover,
                        memCacheWidth: 1200,
                        placeholder: (_, _) =>
                            const Center(child: CircularProgressIndicator()),
                        errorWidget: (_, _, _) =>
                            const Icon(Icons.broken_image, size: 60),
                      );
                    },
                  ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Property price.
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),

                const SizedBox(height: 8),

                // Property title.
                Text(
                  property.title,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                // Property location.
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text('${property.address}, ${property.city}'),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Property specifications.
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text('${property.bedrooms} Beds')),
                    Chip(label: Text('${property.bathrooms} Baths')),
                    Chip(
                      label: Text('${property.area.toStringAsFixed(0)} sq ft'),
                    ),
                    Chip(label: Text(property.type)),
                  ],
                ),

                // Appointment booking card.
                if (canInteract) ...[
                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.calendar_month,
                          size: 36,
                          color: AppTheme.primary,
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Interested in this property?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Schedule an appointment to visit '
                          'this property in person.',
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _bookAppointment,
                            icon: const Icon(Icons.event_available),
                            label: const Text('Book appointment'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const Divider(height: 36),

                // Property description.
                const Text(
                  'About this property',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                Text(property.description),

                const Divider(height: 36),

                // Property amenities.
                const Text(
                  'Amenities',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                if (property.amenities.isEmpty)
                  const Text('No amenities specified'),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: property.amenities
                      .map((amenity) => Chip(label: Text(amenity)))
                      .toList(),
                ),

                const SizedBox(height: 24),

                // Owner information.
                if (isOwner) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: AppTheme.primary,
                        ),
                        SizedBox(width: 10),
                        Expanded(child: Text('This is your property listing.')),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],

                // AI valuation controlled by Remote Config.
                if (RemoteConfigService.valuationEnabled) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openValuation,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('AI Property Valuation'),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],

                // Recommendations controlled by Remote Config.
                if (canInteract && RemoteConfigService.recommendationsEnabled)
                  RecommendationSection(reference: property),
              ],
            ),
          ),
        ],
      ),

      // Buyer actions.
      bottomNavigationBar: canInteract
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: _bookAppointment,
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('Schedule viewing'),
                    ),

                    const SizedBox(height: 8),

                    OutlinedButton.icon(
                      onPressed: _openingChat ? null : _contactSeller,
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: Text(
                        _openingChat
                            ? 'Opening conversation...'
                            : 'Contact seller',
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
