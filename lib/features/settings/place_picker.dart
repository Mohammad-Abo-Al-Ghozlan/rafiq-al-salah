import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import '../prayer_times/data/cities.dart';
import '../prayer_times/data/location_service.dart';
import '../prayer_times/domain/place.dart';

/// Chooses the place by device location or from the offline city list.
/// Used by onboarding and by settings.
class PlacePicker extends ConsumerStatefulWidget {
  const PlacePicker({super.key});

  @override
  ConsumerState<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends ConsumerState<PlacePicker> {
  bool _locating = false;
  LocationFailure? _failure;

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _failure = null;
    });
    try {
      await _select(await ref.read(locationServiceProvider).detect());
    } on LocationException catch (error) {
      if (mounted) setState(() => _failure = error.reason);
    } on Exception {
      if (mounted) setState(() => _failure = LocationFailure.unavailable);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickCity(Place current) async {
    final city = await showChoiceSheet<Place>(
      context,
      title: 'اختر المدينة',
      options: cities,
      selected: current,
      label: (place) => place.name,
    );
    if (city != null) await _select(city);
  }

  Future<void> _select(Place place) => ref
      .read(settingsProvider.notifier)
      .change((settings) => settings.copyWith(place: place));

  @override
  Widget build(BuildContext context) {
    final place = ref.watch(settingsProvider.select((s) => s.place));
    final failure = _failure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          onTap: () => unawaited(_pickCity(place)),
          child: Row(
            children: [
              Icon(AppIcons.mapPin, color: context.colors.accent),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text(place.name, style: context.type.titleMedium),
              ),
              Text('تغيير', style: context.type.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: Space.s),
        TextButton(
          onPressed: _locating ? null : () => unawaited(_locate()),
          child: Text(
            _locating ? 'جارٍ تحديد الموقع...' : 'استخدم موقعي التقريبي',
          ),
        ),
        if (failure != null)
          NoticeBanner(
            icon: AppIcons.warning,
            text: switch (failure) {
              LocationFailure.serviceDisabled =>
                'خدمة الموقع متوقّفة في الجهاز. يمكنك اختيار مدينة.',
              LocationFailure.denied =>
                'لم يُسمح باستخدام الموقع. يمكنك اختيار مدينة.',
              LocationFailure.deniedForever =>
                'الموقع ممنوع من إعدادات الجهاز. يمكنك اختيار مدينة.',
              LocationFailure.unavailable =>
                'تعذّر تحديد الموقع. اختر أقرب مدينة إليك.',
            },
            actionLabel: failure == LocationFailure.deniedForever
                ? S.settings
                : null,
            onAction: () => unawaited(Geolocator.openAppSettings()),
          ),
      ],
    );
  }
}
