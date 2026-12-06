import 'package:equatable/equatable.dart';

/// One-shot message for snackbars. `id` makes repeated identical messages
/// distinct so BlocListener fires every time.
class Notice extends Equatable {
  const Notice(this.id, this.message, {this.error = false});
  final int id;
  final String message;
  final bool error;
  @override
  List<Object?> get props => [id, message, error];
}
