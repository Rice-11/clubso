import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewDeliveryTrackingCard extends StatelessWidget {
  const PreviewDeliveryTrackingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: dsAppBar('Delivery Tracking Card'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 48),
        children: const [
          DsSection(
            'Food Delivery Card',
            rules: [
              'Large media header with rounded corners and generous outer radius',
              'Primary content row: logo badge + item title + info-colored price',
              'Route row: origin/destination points with dotted vertical connector',
              'Static sample only for catalog preview',
            ],
          ),
          _DeliveryCardSpecimen(),
        ],
      ),
    );
  }
}

class _DeliveryCardSpecimen extends StatelessWidget {
  const _DeliveryCardSpecimen();

  @override
  Widget build(BuildContext context) {
    return DsLightSurface(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 420),
          child: const _DeliveryTrackingCard(),
        ),
      ),
    );
  }
}

class _DeliveryTrackingCard extends StatelessWidget {
  const _DeliveryTrackingCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.grey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                height: 190,
                width: double.infinity,
                child: Image.asset(
                  'assets/ui_catalog/burrito_delivery_card.png',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -1),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Row(
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: AppColors.black,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.local_fire_department_outlined,
                    color: AppColors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Burrito Bowl',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                ),
                Text(
                  '\$32.45',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.info,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 34,
                  child: Column(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 28,
                        color: AppColors.info,
                      ),
                      const SizedBox(height: 4),
                      _DottedConnector(color: AppColors.greyDark),
                      const SizedBox(height: 4),
                      Icon(
                        Icons.location_on_outlined,
                        size: 28,
                        color: AppColors.greyDark.withValues(alpha: 0.65),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    children: [
                      _LocationRow(city: 'Syracuse, NY', time: '9:30am'),
                      SizedBox(height: 16),
                      _LocationRow(city: 'Jamesville, NY', time: '10:02am'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({required this.city, required this.time});

  final String city;
  final String time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            city,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppColors.black,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          time,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: AppColors.greyDark,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _DottedConnector extends StatelessWidget {
  const _DottedConnector({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(
          6,
          (_) => Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}
