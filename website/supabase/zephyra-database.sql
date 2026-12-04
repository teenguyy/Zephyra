-- ════════════════════════════════════════════════════════════════════════
--  ZEPHYRA website — Supabase database setup (for later use)
-- ════════════════════════════════════════════════════════════════════════
--
--  HOW TO USE
--    Supabase dashboard → SQL Editor → New query → paste this whole file → Run.
--    Safe to run more than once. It only creates the objects below and
--    never modifies or deletes any existing table.
--
--  WHAT IT CREATES
--    1. public.feedback       anonymous feedback from the website form
--                             (insert-only for the public, rate limited)
--    2. public.app_releases   optional: APK versions and release notes
--                             (public can read published releases only)
--    3. storage "releases"    optional: public bucket to host the APK file
--
--  The website works without this file. Run it when you're ready to
--  connect Supabase, then set NEXT_PUBLIC_SUPABASE_URL and
--  NEXT_PUBLIC_SUPABASE_ANON_KEY in .env.local.
-- ════════════════════════════════════════════════════════════════════════


-- ────────────────────────────────────────────────────────────────────────
--  1. FEEDBACK
-- ────────────────────────────────────────────────────────────────────────
create table if not exists public.feedback (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  name        text check (name is null or char_length(name) between 1 and 80),
  email       text check (
                email is null or (
                  char_length(email) <= 254
                  and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'
                )
              ),
  category    text not null check (category in (
                'general', 'bug', 'feature', 'ux', 'suggestion'
              )),
  message     text not null check (char_length(btrim(message)) between 10 and 2000),
  rating      smallint check (rating is null or rating between 1 and 5),
  -- Salted SHA-256 of the sender's IP, set by the trigger below. Used only
  -- for rate limiting; the raw IP is never stored.
  sender_hash text
);

create index if not exists feedback_sender_recent_idx
  on public.feedback (sender_hash, created_at desc);
create index if not exists feedback_created_at_idx
  on public.feedback (created_at desc);

-- ── Row Level Security ──────────────────────────────────────────────────
alter table public.feedback enable row level security;

-- Column-level grants: the public can write only these five fields.
revoke all on public.feedback from anon, authenticated;
grant insert (name, email, category, message, rating)
  on public.feedback to anon, authenticated;

drop policy if exists "Anyone can submit feedback" on public.feedback;
create policy "Anyone can submit feedback"
  on public.feedback
  for insert
  to anon, authenticated
  with check (true);  -- field rules are enforced by the CHECK constraints above
-- No SELECT / UPDATE / DELETE policies: those operations are denied.

-- ── Server-side spam protection and rate limiting ──────────────────────
create or replace function public.feedback_before_insert()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  headers json;
  sender  text;
  recent  int;
  hourly  int;
begin
  -- Never trust client-supplied values for these.
  new.id         := gen_random_uuid();
  new.created_at := now();

  -- Normalise input.
  new.name    := nullif(btrim(new.name), '');
  new.email   := nullif(lower(btrim(new.email)), '');
  new.message := btrim(new.message);

  -- Identify the sender by IP (from the API gateway), hashed with a salt.
  headers := nullif(current_setting('request.headers', true), '')::json;
  sender  := coalesce(
               nullif(btrim(split_part(headers ->> 'x-forwarded-for', ',', 1)), ''),
               headers ->> 'x-real-ip',
               'unknown'
             );
  new.sender_hash := encode(sha256(convert_to('zephyra-feedback:' || sender, 'UTF8')), 'hex');

  -- Max 3 submissions per sender per 10 minutes.
  select count(*) into recent
    from public.feedback
   where sender_hash = new.sender_hash
     and created_at > now() - interval '10 minutes';
  if recent >= 3 then
    raise exception 'rate_limited' using errcode = 'P0001',
      hint = 'Too many submissions. Try again in a few minutes.';
  end if;

  -- Reject the exact same message from the same sender within 24 hours.
  if exists (
    select 1 from public.feedback
     where sender_hash = new.sender_hash
       and message = new.message
       and created_at > now() - interval '24 hours'
  ) then
    raise exception 'duplicate_feedback' using errcode = 'P0001',
      hint = 'This feedback was already received.';
  end if;

  -- Global safety valve against floods: max 200 submissions per hour.
  select count(*) into hourly
    from public.feedback
   where created_at > now() - interval '1 hour';
  if hourly >= 200 then
    raise exception 'rate_limited' using errcode = 'P0001',
      hint = 'Feedback is temporarily busy. Try again later.';
  end if;

  return new;
end;
$$;

revoke all on function public.feedback_before_insert() from public, anon, authenticated;

drop trigger if exists feedback_before_insert on public.feedback;
create trigger feedback_before_insert
  before insert on public.feedback
  for each row execute function public.feedback_before_insert();


-- ────────────────────────────────────────────────────────────────────────
--  2. APP RELEASES (optional)
--  Keeps version info in the database instead of src/config/release.ts.
--  Add rows in Table Editor. Only rows with is_published = true are public.
-- ────────────────────────────────────────────────────────────────────────
create table if not exists public.app_releases (
  id               uuid primary key default gen_random_uuid(),
  created_at       timestamptz not null default now(),
  version          text not null unique
                   check (version ~ '^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$'),
  version_code     integer check (version_code is null or version_code > 0),
  release_date     date,
  apk_url          text check (apk_url is null or apk_url ~ '^https://'),
  file_size_bytes  bigint check (file_size_bytes is null or file_size_bytes > 0),
  min_android      text check (min_android is null or char_length(min_android) <= 60),
  sha256           text check (sha256 is null or sha256 ~ '^[0-9a-f]{64}$'),
  new_features     text[] not null default '{}',
  improvements     text[] not null default '{}',
  bug_fixes        text[] not null default '{}',
  is_published     boolean not null default false
);

create index if not exists app_releases_published_idx
  on public.app_releases (is_published, release_date desc);

alter table public.app_releases enable row level security;

revoke all on public.app_releases from anon, authenticated;
grant select on public.app_releases to anon, authenticated;

drop policy if exists "Public can read published releases" on public.app_releases;
create policy "Public can read published releases"
  on public.app_releases
  for select
  to anon, authenticated
  using (is_published);
-- No public INSERT / UPDATE / DELETE: manage releases from the dashboard.


-- ────────────────────────────────────────────────────────────────────────
--  3. APK STORAGE BUCKET (optional)
--  Public bucket "releases": anyone can download files, nobody can upload
--  through the public API. Upload the APK from Storage in the dashboard,
--  then use its public URL as NEXT_PUBLIC_APK_URL.
-- ────────────────────────────────────────────────────────────────────────
do $$
begin
  if to_regclass('storage.buckets') is not null then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values ('releases', 'releases', true, 209715200,
            array['application/vnd.android.package-archive', 'application/octet-stream'])
    on conflict (id) do nothing;
  else
    raise notice 'storage schema not found (not a Supabase database): skipped bucket';
  end if;
end $$;
