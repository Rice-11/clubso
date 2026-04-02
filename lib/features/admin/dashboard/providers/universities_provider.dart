/// Shared provider for the universities list used across admin screens.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';

/// A lightweight entry representing a university in a dropdown.
class UniversityEntry {
  const UniversityEntry({required this.id, required this.name});

  final String id;
  final String name;
}

/// Fetches all universities ordered by name.
///
/// Used by [ProvisionAdminScreen] (university selector for club_admin role)
/// and any other admin screen that needs the full universities list.
final allUniversitiesProvider = FutureProvider<List<UniversityEntry>>((ref) async {
  final response = await SupabaseService.from(Tables.universities)
      .select('id, name')
      .order('name');
  return (response as List)
      .map(
        (row) => UniversityEntry(
          id: row['id'] as String,
          name: row['name'] as String,
        ),
      )
      .toList();
});
