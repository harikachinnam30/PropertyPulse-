import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/property_model.dart';
import '../../repositories/property_repository.dart';
import '../../repositories/favorites_repository.dart';
import '../properties/property_details_screen.dart';
import '../comparison/comparison_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _favorites = FavoritesRepository();
  final Set<String> _selected = {};

  late final Stream<Set<String>> _saved;
  late final Stream<List<Property>> _properties;

  @override
  void initState() {
    super.initState();
    _saved = _favorites.watchFavorites();
    _properties = PropertyRepository().getPublishedProperties();
  }

  Future<void> _remove(String id) async {
    try {
      await _favorites.toggleFavorite(id);
      if (mounted) {
        setState(() => _selected.remove(id));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to remove favorite')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Set<String>>(
      stream: _saved,
      builder: (context, savedSnapshot) {
        if (savedSnapshot.hasError) {
          return const Center(child: Text('Unable to load favorites'));
        }

        if (!savedSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return StreamBuilder<List<Property>>(
          stream: _properties,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Unable to load properties'));
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final properties = snapshot.data!
                .where((p) => savedSnapshot.data!.contains(p.id))
                .toList();

            final selected = properties
                .where((p) => _selected.contains(p.id))
                .toList();

            if (properties.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite_border, size: 64),
                    SizedBox(height: 16),
                    Text('No saved properties yet'),
                    Text('Save homes from Explore.'),
                  ],
                ),
              );
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Your saved homes',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('${selected.length}/3 selected for comparison'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: selected.length < 2
                            ? null
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ComparisonScreen(properties: selected),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.compare_arrows),
                        label: const Text('Compare properties'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: properties.length,
                    itemBuilder: (context, index) {
                      final p = properties[index];

                      return Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: SizedBox(
                                width: 65,
                                height: 65,
                                child: p.imageUrls.isEmpty
                                    ? const Icon(Icons.house)
                                    : CachedNetworkImage(
                                        imageUrl: p.imageUrls.first,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) =>
                                            const Icon(Icons.broken_image),
                                      ),
                              ),
                              title: Text(p.title),
                              subtitle: Text(
                                '${p.city}\n'
                                '${NumberFormat.simpleCurrency(name: 'USD').format(p.price)}',
                              ),
                              trailing: IconButton(
                                tooltip: 'Remove favorite',
                                icon: const Icon(
                                  Icons.favorite,
                                  color: Colors.red,
                                ),
                                onPressed: () => _remove(p.id),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PropertyDetailsScreen(property: p),
                                ),
                              ),
                            ),
                            CheckboxListTile(
                              title: const Text('Select for comparison'),
                              value: _selected.contains(p.id),
                              onChanged: (value) {
                                setState(() {
                                  if (value == true) {
                                    if (selected.length < 3) {
                                      _selected.add(p.id);
                                    } else {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Compare up to 3 properties',
                                              ),
                                            ),
                                          );
                                    }
                                  } else {
                                    _selected.remove(p.id);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
