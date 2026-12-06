-- Завершение занятия и сохранение посещаемости — новые типы событий.
ALTER TABLE lesson_events
  DROP CONSTRAINT IF EXISTS lesson_events_event_type_check;

ALTER TABLE lesson_events
  ADD CONSTRAINT lesson_events_event_type_check
  CHECK (event_type IN (
    'created', 'cancel', 'reschedule', 'room_change', 'restore',
    'complete', 'attendance'
  ));
