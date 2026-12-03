import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/scan_visiting_card.dart';
import 'visiting_card_event.dart';
import 'visiting_card_state.dart';

class VisitingCardBloc
    extends Bloc<VisitingCardEvent, VisitingCardState> {

  final ScanVisitingCard scanVisitingCard;

  VisitingCardBloc({
    required this.scanVisitingCard,
  }) : super(const VisitingCardState()) {

    on<ScanVisitingCardEvent>(_onScanCard);

    on<ResetVisitingCardEvent>((event, emit) {
      if (state.status == VisitingCardStatus.loading) {
        return;
      }

      emit(const VisitingCardState());
    });
  }

  Future<void> _onScanCard(
    ScanVisitingCardEvent event,
    Emitter<VisitingCardState> emit,
  ) async {

    if (state.status == VisitingCardStatus.loading) {
      return;
    }

    emit(
      VisitingCardState(
        status: VisitingCardStatus.loading,
        imagePath: event.imagePath,
      ),
    );

    try {

      final result = await scanVisitingCard(
        event.imagePath,
      );

      emit(
        VisitingCardState(
          status: VisitingCardStatus.success,
          imagePath: event.imagePath,
          card: result,
        ),
      );

    } catch (e) {

      emit(
        VisitingCardState(
          status: VisitingCardStatus.failure,
          imagePath: event.imagePath,
          errorMessage: e.toString(),
        ),
      );
    }
  }
}