import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/modules/users/services/user_service.dart';
import 'package:fitman_common/fitman_common.dart';

/// Данные создания клиента из заявки.
class LeadClientDraft {
  const LeadClientDraft({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.password,
    this.email,
    this.note,
  });

  final String firstName;
  final String lastName;
  final String phone;
  final String password;
  final String? email;
  final String? note;
}

/// Доступ к пользователям и клиентам для конверсии заявки.
///
/// Отдельный интерфейс нужен, чтобы сервис заявок не зависел от БД и мог
/// тестироваться с фейковым справочником.
abstract class LeadClientDirectory {
  Future<User?> findByIdentifier(String identifier);

  Future<User?> getById(String id);

  Future<User> createClient(
    LeadClientDraft draft, {
    required AuditContext audit,
  });

  Future<List<User>> listManagers();
}

/// Реализация через существующий [UserService]: регистрация, роли и аудит
/// не дублируются.
class UserServiceLeadClientDirectory implements LeadClientDirectory {
  UserServiceLeadClientDirectory(this._userService);

  final UserService _userService;

  @override
  Future<User?> findByIdentifier(String identifier) =>
      _userService.getByIdentifier(identifier);

  @override
  Future<User?> getById(String id) => _userService.getById(id);

  @override
  Future<User> createClient(
    LeadClientDraft draft, {
    required AuditContext audit,
  }) {
    return _userService.createUser(
      CreateUserInput(
        email: draft.email,
        password: draft.password,
        firstName: draft.firstName,
        lastName: draft.lastName,
        roles: const ['client'],
        phone: draft.phone,
        clientProfile: draft.note == null ? null : {'note': draft.note},
      ),
      audit: audit,
    );
  }

  @override
  Future<List<User>> listManagers() async {
    final users = await _userService.getUsers(role: 'manager');
    return [
      for (final user in users)
        if (user.archivedAt == null) user,
    ];
  }
}
