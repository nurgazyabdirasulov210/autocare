import 'package:equatable/equatable.dart';

sealed class BaseState<T> extends Equatable {
  const BaseState();

  @override
  List<Object?> get props => [];
}

class Initial<T> extends BaseState<T> {
  const Initial();
}

class Loading<T> extends BaseState<T> {
  const Loading();
}

class Success<T> extends BaseState<T> {
  const Success(this.data);
  final T data;

  @override
  List<Object?> get props => [data];
}

class Failed<T> extends BaseState<T> {
  const Failed(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}
