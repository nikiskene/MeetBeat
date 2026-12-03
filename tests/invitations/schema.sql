-- Minimal legacy-schema contract; production migrations must also be rehearsed on staging.
create role anon;
create role authenticated;
create schema auth;
create table auth.users(id uuid primary key, deleted_at timestamptz);
create function auth.uid() returns uuid language sql stable as $$
 select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
$$;
grant usage on schema public,auth to anon,authenticated;
grant execute on function auth.uid() to anon,authenticated;
create table public.profiles(
 id uuid primary key references auth.users(id),display_name text,city text,
 birthdate date,is_banned boolean default false,latitude double precision,longitude double precision
);
create table public.blocks(blocker_id uuid,blocked_id uuid);
create table public.discovery_settings(user_id uuid primary key,max_distance_km integer);
create table public.matches(
 id uuid primary key default gen_random_uuid(),user1_id uuid,user2_id uuid,
 created_at timestamptz not null default now(),last_message_at timestamptz,
 unmatched_at timestamptz,unmatched_by uuid references public.profiles(id),
 check(user1_id<>user2_id)
);
create table public.user_roles(user_id uuid,role text);
-- Model the documented legacy failure so new moderation must be independent.
create function public.is_super_admin() returns boolean language plpgsql as $$
 begin raise exception 'Legacy admin RPC is broken'; end
$$;

create table public.messages(
 id uuid primary key default gen_random_uuid(),match_id uuid references public.matches(id),
 sender_id uuid references public.profiles(id),type text,content text,
 created_at timestamptz not null default now(),delivered_at timestamptz,read_at timestamptz
);
