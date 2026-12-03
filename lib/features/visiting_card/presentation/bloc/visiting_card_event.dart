import 'package:equatable/equatable.dart';

abstract class VisitingCardEvent extends Equatable {
  const VisitingCardEvent();

  @override
  List<Object?> get props => [];
}

class ScanVisitingCardEvent extends VisitingCardEvent {
  final String imagePath;

  const ScanVisitingCardEvent(this.imagePath);

  @override
  List<Object?> get props => [imagePath];
}

class ResetVisitingCardEvent extends VisitingCardEvent {
  const ResetVisitingCardEvent();
}