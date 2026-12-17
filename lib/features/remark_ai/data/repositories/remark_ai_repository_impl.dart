import '../../domain/entities/remark_ai_entity.dart';

import '../../domain/entities/remark_ai_request_entity.dart';

import '../../domain/repositories/remark_ai_repository.dart';

import '../datasources/remark_ai_remote_datasource.dart';

import '../models/remark_ai_request_model.dart';

class RemarkAiRepositoryImpl implements RemarkAiRepository {

  final RemarkAiRemoteDataSource remoteDataSource;

  RemarkAiRepositoryImpl(this.remoteDataSource);

  @override
  Future<RemarkAiEntity> generateRemark(
    RemarkAiRequestEntity request,
  ) async {

    final requestModel =
        RemarkAiRequestModel.fromEntity(request);

    return await remoteDataSource.generateRemark(
      requestModel,
    );
  }
}