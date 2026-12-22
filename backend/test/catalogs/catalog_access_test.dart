import 'package:fitman_backend/modules/catalogs/catalog_kind.dart';
import 'package:fitman_backend/security/resource_catalog.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

User _user(String id, List<String> roles) {
  final now = DateTime.utc(2026, 1, 1);
  return User(
    id: id,
    passwordHash: '',
    firstName: 'Иван',
    lastName: 'Тестов',
    roles: [for (final role in roles) Role(id: role, name: role, title: role)],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('CatalogKind', () {
    test('все каталоги имеют сущность в матрице прав', () {
      for (final kind in CatalogKind.values) {
        expect(
          ResourceCatalog.byCode.containsKey(kind.resource),
          isTrue,
          reason: '${kind.name} → ${kind.resource}',
        );
        expect(CatalogKind.byPath(kind.path), kind);
      }
    });

    test('уникальные пути и таблицы', () {
      final paths = CatalogKind.values.map((kind) => kind.path).toSet();
      final tables = CatalogKind.values.map((kind) => kind.table).toSet();
      expect(paths.length, CatalogKind.values.length);
      expect(tables.length, CatalogKind.values.length);
    });

    test('клонирование доступно только наборам и планам', () {
      for (final kind in CatalogKind.values) {
        expect(
          kind.supportsClone,
          kind == CatalogKind.exerciseSets || kind == CatalogKind.trainingPlans,
          reason: kind.name,
        );
      }
    });

    test('не-администратор создаёт типы, наборы и планы непубличными', () {
      for (final kind in CatalogKind.values) {
        expect(
          kind.privateForNonAdminCreate,
          kind == CatalogKind.exercises ||
              kind == CatalogKind.exerciseTypes ||
              kind == CatalogKind.exerciseSets ||
              kind == CatalogKind.trainingPlans,
          reason: kind.name,
        );
      }
    });
  });

  group('CatalogAccess: владелец записи', () {
    final admin = _user('admin', ['admin']);
    final manager = _user('manager', ['manager']);
    final trainer = _user('trainer', ['trainer']);
    final instructor = _user('instructor', ['instructor']);

    test('каталоги без тренерских шаблонов не ограничены владельцем', () {
      for (final kind in [
        CatalogKind.exerciseKinds,
        CatalogKind.exerciseTypes,
        CatalogKind.exercises,
      ]) {
        expect(
          CatalogAccess.canModify(kind, trainer, createdBy: 'someone'),
          isTrue,
        );
      }
    });

    test('тренер меняет только свои наборы и планы', () {
      for (final kind in [
        CatalogKind.exerciseSets,
        CatalogKind.trainingPlans,
      ]) {
        expect(
          CatalogAccess.canModify(kind, trainer, createdBy: 'trainer'),
          isTrue,
        );
        expect(
          CatalogAccess.canModify(kind, trainer, createdBy: 'other'),
          isFalse,
        );
        expect(
          CatalogAccess.canModify(kind, trainer, createdBy: null),
          isFalse,
        );
      }
    });

    test('руководители меняют любые записи', () {
      for (final kind in [
        CatalogKind.exercises,
        CatalogKind.exerciseSets,
        CatalogKind.trainingPlans,
      ]) {
        expect(
          CatalogAccess.canModify(kind, admin, createdBy: 'other'),
          isTrue,
        );
        expect(
          CatalogAccess.canModify(kind, manager, createdBy: 'other'),
          isTrue,
        );
      }
    });

    test('инструктор ограничен только матрицей прав', () {
      expect(
        CatalogAccess.canModify(
          CatalogKind.exercises,
          instructor,
          createdBy: 'other',
        ),
        isTrue,
      );
    });
  });

  group('CatalogAccess: доступность типа и упражнения', () {
    final admin = _user('admin', ['admin']);
    final manager = _user('manager', ['manager']);
    final trainer = _user('trainer', ['trainer']);
    final otherTrainer = _user('other', ['trainer']);
    final instructor = _user('instructor', ['instructor']);

    test('доступные всем видят все роли', () {
      for (final kind in [
        CatalogKind.exerciseTypes,
        CatalogKind.exercises,
        CatalogKind.exerciseSets,
        CatalogKind.trainingPlans,
      ]) {
        for (final user in [
          admin,
          manager,
          trainer,
          otherTrainer,
          instructor,
        ]) {
          expect(
            CatalogAccess.canSee(
              kind,
              user,
              isPublic: true,
              createdBy: 'author',
            ),
            isTrue,
          );
        }
      }
    });

    test('непубличную запись видит только автор и администратор', () {
      for (final kind in [
        CatalogKind.exerciseTypes,
        CatalogKind.exercises,
        CatalogKind.exerciseSets,
        CatalogKind.trainingPlans,
      ]) {
        expect(
          CatalogAccess.canSee(
            kind,
            admin,
            isPublic: false,
            createdBy: 'author',
          ),
          isTrue,
        );
        expect(
          CatalogAccess.canSee(
            kind,
            trainer,
            isPublic: false,
            createdBy: 'author',
          ),
          isFalse,
        );
        expect(
          CatalogAccess.canSee(
            kind,
            otherTrainer,
            isPublic: false,
            createdBy: 'author',
          ),
          isFalse,
        );
        expect(
          CatalogAccess.canSee(
            kind,
            manager,
            isPublic: false,
            createdBy: 'author',
          ),
          isFalse,
        );
      }
    });

    test('автор видит свою непубличную запись', () {
      for (final kind in [
        CatalogKind.exerciseTypes,
        CatalogKind.exercises,
        CatalogKind.exerciseSets,
        CatalogKind.trainingPlans,
      ]) {
        expect(
          CatalogAccess.canSee(
            kind,
            trainer,
            isPublic: false,
            createdBy: 'trainer',
          ),
          isTrue,
        );
      }
    });

    test('виды упражнений не ограничены признаком доступности', () {
      expect(
        CatalogAccess.canSee(
          CatalogKind.exerciseKinds,
          trainer,
          isPublic: false,
          createdBy: 'author',
        ),
        isTrue,
      );
    });

    test('наборы и планы поддерживают признак доступности', () {
      for (final kind in [
        CatalogKind.exerciseTypes,
        CatalogKind.exercises,
        CatalogKind.exerciseSets,
        CatalogKind.trainingPlans,
      ]) {
        expect(CatalogAccess.supportsVisibility(kind), isTrue);
      }
      expect(
        CatalogAccess.supportsVisibility(CatalogKind.exerciseKinds),
        isFalse,
      );
    });
  });
}
