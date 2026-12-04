-- ============================================================================
-- Migración: Bitácora del Laboratorio Azul + Calendario de Actividades (Eventos)
-- Alineada con el esquema y las funciones RLS existentes (`public.is_supervisor()`)
-- Ejecutar en Supabase SQL Editor
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. TABLA: blue_lab_logs (Bitácora de uso y limpieza del Laboratorio Azul)
-- ----------------------------------------------------------------------------
create table if not exists public.blue_lab_logs (
  id uuid primary key default gen_random_uuid(),
  attendance_id uuid references public.attendance_records(id) on delete set null,
  student_id uuid not null references public.students(id) on delete cascade,
  student_name text not null,
  log_date date not null default current_date,
  shift text not null,
  room text not null,
  checklist jsonb not null default '{}'::jsonb,
  observations text,
  overall_status text not null check (
    overall_status in ('optimo', 'pendiente', 'sucio', 'sin_reporte')
  ),
  created_at timestamptz not null default now()
);

create index if not exists idx_blue_lab_logs_date
  on public.blue_lab_logs (log_date desc, created_at desc);

create index if not exists idx_blue_lab_logs_student
  on public.blue_lab_logs (student_id, created_at desc);

alter table public.blue_lab_logs enable row level security;

-- Estudiantes: pueden insertar únicamente sus propias bitácoras
drop policy if exists "blue_lab_logs_student_insert" on public.blue_lab_logs;
create policy "blue_lab_logs_student_insert"
  on public.blue_lab_logs
  for insert
  to authenticated
  with check ((select auth.uid()) = student_id);

-- Estudiantes: pueden ver sus propias bitácoras; Supervisores: pueden ver todas
drop policy if exists "blue_lab_logs_select" on public.blue_lab_logs;
create policy "blue_lab_logs_select"
  on public.blue_lab_logs
  for select
  to authenticated
  using (
    (select auth.uid()) = student_id
    or (select public.is_supervisor())
  );

-- Supervisores: gestión completa (actualizar / eliminar bitácoras)
drop policy if exists "blue_lab_logs_supervisor_manage" on public.blue_lab_logs;
create policy "blue_lab_logs_supervisor_manage"
  on public.blue_lab_logs
  for all
  to authenticated
  using ((select public.is_supervisor()))
  with check ((select public.is_supervisor()));

-- ----------------------------------------------------------------------------
-- 2. TABLA: scheduled_events (Calendario de actividades / próximos eventos)
-- ----------------------------------------------------------------------------
create table if not exists public.scheduled_events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  event_date date not null,
  start_time text,
  end_time text,
  location text,
  category text not null default 'evento',
  is_double_hours boolean not null default true,
  is_active boolean not null default true,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_scheduled_events_date
  on public.scheduled_events (event_date asc, start_time asc)
  where is_active = true;

alter table public.scheduled_events enable row level security;

-- Lectura: usuarios autenticados ven eventos activos; supervisores ven todos
drop policy if exists "scheduled_events_select" on public.scheduled_events;
create policy "scheduled_events_select"
  on public.scheduled_events
  for select
  to authenticated
  using (
    is_active = true
    or (select public.is_supervisor())
  );

-- Escritura (INSERT/UPDATE/DELETE): EXCLUSIVO para usuarios con rol supervisor
drop policy if exists "scheduled_events_supervisor_insert" on public.scheduled_events;
create policy "scheduled_events_supervisor_insert"
  on public.scheduled_events
  for insert
  to authenticated
  with check ((select public.is_supervisor()));

drop policy if exists "scheduled_events_supervisor_update" on public.scheduled_events;
create policy "scheduled_events_supervisor_update"
  on public.scheduled_events
  for update
  to authenticated
  using ((select public.is_supervisor()))
  with check ((select public.is_supervisor()));

drop policy if exists "scheduled_events_supervisor_delete" on public.scheduled_events;
create policy "scheduled_events_supervisor_delete"
  on public.scheduled_events
  for delete
  to authenticated
  using ((select public.is_supervisor()));

-- Habilitar sincronización en tiempo real para el calendario de actividades
-- y notificaciones en vivo del Laboratorio Azul en el Dashboard Web.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'scheduled_events'
  ) then
    alter publication supabase_realtime add table public.scheduled_events;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'blue_lab_logs'
  ) then
    alter publication supabase_realtime add table public.blue_lab_logs;
  end if;
end $$;
