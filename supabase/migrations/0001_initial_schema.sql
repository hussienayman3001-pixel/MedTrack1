create extension if not exists pgcrypto;
create table if not exists public.profiles(id uuid primary key references auth.users(id) on delete cascade, username text unique not null, display_name text not null, role text not null default 'student' check(role in ('student','admin')), is_active boolean not null default true, hide_study_status boolean not null default false, created_at timestamptz not null default now());
create table if not exists public.study_progress(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,session_id text not null,is_completed boolean not null default false,is_difficult boolean not null default false,needs_review boolean not null default false,reviewed_at timestamptz,updated_at timestamptz not null default now(),unique(user_id,session_id));
create table if not exists public.study_goals(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,title text not null,module_codes text[] not null default '{}',starts_on date not null,deadline date not null,target_sessions integer not null default 0 check(target_sessions>=0),completed_at timestamptz,created_at timestamptz not null default now(),check(deadline>=starts_on));
create table if not exists public.study_sessions(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,idempotency_key uuid not null,started_at timestamptz not null,ended_at timestamptz,focus_seconds integer not null default 0 check(focus_seconds>=0),completed boolean not null default false,points_awarded integer not null default 0,unique(user_id,idempotency_key));
create table if not exists public.chat_messages(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,room text not null check(room in ('general','questions')),body text not null check(length(body) between 1 and 5000),created_at timestamptz not null default now());
create table if not exists public.quizzes(id uuid primary key default gen_random_uuid(),title text not null,module_code text not null,description text not null default '',questions jsonb not null,created_by uuid references auth.users(id),published boolean not null default false,created_at timestamptz not null default now());
create table if not exists public.quiz_attempts(id uuid primary key default gen_random_uuid(),quiz_id uuid not null references public.quizzes(id) on delete cascade,user_id uuid not null references auth.users(id) on delete cascade,answers jsonb not null default '{}',score numeric,submitted_at timestamptz,created_at timestamptz not null default now());
create table if not exists public.wrong_answers(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,quiz_id uuid not null references public.quizzes(id) on delete cascade,question_index integer not null,user_answer jsonb,created_at timestamptz not null default now(),unique(user_id,quiz_id,question_index));
create table if not exists public.study_status(user_id uuid primary key references auth.users(id) on delete cascade,is_studying boolean not null default false,visible_to_students boolean not null default true,updated_at timestamptz not null default now());
create table if not exists public.pokes(id uuid primary key default gen_random_uuid(),sender_id uuid not null references auth.users(id) on delete cascade,receiver_id uuid not null references auth.users(id) on delete cascade,created_at timestamptz not null default now(),read_at timestamptz);
create table if not exists public.shared_files(id uuid primary key default gen_random_uuid(),owner_id uuid not null references auth.users(id) on delete cascade,room text not null default 'questions',storage_path text not null,file_name text not null,mime_type text not null,size_bytes bigint not null,created_at timestamptz not null default now());
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin' and is_active=true); $$;
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$ begin insert into public.profiles(id,username,display_name) values(new.id,coalesce(new.raw_user_meta_data->>'username',split_part(new.email,'@',1)),coalesce(new.raw_user_meta_data->>'display_name',split_part(new.email,'@',1))); return new; end; $$;
drop trigger if exists on_auth_user_created on auth.users; create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
-- RLS
do $$ declare t text; begin foreach t in array array['profiles','study_progress','study_goals','study_sessions','chat_messages','quizzes','quiz_attempts','wrong_answers','study_status','pokes','shared_files'] loop execute format('alter table public.%I enable row level security',t); end loop; end $$;
create policy profiles_read_auth on public.profiles for select to authenticated using(true);
create policy profiles_update_self_or_admin on public.profiles for update to authenticated using(auth.uid()=id or public.is_admin()) with check(auth.uid()=id or public.is_admin());
create policy progress_owner_admin on public.study_progress for all to authenticated using(auth.uid()=user_id or public.is_admin()) with check(auth.uid()=user_id or public.is_admin());
create policy goals_owner_admin on public.study_goals for all to authenticated using(auth.uid()=user_id or public.is_admin()) with check(auth.uid()=user_id or public.is_admin());
create policy sessions_owner_admin on public.study_sessions for all to authenticated using(auth.uid()=user_id or public.is_admin()) with check(auth.uid()=user_id or public.is_admin());
create policy chat_read_auth on public.chat_messages for select to authenticated using(true);
create policy chat_insert_self on public.chat_messages for insert to authenticated with check(auth.uid()=user_id);
create policy quiz_read_published on public.quizzes for select to authenticated using(published=true or public.is_admin());
create policy quiz_admin_manage on public.quizzes for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy attempts_self_admin on public.quiz_attempts for all to authenticated using(auth.uid()=user_id or public.is_admin()) with check(auth.uid()=user_id or public.is_admin());
create policy wrong_self_admin on public.wrong_answers for all to authenticated using(auth.uid()=user_id or public.is_admin()) with check(auth.uid()=user_id or public.is_admin());
create policy status_read_auth on public.study_status for select to authenticated using(auth.uid()=user_id or public.is_admin() or (visible_to_students and not exists(select 1 from public.profiles p where p.id=study_status.user_id and p.hide_study_status)));
create policy status_write_self_admin on public.study_status for all to authenticated using(auth.uid()=user_id or public.is_admin()) with check(auth.uid()=user_id or public.is_admin());
create policy pokes_read_participants on public.pokes for select to authenticated using(auth.uid()=sender_id or auth.uid()=receiver_id or public.is_admin());
create policy pokes_send_self on public.pokes for insert to authenticated with check(auth.uid()=sender_id);
create policy files_read_auth on public.shared_files for select to authenticated using(true);
create policy files_insert_owner on public.shared_files for insert to authenticated with check(auth.uid()=owner_id);

-- Prevent students from escalating their own role or reactivating disabled accounts.
revoke update on public.profiles from authenticated;
grant update(display_name, hide_study_status) on public.profiles to authenticated;

-- Enable realtime delivery for chat messages.
alter publication supabase_realtime add table public.chat_messages;
