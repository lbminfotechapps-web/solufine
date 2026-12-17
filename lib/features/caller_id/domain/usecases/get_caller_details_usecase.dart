import '../entities/caller_details.dart';
import '../repositories/caller_repository.dart';

class GetCallerDetails {
  final CallerRepository repository;

  GetCallerDetails(this.repository);

  Future<CallerDetails?> call({
    required String mobile,
  }) {
    return repository.getCallerDetails(
      mobile: mobile,
    );
  }
}