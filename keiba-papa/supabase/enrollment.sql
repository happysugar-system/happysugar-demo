create table public.nobu_enrollment (
 email text primary key check(email=lower(email)),
 token_hash text not null,
 expires_at timestamptz not null,
 claimed_at timestamptz
);
alter table public.nobu_enrollment enable row level security;
revoke all on public.nobu_enrollment from anon, authenticated;
grant all on public.nobu_enrollment to service_role;
create function public.nobu_claim_enrollment(p_email text,p_token text) returns boolean
language plpgsql security invoker set search_path='' as $$
declare claimed boolean;
begin
 update public.nobu_enrollment set claimed_at=now()
 where email=lower(trim(p_email)) and token_hash=encode(sha256(convert_to(p_token,'UTF8')),'hex')
 and claimed_at is null and expires_at>now()
 returning true into claimed;
 return coalesce(claimed,false);
end $$;
revoke all on function public.nobu_claim_enrollment(text,text) from public, anon, authenticated;
grant execute on function public.nobu_claim_enrollment(text,text) to service_role;