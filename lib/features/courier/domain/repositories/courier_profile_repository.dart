import '../entities/courier_profile.dart';

abstract class CourierProfileRepository {
  Future<CourierProfile> getMyProfile();
}
