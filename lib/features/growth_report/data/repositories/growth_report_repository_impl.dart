import 'package:solufine/features/enquiry/domain/entities/taluka_entity.dart';

import '../../domain/entities/growth_dealer_search.dart';
import '../../domain/entities/growth_report.dart';

import '../../domain/repositories/growth_report_repository.dart';

import '../datasources/growth_report_remote_datasource.dart';

class GrowthReportRepositoryImpl
    implements GrowthReportRepository {
  final GrowthReportRemoteDataSource
      remoteDataSource;

  GrowthReportRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<List<TalukaEntity>> getTalukas({required String userId}) async {
    final talukas = await remoteDataSource.getTalukas(userId: userId);
    return talukas.map((taluka) => TalukaEntity(talukaId: taluka.id, name: taluka.name)).toList();
  }

  @override
  Future<GrowthReport>
      getGrowthReport({
    required String userId,
    required String years,
    required String dealerId,
    required int startLimit,
        required String type,
    required String talukaId,
  }) {
    return remoteDataSource
        .getGrowthReport(
      userId:
          userId,

      years:
          years,

      dealerId:
          dealerId,

      startLimit:
          startLimit,
          type: type,
          talukaId: talukaId
          
    );
  }

  @override
  Future<List<GrowthDealerSearch>>
      searchDealers({
    required String userId,
    required String searchText,
    required int startLimit,
  }) {
    return remoteDataSource
        .searchDealers(
      userId:
          userId,

      searchText:
          searchText,

      startLimit:
          startLimit,
    );
  }
}