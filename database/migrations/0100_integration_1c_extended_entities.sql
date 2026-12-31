-- Расширение обмена с 1С: сотрудники и оборудование.
--
-- Клиенты уже передавались через integration_1c_*. Здесь добавляются
-- настройки, payload-функции, outbox-триггеры и backfill-совместимые
-- типы сущностей. Миграция идемпотентна и применяется поверх 0097/0098.

ALTER TABLE integration_1c_settings
  ADD COLUMN IF NOT EXISTS sync_employees boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS sync_equipment boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS allow_employee_updates_from_1c boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS allow_equipment_updates_from_1c boolean NOT NULL DEFAULT false;

ALTER TABLE integration_1c_queue
  DROP CONSTRAINT IF EXISTS chk_integration_1c_entity_type;
ALTER TABLE integration_1c_queue
  ADD CONSTRAINT chk_integration_1c_entity_type
  CHECK (entity_type IN (
    'client', 'employee', 'equipment', 'payment', 'refund', 'subscription',
    'service_rendered', 'corporate_client'
  ));

ALTER TABLE integration_1c_mappings
  DROP CONSTRAINT IF EXISTS chk_integration_1c_mapping_entity;
ALTER TABLE integration_1c_mappings
  ADD CONSTRAINT chk_integration_1c_mapping_entity
  CHECK (entity_type IN (
    'client', 'employee', 'equipment', 'equipment_type', 'room',
    'payment', 'refund', 'subscription', 'service_rendered',
    'corporate_client', 'service', 'club_card_tariff', 'payment_method',
    'document_type', 'training_group'
  ));

CREATE OR REPLACE FUNCTION integration_1c_active_profile(p_entity_type text)
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
  SELECT s.id
    FROM integration_1c_settings s
   WHERE s.is_active
     AND (
       (p_entity_type = 'client' AND s.sync_clients)
       OR (p_entity_type = 'employee' AND s.sync_employees)
       OR (p_entity_type = 'equipment' AND s.sync_equipment)
       OR (p_entity_type IN ('payment', 'refund') AND s.sync_payments)
       OR (p_entity_type = 'subscription' AND s.sync_subscriptions)
       OR (p_entity_type = 'service_rendered' AND s.sync_services)
       OR (p_entity_type = 'corporate_client' AND s.sync_corporate_clients)
     )
   ORDER BY s.created_at
   LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION integration_1c_employee_payload(p_user uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'id', u.id,
    'lastName', u.last_name,
    'firstName', u.first_name,
    'middleName', u.middle_name,
    'fullName', NULLIF(btrim(concat_ws(' ', u.last_name, u.first_name, u.middle_name)), ''),
    'gender', CASE
      WHEN u.gender = 1 THEN 'male'
      WHEN u.gender = 2 THEN 'female'
      ELSE NULL
    END,
    'birthDate', u.date_of_birth,
    'phone', u.phone,
    'email', u.email,
    'roles', COALESCE((
      SELECT jsonb_agg(r.name ORDER BY r.name)
        FROM user_roles ur
        JOIN roles r ON r.id = ur.role_id
       WHERE ur.user_id = u.id
         AND r.name IN ('admin', 'manager', 'trainer', 'instructor', 'executor')
    ), '[]'::jsonb),
    'registrationDate', u.created_at,
    'archived', u.archived_at IS NOT NULL,
    'archivedReason', u.archived_reason
  )
  FROM users u
  WHERE u.id = p_user;
$$;

CREATE OR REPLACE FUNCTION integration_1c_equipment_payload(
  p_item uuid,
  p_profile uuid
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
  SELECT jsonb_build_object(
    'id', ei.id,
    'inventoryNumber', ei.inventory_number,
    'typeId', ei.type_id,
    'typeName', et.name,
    'typeExternalId', integration_1c_mapping_external(
      p_profile, 'equipment_type', ei.type_id::text
    ),
    'serialNumber', ei.serial_number,
    'model', ei.model,
    'manufacturer', ei.manufacturer,
    'roomId', ei.room_id,
    'roomName', rm.name,
    'roomExternalId', CASE
      WHEN ei.room_id IS NULL THEN NULL
      ELSE integration_1c_mapping_external(
        p_profile, 'room', ei.room_id::text
      )
    END,
    'placementNote', ei.placement_note,
    'status', CASE ei.status
      WHEN 0 THEN 'available'
      WHEN 1 THEN 'in_use'
      WHEN 2 THEN 'reserved'
      WHEN 3 THEN 'maintenance'
      WHEN 4 THEN 'out_of_order'
      WHEN 5 THEN 'storage'
      ELSE 'unknown'
    END,
    'conditionRating', ei.condition_rating,
    'conditionNotes', ei.condition_notes,
    'bookable', ei.bookable,
    'lastMaintenanceDate', ei.last_maintenance_date,
    'nextMaintenanceDate', ei.next_maintenance_date,
    'maintenanceNotes', ei.maintenance_notes,
    'purchaseDate', ei.purchase_date,
    'purchasePrice', ei.purchase_price,
    'supplier', ei.supplier,
    'warrantyMonths', ei.warranty_months,
    'usageHours', ei.usage_hours,
    'lastUsedDate', ei.last_used_date,
    'note', ei.note,
    'archived', ei.archived_at IS NOT NULL,
    'archivedReason', ei.archived_reason
  )
  FROM equipment_items ei
  JOIN equipment_types et ON et.id = ei.type_id
  LEFT JOIN rooms rm ON rm.id = ei.room_id
  WHERE ei.id = p_item;
$$;

-- Пользователь может быть и клиентом, и сотрудником. События ставятся по
-- каждому включённому типу независимо; роли меняются отдельным триггером.
CREATE OR REPLACE FUNCTION integration_1c_users_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
  v_is_client boolean;
  v_is_staff boolean;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;

  SELECT EXISTS (
    SELECT 1
      FROM user_roles ur
      JOIN roles r ON r.id = ur.role_id
     WHERE ur.user_id = NEW.id AND r.name = 'client'
  ) INTO v_is_client;
  SELECT EXISTS (
    SELECT 1
      FROM user_roles ur
      JOIN roles r ON r.id = ur.role_id
     WHERE ur.user_id = NEW.id
       AND r.name IN ('admin', 'manager', 'trainer', 'instructor', 'executor')
  ) INTO v_is_staff;
  IF NOT v_is_client AND NOT v_is_staff THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_operation := 'create';
  ELSE
    IF (
      OLD.last_name, OLD.first_name, OLD.middle_name, OLD.gender,
      OLD.date_of_birth, OLD.phone, OLD.email, OLD.archived_at,
      OLD.archived_reason
    ) IS NOT DISTINCT FROM (
      NEW.last_name, NEW.first_name, NEW.middle_name, NEW.gender,
      NEW.date_of_birth, NEW.phone, NEW.email, NEW.archived_at,
      NEW.archived_reason
    ) THEN
      RETURN NEW;
    END IF;
    IF OLD.archived_at IS NULL AND NEW.archived_at IS NOT NULL THEN
      v_operation := 'delete';
    ELSE
      v_operation := 'update';
    END IF;
  END IF;

  IF v_is_client THEN
    v_profile := integration_1c_active_profile('client');
    IF v_profile IS NOT NULL THEN
      PERFORM integration_1c_enqueue(
        v_profile, 'outgoing', 'client', NEW.id, NULL, v_operation,
        txid_current(), integration_1c_client_payload(NEW.id)
      );
    END IF;
  END IF;
  IF v_is_staff THEN
    v_profile := integration_1c_active_profile('employee');
    IF v_profile IS NOT NULL THEN
      PERFORM integration_1c_enqueue(
        v_profile, 'outgoing', 'employee', NEW.id, NULL, v_operation,
        txid_current(), integration_1c_employee_payload(NEW.id)
      );
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_users_outbox ON users;
CREATE TRIGGER integration_1c_users_outbox
  AFTER INSERT OR UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION integration_1c_users_outbox();

-- Роли: клиентские события сохраняют прежнюю семантику. Для сотрудников
-- первая рабочая роль — create, последующая/удаление одной из нескольких —
-- update, исчезновение всех рабочих ролей — delete.
CREATE OR REPLACE FUNCTION integration_1c_user_roles_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_user_id uuid;
  v_role_id uuid;
  v_role_name text;
  v_operation text;
  v_count integer;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN COALESCE(NEW, OLD);
  END IF;
  IF TG_OP = 'DELETE' THEN
    v_user_id := OLD.user_id;
    v_role_id := OLD.role_id;
  ELSE
    v_user_id := NEW.user_id;
    v_role_id := NEW.role_id;
  END IF;
  SELECT name INTO v_role_name FROM roles WHERE id = v_role_id;
  IF v_role_name IS NULL THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  IF v_role_name = 'client' THEN
    v_operation := CASE WHEN TG_OP = 'DELETE' THEN 'delete' ELSE 'create' END;
    v_profile := integration_1c_active_profile('client');
    IF v_profile IS NOT NULL THEN
      PERFORM integration_1c_enqueue(
        v_profile, 'outgoing', 'client', v_user_id, NULL, v_operation,
        txid_current(), integration_1c_client_payload(v_user_id)
      );
    END IF;
    RETURN COALESCE(NEW, OLD);
  END IF;

  IF v_role_name NOT IN ('admin', 'manager', 'trainer', 'instructor', 'executor') THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  SELECT COUNT(*) INTO v_count
    FROM user_roles ur
    JOIN roles r ON r.id = ur.role_id
   WHERE ur.user_id = v_user_id
     AND r.name IN ('admin', 'manager', 'trainer', 'instructor', 'executor');
  IF TG_OP = 'DELETE' THEN
    v_operation := CASE WHEN v_count = 0 THEN 'delete' ELSE 'update' END;
  ELSE
    v_operation := CASE WHEN v_count = 1 THEN 'create' ELSE 'update' END;
  END IF;

  v_profile := integration_1c_active_profile('employee');
  IF v_profile IS NOT NULL THEN
    PERFORM integration_1c_enqueue(
      v_profile, 'outgoing', 'employee', v_user_id, NULL, v_operation,
      txid_current(), integration_1c_employee_payload(v_user_id)
    );
  END IF;
  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_user_roles_outbox ON user_roles;
CREATE TRIGGER integration_1c_user_roles_outbox
  AFTER INSERT OR DELETE ON user_roles
  FOR EACH ROW EXECUTE FUNCTION integration_1c_user_roles_outbox();

CREATE OR REPLACE FUNCTION integration_1c_equipment_outbox()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_profile uuid;
  v_operation text;
BEGIN
  IF integration_1c_is_suppressed() THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_operation := 'create';
  ELSE
    IF (
      OLD.type_id, OLD.inventory_number, OLD.serial_number, OLD.model,
      OLD.manufacturer, OLD.room_id, OLD.placement_note, OLD.status,
      OLD.condition_rating, OLD.condition_notes, OLD.last_maintenance_date,
      OLD.next_maintenance_date, OLD.maintenance_notes, OLD.purchase_date,
      OLD.purchase_price, OLD.supplier, OLD.warranty_months,
      OLD.usage_hours, OLD.last_used_date, OLD.bookable, OLD.note,
      OLD.archived_at, OLD.archived_reason
    ) IS NOT DISTINCT FROM (
      NEW.type_id, NEW.inventory_number, NEW.serial_number, NEW.model,
      NEW.manufacturer, NEW.room_id, NEW.placement_note, NEW.status,
      NEW.condition_rating, NEW.condition_notes, NEW.last_maintenance_date,
      NEW.next_maintenance_date, NEW.maintenance_notes, NEW.purchase_date,
      NEW.purchase_price, NEW.supplier, NEW.warranty_months,
      NEW.usage_hours, NEW.last_used_date, NEW.bookable, NEW.note,
      NEW.archived_at, NEW.archived_reason
    ) THEN
      RETURN NEW;
    END IF;
    IF OLD.archived_at IS NULL AND NEW.archived_at IS NOT NULL THEN
      v_operation := 'delete';
    ELSE
      v_operation := 'update';
    END IF;
  END IF;

  v_profile := integration_1c_active_profile('equipment');
  IF v_profile IS NULL THEN
    RETURN NEW;
  END IF;
  PERFORM integration_1c_enqueue(
    v_profile, 'outgoing', 'equipment', NEW.id, NULL, v_operation,
    txid_current(), integration_1c_equipment_payload(NEW.id, v_profile)
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS integration_1c_equipment_outbox ON equipment_items;
CREATE TRIGGER integration_1c_equipment_outbox
  AFTER INSERT OR UPDATE ON equipment_items
  FOR EACH ROW EXECUTE FUNCTION integration_1c_equipment_outbox();
