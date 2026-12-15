-- Создание пользователей: администратор может все роли, менеджер — все,
-- кроме администратора. Запрет роли admin для менеджера дополнительно
-- проверяется в UsersController; здесь выдаётся право на создание.

INSERT INTO role_permissions (role_name, permission, allowed)
VALUES ('manager', 'users.create', TRUE)
ON CONFLICT (role_name, permission)
DO UPDATE SET allowed = TRUE, updated_at = NOW();
