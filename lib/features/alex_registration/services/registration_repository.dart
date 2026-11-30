import '../../daniel_detail/services/supabase_participant_service.dart';

class RegistrationRepository {
  const RegistrationRepository();

  Future<void> saveRegistration({
    required String activityTitle,
    required String category,
    required String participantName,
  }) async {
    final saved = await SupabaseParticipantService.instance.joinActivity(
      activityTitle: activityTitle.trim(),
      category: category.trim(),
      participantName: participantName.trim(),
      position: 'Peserta',
    );

    if (!saved) throw const RegistrationSaveException();
  }
}

class RegistrationSaveException implements Exception {
  const RegistrationSaveException();
}
