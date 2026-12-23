-- p_limit=0 records usage without applying a monthly cap.
create or replace function public.nobu_reserve_ocr(p_limit integer)
returns integer language plpgsql set search_path to ''
as $function$
declare used integer;
begin
 if p_limit is null or p_limit not between 0 and 30 then raise exception 'invalid quota'; end if;
 insert into public.nobu_ocr_monthly(month_start, attempts)
 values (date_trunc('month', now() at time zone 'Asia/Tokyo')::date, 1)
 on conflict (month_start) do update set attempts=public.nobu_ocr_monthly.attempts+1
 where p_limit=0 or public.nobu_ocr_monthly.attempts<p_limit
 returning attempts into used;
 return used;
end
$function$;
revoke execute on function public.nobu_reserve_ocr(integer) from public, anon, authenticated;
grant execute on function public.nobu_reserve_ocr(integer) to service_role;
