import 'package:solufine/features/enquiry/domain/entities/taluka_entity.dart';

import '../entities/growth_dealer_search.dart';
import '../entities/growth_report.dart';

abstract class GrowthReportRepository {
  Future<List<TalukaEntity>> getTalukas({required String userId});

  Future<GrowthReport> getGrowthReport({
    required String userId,
    required String years,
    required String dealerId,
    required int startLimit,
    required String type,
    required String talukaId,
  });

  Future<List<GrowthDealerSearch>> searchDealers({
    required String userId,
    required String searchText,
    required int startLimit,
  });
}
