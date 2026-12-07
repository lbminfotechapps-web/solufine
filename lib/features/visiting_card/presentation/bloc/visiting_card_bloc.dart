// import 'package:flutter_bloc/flutter_bloc.dart';

// import '../../domain/usecases/scan_visiting_card.dart';
// import 'visiting_card_event.dart';
// import 'visiting_card_state.dart';

// class VisitingCardBloc
//     extends Bloc<VisitingCardEvent, VisitingCardState> {

//   final ScanVisitingCard scanVisitingCard;

//   VisitingCardBloc({
//     required this.scanVisitingCard,
//   }) : super(const VisitingCardState()) {

//     on<ScanVisitingCardEvent>(_onScanCard);

//     on<ResetVisitingCardEvent>((event, emit) {
//       if (state.status == VisitingCardStatus.loading) {
//         return;
//       }

//       emit(const VisitingCardState());
//     });
//   }

//   Future<void> _onScanCard(
//     ScanVisitingCardEvent event,
//     Emitter<VisitingCardState> emit,
//   ) async {

//     if (state.status == VisitingCardStatus.loading) {
//       return;
//     }

//     emit(
//       VisitingCardState(
//         status: VisitingCardStatus.loading,
//         imagePath: event.imagePath,
//       ),
//     );

//     try {

//       final result = await scanVisitingCard(
//         event.imagePath,
//       );

//       emit(
//         VisitingCardState(
//           status: VisitingCardStatus.success,
//           imagePath: event.imagePath,
//           card: result,
//         ),
//       );

//     } catch (e) {

//       emit(
//         VisitingCardState(
//           status: VisitingCardStatus.failure,
//           imagePath: event.imagePath,
//           errorMessage: e.toString(),
//         ),
//       );
//     }
//   }
// }


import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import '../../domain/entities/visiting_card_entity.dart';
import '../../domain/usecases/scan_visiting_card.dart';
import 'visiting_card_event.dart';
import 'visiting_card_state.dart';

class VisitingCardBloc extends Bloc<VisitingCardEvent, VisitingCardState> {
  final ScanVisitingCard scanVisitingCard;
  VisitingCardBloc({required this.scanVisitingCard})
      : super(const VisitingCardState()) {
    on<ScanVisitingCardEvent>(_onScanCard, transformer: droppable());
    on<ResetVisitingCardEvent>((event, emit) {
      if (state.status != VisitingCardStatus.loading) {
        emit(const VisitingCardState());
      }
    });
  }

  Future<void> _onScanCard(ScanVisitingCardEvent event,
      Emitter<VisitingCardState> emit) async {
    if (state.status == VisitingCardStatus.loading) return;
    debugPrint('CARD: BLOC START');
    emit(VisitingCardState(status: VisitingCardStatus.loading,
        imagePath: event.imagePath));
    try {
      final card = await scanVisitingCard(event.imagePath);
      if (emit.isDone) return;
      debugPrint('CARD: BLOC SUCCESS');
      emit(VisitingCardState(status: VisitingCardStatus.success,
          imagePath: event.imagePath, card: card));
    } catch (e) {
      if (emit.isDone) return;
      debugPrint('CARD: BLOC FAILED (${e.runtimeType})');
      emit(VisitingCardState(status: VisitingCardStatus.failure,
          imagePath: event.imagePath,
          errorMessage: e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> saveVerifiedCard(String imagePath, VisitingCardEntity card) =>
      scanVisitingCard.saveVerifiedCard(imagePath, card);
}
