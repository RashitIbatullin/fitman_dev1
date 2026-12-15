import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Контекст просмотра/редактирования карточки другого пользователя.
///
/// Хранит реальную учётную запись через `authProvider`, а здесь — кого
/// именно сейчас смотрит сотрудник и куда вернуться при выходе из просмотра.
class ViewingAsContext {
  const ViewingAsContext({
    required this.user,
    required this.role,
    this.originRoute,
    this.isEditing = false,
    this.previous,
  });

  final User user;
  final Role role;
  final Route<dynamic>? originRoute;
  final bool isEditing;

  /// Предыдущий режим просмотра, если карточка открыта из другого просмотра.
  final ViewingAsContext? previous;
}

final viewingAsProvider = StateProvider<ViewingAsContext?>((ref) => null);
