-- Run once in the Supabase SQL Editor. No email/password authentication required.
-- Tables are private; only pie_room is exposed. The room code is a bearer secret.
begin;
create schema if not exists pie_private;
revoke all on schema pie_private from public, anon, authenticated;
create table if not exists pie_private.rooms (
 code_hash text primary key,
 state jsonb not null default '{"tasters":[],"brands":[],"reviews":[]}'::jsonb,
 updated_at timestamptz not null default now()
);
alter table pie_private.rooms enable row level security;
revoke all on pie_private.rooms from public, anon, authenticated;
create or replace function public.pie_room(room_code text, action text default 'get', payload jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
 room_hash text; s jsonb; collection text; clean_name text; entry jsonb; scores jsonb; k text;
 keys constant text[] := array['design','pastry','bake','filling','ratio','festive','value'];
begin
 if room_code is null or length(trim(room_code))<16 or length(room_code)>128 then
  raise exception 'Use a private room code of 16–128 characters.';
 end if;
 if action is null or action not in ('get','add_taster','add_brand','save_review') then raise exception 'Unknown action.'; end if;
 if payload is null or jsonb_typeof(payload)<>'object' then raise exception 'Invalid payload.'; end if;
 room_hash := encode(sha256(convert_to(trim(room_code),'UTF8')),'hex');
 insert into pie_private.rooms(code_hash) values(room_hash) on conflict do nothing;
 select state into s from pie_private.rooms where code_hash=room_hash for update;
 if action in ('add_taster','add_brand') then
  collection := case when action='add_taster' then 'tasters' else 'brands' end;
  if jsonb_typeof(payload->'name') is distinct from 'string' then raise exception 'Please enter a name.'; end if;
  clean_name := trim(payload->>'name');
  if length(clean_name)<1 or length(clean_name)>80 then raise exception 'Names must be 1–80 characters.'; end if;
  if not exists(select 1 from jsonb_array_elements(s->collection) x where lower(x->>'name')=lower(clean_name)) then
   if jsonb_array_length(s->collection)>=500 then raise exception 'This room has reached its list limit.'; end if;
   entry:=jsonb_build_object('id',gen_random_uuid()::text,'name',clean_name);
   s:=jsonb_set(s,array[collection],(s->collection)||jsonb_build_array(entry));
  end if;
 elsif action='save_review' then
  if not exists(select 1 from jsonb_array_elements(s->'tasters') x where x->>'id'=payload->>'taster') or
     not exists(select 1 from jsonb_array_elements(s->'brands') x where x->>'id'=payload->>'brand') then
   raise exception 'Choose an existing taster and brand.';
  end if;
  scores:=payload->'scores';
  if jsonb_typeof(scores) is distinct from 'object' then raise exception 'All seven star ratings are required.'; end if;
  if (select count(*) from jsonb_object_keys(scores))<>7 then raise exception 'All seven star ratings are required.'; end if;
  foreach k in array keys loop
   if jsonb_typeof(scores->k) is distinct from 'number' or not ((scores->>k) = any(array['1','2','3','4','5'])) then
    raise exception 'Each rating must be a whole number from 1 to 5.';
   end if;
  end loop;
  if jsonb_typeof(payload->'notes') is distinct from 'string' or length(payload->>'notes')>1200 then raise exception 'Notes must be under 1,200 characters.'; end if;
  entry:=jsonb_build_object('brand',payload->>'brand','taster',payload->>'taster','scores',scores,'notes',payload->>'notes','updated',to_char(clock_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'));
  s:=jsonb_set(s,'{reviews}',coalesce((select jsonb_agg(x) from jsonb_array_elements(s->'reviews') x where not (x->>'taster'=payload->>'taster' and x->>'brand'=payload->>'brand')),'[]'::jsonb)||jsonb_build_array(entry));
 end if;
 if action<>'get' then update pie_private.rooms set state=s,updated_at=now() where code_hash=room_hash; end if;
 return s;
end;
$$;
revoke all on function public.pie_room(text,text,jsonb) from public;
grant execute on function public.pie_room(text,text,jsonb) to anon, authenticated;
commit;
