import 'package:equatable/equatable.dart';

import '../../domain/entities/visiting_card_entity.dart';

enum VisitingCardStatus {
  initial,
  loading,
  success,
  failure,
}

class VisitingCardState extends Equatable {
  final VisitingCardStatus status;
  final VisitingCardEntity? card;
  final String imagePath;
  final String errorMessage;

  const VisitingCardState({
    this.status = VisitingCardStatus.initial,
    this.card,
    this.imagePath = '',
    this.errorMessage = '',
  });

  @override
  List<Object?> get props => [
    status,
    card,
    imagePath,
    errorMessage,
  ];
}