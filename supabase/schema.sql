-- Run once in the Supabase SQL editor (Project → SQL Editor).
-- Not wired into any build/migration tool — kept here for documentation.

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  date_key text not null,          -- "YYYY-MM-DD", matches lib/chatHistory.ts
  role text not null check (role in ('user', 'assistant')),
  content text not null,
  time text not null,              -- display string already formatted client-side
  created_at timestamptz not null default now()
);

create index if not exists messages_user_date_idx
  on public.messages (user_id, date_key, created_at);

-- 위기 안내 띠를 붙일지 (서버의 최종 판정, AI 답변 행에 저장). 2026-11-05에 추가.
-- 실제 DB 정의를 2026-11-18에 확인해 옮겼다: boolean, NOT NULL, 기본값 false.
-- 그래서 판정이 생기기 전 행도 false라 새 행과 구분되지 않는다(테스트 계정 데이터뿐).
alter table public.messages add column if not exists crisis boolean not null default false;

alter table public.messages enable row level security;

create policy "select own messages"
  on public.messages for select
  using (auth.uid() = user_id);

create policy "insert own messages"
  on public.messages for insert
  with check (auth.uid() = user_id);

-- Added later: persists symptom-check results (previously intentionally
-- non-persisted) so users can browse past checks at /symptom-check/history.
create table if not exists public.symptom_checks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  body_part text not null,
  symptoms text[] not null,
  duration text not null,
  severity text not null,
  note text not null default '',
  conditions text[] not null default '{}',
  departments text[] not null default '{}',
  summary text not null default '',
  disclaimer text not null default '',
  home_care text[] not null default '{}',
  foods text[] not null default '{}',
  created_at timestamptz not null default now()
);

-- Added later: home-care tips and food suggestions alongside the AI result.
-- Run these two lines on existing projects where the table above already exists.
alter table public.symptom_checks add column if not exists home_care text[] not null default '{}';
alter table public.symptom_checks add column if not exists foods text[] not null default '{}';

-- Added later: the attached photo (base64 data URL) for a 피부 check, shown
-- on /symptom-check/history so past photos are browsable, not just the
-- text result. Null for every check made without a photo.
alter table public.symptom_checks add column if not exists photo text;

create index if not exists symptom_checks_user_created_idx
  on public.symptom_checks (user_id, created_at desc);

alter table public.symptom_checks enable row level security;

create policy "select own symptom checks"
  on public.symptom_checks for select
  using (auth.uid() = user_id);

create policy "insert own symptom checks"
  on public.symptom_checks for insert
  with check (auth.uid() = user_id);

-- Added later: one mood per day per user (calendar mood badge).
create table if not exists public.moods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  date_key text not null,          -- "YYYY-MM-DD", matches lib/chatHistory.ts
  mood text not null check (mood in ('happy', 'calm', 'tired', 'sad', 'angry', 'sick')),
  created_at timestamptz not null default now(),
  unique (user_id, date_key)
);

create index if not exists moods_user_date_idx
  on public.moods (user_id, date_key);

alter table public.moods enable row level security;

create policy "select own moods"
  on public.moods for select
  using (auth.uid() = user_id);

create policy "insert own moods"
  on public.moods for insert
  with check (auth.uid() = user_id);

create policy "update own moods"
  on public.moods for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Added later: simple title-only calendar events (schedule), any date,
-- multiple per day. Used to give the AI chat a heads-up context for
-- events happening today/tomorrow (see lib/events.ts buildEventContext).
create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  date_key text not null,
  title text not null,
  created_at timestamptz not null default now()
);

create index if not exists events_user_date_idx
  on public.events (user_id, date_key, created_at);

alter table public.events enable row level security;

create policy "select own events"
  on public.events for select
  using (auth.uid() = user_id);

create policy "insert own events"
  on public.events for insert
  with check (auth.uid() = user_id);

create policy "delete own events"
  on public.events for delete
  using (auth.uid() = user_id);

-- Added later: optional end date turns a single-day event into a period
-- event (e.g. "입원" spanning several days), rendered as a spanning bar
-- on the calendar instead of a single-day pill (see app/chats/page.tsx).
alter table public.events add column if not exists end_date_key text;

alter table public.events drop constraint if exists events_end_after_start;
alter table public.events add constraint events_end_after_start
  check (end_date_key is null or end_date_key >= date_key);

-- Added later: 복용 알림(투약 스케줄) — 등록된 약과 복용 시간대, 종료일.
create table if not exists public.medications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  times text[] not null,        -- 예: ['08:00','13:00','19:00'], HH:MM 24시간제
  start_date text not null,     -- "YYYY-MM-DD"
  end_date text not null,       -- "YYYY-MM-DD"
  photo text,                   -- 처방전 사진 base64 데이터 URL, 선택
  created_at timestamptz not null default now()
);

create index if not exists medications_user_end_date_idx
  on public.medications (user_id, end_date);

alter table public.medications enable row level security;

create policy "select own medications"
  on public.medications for select
  using (auth.uid() = user_id);

create policy "insert own medications"
  on public.medications for insert
  with check (auth.uid() = user_id);

create policy "delete own medications"
  on public.medications for delete
  using (auth.uid() = user_id);

-- Added later: 복용 체크 기록 — 어느 약의 어느 날짜/시간대를 먹었다고 표시했는지.
create table if not exists public.medication_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  medication_id uuid not null references public.medications(id) on delete cascade,
  date_key text not null,
  time text not null,
  taken_at timestamptz not null default now(),
  unique (medication_id, date_key, time)
);

create index if not exists medication_logs_user_medication_date_idx
  on public.medication_logs (user_id, medication_id, date_key);

alter table public.medication_logs enable row level security;

create policy "select own medication logs"
  on public.medication_logs for select
  using (auth.uid() = user_id);

create policy "insert own medication logs"
  on public.medication_logs for insert
  with check (auth.uid() = user_id);

-- Added later (final review): harden medication_logs insert to also verify
-- the referenced medication belongs to the caller — the original policy
-- only checked auth.uid() = user_id, which let a caller who learns another
-- user's medication_id occupy that user's (medication_id, date_key, time)
-- unique slot.
drop policy if exists "insert own medication logs" on public.medication_logs;
create policy "insert own medication logs"
  on public.medication_logs for insert
  with check (
    auth.uid() = user_id
    and exists (
      select 1 from public.medications m
      where m.id = medication_id and m.user_id = auth.uid()
    )
  );

alter table public.medications drop constraint if exists medications_end_after_start;
alter table public.medications add constraint medications_end_after_start
  check (end_date >= start_date);

alter table public.medications drop constraint if exists medications_times_not_empty;
alter table public.medications add constraint medications_times_not_empty
  check (array_length(times, 1) > 0);

-- Added later: AI가 등록 시점에 생성한 복용 주의사항 텍스트, 선택(조회 실패 시 null).
alter table public.medications add column if not exists precautions text;

-- Added later: 체크박스로 복용 체크를 "해제"할 수 있게 하려면 delete 정책이 필요함 —
-- 이게 없으면 RLS가 delete를 조용히 막아서(에러 없이 0행 삭제) 체크 해제가 실제로는
-- 반영되지 않고 새로고침하면 다시 체크된 상태로 보임.
drop policy if exists "delete own medication logs" on public.medication_logs;
create policy "delete own medication logs"
  on public.medication_logs for delete
  using (auth.uid() = user_id);

-- Added later: 복용 시간 수정 기능 — medications에는 select/insert/delete 정책만
-- 있고 update가 없어서, 시간 수정 후 저장해도 RLS가 조용히 막아(에러 없이 0행 갱신)
-- 새로고침하면 원래 시간으로 돌아와 있었음. medication_logs의 delete 정책 누락과
-- 같은 종류의 문제.
drop policy if exists "update own medications" on public.medications;
create policy "update own medications"
  on public.medications for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Added later: 갤럭시 워치 생체 데이터(심박수) — Health Connect에서 동기화해온 측정값.
-- 워치 측정값은 불변 기록이라 update/delete 정책은 두지 않는다.
create table if not exists public.biometrics (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  heart_rate integer not null check (heart_rate > 0 and heart_rate < 300),
  measured_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (user_id, measured_at)
);

create index if not exists biometrics_user_measured_idx
  on public.biometrics (user_id, measured_at desc);

alter table public.biometrics enable row level security;

create policy "select own biometrics"
  on public.biometrics for select
  using (auth.uid() = user_id);

create policy "insert own biometrics"
  on public.biometrics for insert
  with check (auth.uid() = user_id);

-- Added later: 증상체크 기록 삭제 기능(/health-records의 삭제 아이콘) — symptom_checks에는
-- select/insert 정책만 있고 delete가 없어서, 삭제해도 RLS가 조용히 막아(에러 없이 0행
-- 삭제) 새로고침하면 기록이 다시 보였음. medication_logs/medications의 delete·update
-- 정책 누락과 같은 종류의 문제.
drop policy if exists "delete own symptom checks" on public.symptom_checks;
create policy "delete own symptom checks"
  on public.symptom_checks for delete
  using (auth.uid() = user_id);

-- Added later (2026-11-25): API 요청 제한 기록. 요청마다 한 줄, 최근 24시간만 판정에 쓴다
-- (lib/apiGuard.ts, docs/superpowers/specs/2026-11-25-api-auth-rate-limit-design.md).
-- 오래된 행은 아직 지우지 않는다(한계).
create table if not exists public.api_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  route text not null,
  created_at timestamptz not null default now()
);

create index if not exists api_requests_user_route_created_idx
  on public.api_requests (user_id, route, created_at desc);

alter table public.api_requests enable row level security;

drop policy if exists "select own api requests" on public.api_requests;
create policy "select own api requests"
  on public.api_requests for select
  using (auth.uid() = user_id);

drop policy if exists "insert own api requests" on public.api_requests;
create policy "insert own api requests"
  on public.api_requests for insert
  with check (auth.uid() = user_id);
