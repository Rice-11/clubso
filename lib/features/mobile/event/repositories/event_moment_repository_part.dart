part of 'event_repository.dart';

extension EventMomentRepositoryPart on EventRepository {
  /// Deletes all moment photos uploaded by this user for an event and returns how many were removed.
  Future<int> deleteUserMomentsForEvent({
    required String eventId,
    required String uploadedById,
  }) async {
    final bucketRow = await getMomentBucket(eventId);
    if (bucketRow == null) return 0;
    final bucketId = bucketRow.id;

    final List<dynamic> photos;
    try {
      photos = await _client
          .from(Tables.momentPhotos)
          .select('id, photo_url')
          .eq('moment_bucket_id', bucketId)
          .eq('uploaded_by_id', uploadedById);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    if (photos.isEmpty) return 0;

    try {
      await _client
          .from(Tables.momentPhotos)
          .delete()
          .eq('moment_bucket_id', bucketId)
          .eq('uploaded_by_id', uploadedById);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // Ignore storage delete errors after the database rows are removed.
    final marker = '/${AppConstants.momentsBucket}/';
    final paths = photos
        .map((p) {
          final url = p['photo_url'] as String? ?? '';
          return url.contains(marker) ? url.split(marker).last : null;
        })
        .whereType<String>()
        .toList();

    if (paths.isNotEmpty) {
      try {
        await SupabaseService.storage
            .from(AppConstants.momentsBucket)
            .remove(paths);
      } catch (_) {}
    }

    return photos.length;
  }

  Future<MomentBucketModel?> getMomentBucket(String eventId) async {
    try {
      final data = await _client
          .from(Tables.momentBucket)
          .select('''
            *,
            photos:moment_photos(
              *,
              uploader:profile!uploaded_by_id(id, full_name, avatar_url)
            )
            ''')
          .eq('event_id', eventId)
          .maybeSingle();
      return data != null
          ? MomentBucketModel.fromJson(data as Map<String, dynamic>)
          : null;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> toggleMomentBucket(String bucketId, bool isEnabled) async {
    try {
      await _client
          .from(Tables.momentBucket)
          .update({'is_enabled': isEnabled})
          .eq('id', bucketId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> createMomentBucket({
    required String eventId,
    required String createdById,
  }) async {
    try {
      await _client.from(Tables.momentBucket).insert({
        'event_id': eventId,
        'created_by_id': createdById,
        'is_enabled': true,
      });
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> uploadMoment({
    required String momentBucketId,
    required String uploadedById,
    required File file,
  }) async {
    try {
      final ext = file.path.split('.').last.toLowerCase();
      final path =
          '$momentBucketId/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await SupabaseService.storage
          .from(AppConstants.momentsBucket)
          .upload(
            path,
            file,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _imageMimeType(ext),
            ),
          );

      final url = SupabaseService.storage
          .from(AppConstants.momentsBucket)
          .getPublicUrl(path);

      await _client.from(Tables.momentPhotos).insert({
        'moment_bucket_id': momentBucketId,
        'uploaded_by_id': uploadedById,
        'photo_url': url,
        'is_approved': true,
      });
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<int> getUserMomentCount({
    required String momentBucketId,
    required String uploadedById,
  }) async {
    try {
      final result = await _client
          .from(Tables.momentPhotos)
          .select('id')
          .eq('moment_bucket_id', momentBucketId)
          .eq('uploaded_by_id', uploadedById)
          .count();
      return result.count;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> deleteMoment({
    required String photoId,
    required String photoUrl,
  }) async {
    final marker = '/${AppConstants.momentsBucket}/';
    final storagePath = photoUrl.contains(marker)
        ? photoUrl.split(marker).last
        : null;

    try {
      await _client.from(Tables.momentPhotos).delete().eq('id', photoId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // Ignore storage delete errors after the database row is removed.
    if (storagePath != null) {
      try {
        await SupabaseService.storage.from(AppConstants.momentsBucket).remove([
          storagePath,
        ]);
      } catch (_) {}
    }
  }
}
