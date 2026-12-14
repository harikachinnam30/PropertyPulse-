import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/property_model.dart';
import '../../repositories/property_repository.dart';
import '../../services/recommendation_service.dart';
import '../../core/theme/app_theme.dart';
import '../properties/property_details_screen.dart';

class RecommendationSection extends StatefulWidget {
  final Property reference;

  const RecommendationSection({super.key, required this.reference});

  @override
  State<RecommendationSection> createState() => _RecommendationSectionState();
}

class _RecommendationSectionState extends State<RecommendationSection> {
  late final Stream<List<Property>> _properties;

  @override
  void initState() {
    super.initState();

    _properties = PropertyRepository().getPublishedProperties();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Property>>(
      stream: _properties,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Recommendations are temporarily unavailable.');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final recommendations = RecommendationService.recommend(
          reference: widget.reference,
          candidates: snapshot.data!,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 36),

            const Row(
              children: [
                Icon(Icons.auto_awesome, color: AppTheme.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recommended properties',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'Intelligent recommendations based on '
              'property similarity.',
            ),

            const SizedBox(height: 16),

            if (recommendations.isEmpty)
              const Text(
                'No sufficiently similar properties '
                'are currently available.',
              ),

            ...recommendations.map((item) => _recommendationCard(item)),
          ],
        );
      },
    );
  }

  Widget _recommendationCard(PropertyRecommendation recommendation) {
    final property = recommendation.property;

    final price = NumberFormat.currency(
      symbol: '\$',
      decimalDigits: 0,
    ).format(property.price);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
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
              height: 150,
              width: double.infinity,
              child: property.imageUrls.isEmpty
                  ? Container(
                      color: Colors.green.shade50,
                      child: const Icon(
                        Icons.home_work_outlined,
                        size: 60,
                        color: AppTheme.primary,
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: property.imageUrls.first,
                      fit: BoxFit.cover,
                      memCacheWidth: 800,
                      errorWidget: (_, _, _) => const Icon(Icons.broken_image),
                    ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    price,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    property.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(property.city),

                  const SizedBox(height: 12),

                  Text(
                    '${recommendation.matchPercentage}% '
                    'similarity',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  LinearProgressIndicator(
                    value: recommendation.score,
                    color: AppTheme.primary,
                    backgroundColor: Colors.green.shade50,
                  ),

                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: recommendation.reasons
                        .map(
                          (reason) => Chip(
                            label: Text(
                              reason,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
