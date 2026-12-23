-- NOBUKEIBA only. No cross-project references.
create table public.nobu_members (
 user_id uuid primary key references auth.users(id) on delete cascade,
 enabled boolean not null default true,
 created_at timestamptz not null default now()
);
alter table public.nobu_members enable row level security;
revoke all on public.nobu_members from anon, authenticated;
grant select on public.nobu_members to authenticated;
grant all on public.nobu_members to service_role;
create policy "member reads own membership" on public.nobu_members for select to authenticated using ((select auth.uid()) = user_id);
create table public.nobu_race_notes (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
 title text not null check (char_length(title) between 1 and 120),
 race_data jsonb not null check (jsonb_typeof(race_data)='object' and octet_length(race_data::text)<=900000),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index nobu_race_notes_user_updated_idx on public.nobu_race_notes(user_id, updated_at desc);
alter table public.nobu_race_notes enable row level security;
revoke all on public.nobu_race_notes from anon, authenticated;
grant select, insert, update, delete on public.nobu_race_notes to authenticated;
grant all on public.nobu_race_notes to service_role;
create policy "member manages own notes" on public.nobu_race_notes for all to authenticated
 using ((select auth.uid()) = user_id and exists(select 1 from public.nobu_members m where m.user_id=(select auth.uid()) and m.enabled))
 with check ((select auth.uid()) = user_id and exists(select 1 from public.nobu_members m where m.user_id=(select auth.uid()) and m.enabled));
create table public.nobu_ocr_monthly (
 month_start date primary key,
 attempts integer not null default 0 check(attempts>=0)
);
alter table public.nobu_ocr_monthly enable row level security;
revoke all on public.nobu_ocr_monthly from anon, authenticated;
grant all on public.nobu_ocr_monthly to service_role;
create function public.nobu_reserve_ocr(p_limit integer)
returns integer language plpgsql security invoker set search_path = '' as $$
declare used integer;
begin
 if p_limit not between 1 and 30 then raise exception 'invalid quota'; end if;
 insert into public.nobu_ocr_monthly(month_start, attempts)
 values (date_trunc('month', now() at time zone 'Asia/Tokyo')::date, 1)
 on conflict (month_start) do update set attempts=public.nobu_ocr_monthly.attempts+1
 where public.nobu_ocr_monthly.attempts<p_limit
 returning attempts into used;
 return used;
end
$$;
revoke all on function public.nobu_reserve_ocr(integer) from public, anon, authenticated;
grant execute on function public.nobu_reserve_ocr(integer) to service_role;