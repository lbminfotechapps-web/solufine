import '../entities/caller_details.dart';

abstract class CallerRepository {
  Future<CallerDetails?> getCallerDetails({
    required String mobile,
  });
}