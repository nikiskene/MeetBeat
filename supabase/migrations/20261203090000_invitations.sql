-- Additive: existing profiles, matches and the web app remain compatible.
create table public.connection_invitations (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references public.profiles(id) on delete cascade,
 beat text not null check (beat in ('deep_talk','coffee','dreamy_walk','quiet_time','laugh','flirt',
 'adventure','create','museum','playlist','philosophy','outside','unforgettable')),
 title text not null check (char_length(btrim(title)) between 5 and 100),
 body text not null check (char_length(btrim(body)) between 10 and 600),
 comforts text[] not null default '{}' check (cardinality(comforts) <= 5 and comforts <@
 array['Quiet setting','Direct communication','Time to reply','Silence is welcome','One-to-one']::text[]),
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default now() + interval '24 hours',
 closed_at timestamptz
);
create index invitation_feed on public.connection_invitations(beat, expires_at) where closed_at is null;
create table public.invitation_replies (
 id uuid primary key default gen_random_uuid(),
 invitation_id uuid not null references public.connection_invitations(id) on delete cascade,
 responder_id uuid not null references public.profiles(id) on delete cascade,
 note text not null check (char_length(btrim(note)) between 5 and 300),
 status text not null default 'pending' check (status in ('pending','accepted','declined','withdrawn')),
 match_id uuid references public.matches(id),
 created_at timestamptz not null default now(),
 unique(invitation_id, responder_id)
);
create table public.invitation_reports (
 id uuid primary key default gen_random_uuid(),
 invitation_id uuid not null references public.connection_invitations(id) on delete cascade,
 reporter_id uuid not null references public.profiles(id) on delete cascade,
 reason text not null check (char_length(btrim(reason)) between 5 and 500),
 reply_id uuid references public.invitation_replies(id) on delete cascade,
 reviewed_at timestamptz,
 created_at timestamptz not null default now(),
 unique nulls not distinct(invitation_id, reporter_id, reply_id)
);
alter table public.connection_invitations enable row level security;
alter table public.invitation_replies enable row level security;
alter table public.invitation_reports enable row level security;
-- All client access uses guarded RPCs; no direct mutations or broad profile reads.
revoke all on public.connection_invitations, public.invitation_replies, public.invitation_reports
 from public, anon, authenticated;
-- Do not depend on the legacy is_super_admin RPC (documented as broken in BACKEND_UPDATE.md).
create function public.can_moderate_invitations() returns boolean
language sql stable security definer set search_path = public as $$
 select auth.uid() is not null and exists(
 select 1 from public.user_roles where user_id=auth.uid() and role::text in ('admin','super_admin'))
$$;
revoke all on function public.can_moderate_invitations() from public,anon;
grant execute on function public.can_moderate_invitations() to authenticated;
create policy "admins review invitation reports" on public.invitation_reports
 for select to authenticated using (public.can_moderate_invitations());
grant select on public.invitation_reports to authenticated;

create function public.invitation_pair_allowed(a uuid, b uuid) returns boolean
language sql stable security definer set search_path = public as $$
 select a is not null and b is not null and a <> b
 and (select count(*) = 2 from profiles p join auth.users u on u.id = p.id
 where p.id in (a,b) and not coalesce(p.is_banned,false) and u.deleted_at is null
 and p.birthdate <= (current_date - interval '18 years')::date)
 and not exists(select 1 from blocks where
 (blocker_id = a and blocked_id = b) or (blocker_id = b and blocked_id = a))
$$;
revoke all on function public.invitation_pair_allowed(uuid,uuid) from public, anon, authenticated;

create function public.publish_connection_invitation(p_beat text, p_title text, p_body text, p_comforts text[])
returns uuid language plpgsql security definer set search_path = public as $$
declare result uuid; caller uuid := auth.uid();
begin
 if caller is null or not exists(select 1 from profiles p join auth.users u on u.id = p.id
 where p.id = caller and not coalesce(p.is_banned,false) and u.deleted_at is null
 and p.birthdate <= (current_date - interval '18 years')::date) then
 raise exception 'An active adult account is required'; end if;
 -- Serialize replacement so each person has at most one open invitation.
 perform pg_advisory_xact_lock(hashtextextended(caller::text,0));
 update connection_invitations set closed_at = now() where owner_id = caller and closed_at is null;
 insert into connection_invitations(owner_id,beat,title,body,comforts)
 values(caller,p_beat,btrim(p_title),btrim(p_body),coalesce(p_comforts,'{}')) returning id into result;
 return result;
end $$;

create function public.get_connection_invitations(p_beat text default null)
returns table(id uuid, owner_id uuid, beat text, title text, body text, comforts text[],
 expires_at timestamptz, display_name text, city text, is_mine boolean)
language sql stable security definer set search_path = public as $$
 select i.id,i.owner_id,i.beat,i.title,i.body,i.comforts,i.expires_at,p.display_name,p.city,
 i.owner_id = auth.uid()
 from connection_invitations i join profiles p on p.id = i.owner_id
 join profiles me on me.id = auth.uid()
 join auth.users caller_account on caller_account.id = me.id and caller_account.deleted_at is null
 left join discovery_settings ds on ds.user_id = me.id
 left join discovery_settings theirs on theirs.user_id = p.id
 where i.closed_at is null and i.expires_at > now()
 and not coalesce(me.is_banned,false) and me.birthdate <= (current_date - interval '18 years')::date
 and (i.owner_id = auth.uid() or (
 public.invitation_pair_allowed(auth.uid(),i.owner_id)
 and (p_beat is null or i.beat = p_beat)
 and me.latitude is not null and me.longitude is not null and p.latitude is not null and p.longitude is not null
 and 6371 * 2 * asin(sqrt(least(1.0,
 power(sin(radians(p.latitude-me.latitude)/2),2) + cos(radians(me.latitude))*cos(radians(p.latitude))*
 power(sin(radians(p.longitude-me.longitude)/2),2)))) <= least(coalesce(ds.max_distance_km,50),coalesce(theirs.max_distance_km,50))
 )) order by (i.owner_id = auth.uid()) desc,i.created_at desc limit 100
$$;

create function public.close_connection_invitation(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
 update connection_invitations set closed_at = now() where id = p_id and owner_id = auth.uid();
 if not found then raise exception 'Invitation unavailable'; end if;
end $$;

create function public.reply_to_invitation(p_id uuid,p_note text) returns uuid
language plpgsql security definer set search_path = public as $$
declare invitation connection_invitations; result uuid;
begin
 select * into invitation from connection_invitations where id = p_id for update;
 if not found or invitation.closed_at is not null or invitation.expires_at <= now()
 or not invitation_pair_allowed(auth.uid(),invitation.owner_id) then
 raise exception 'Invitation unavailable'; end if;
 -- A feed result must still be eligible at reply time (including distance).
 if not exists(select 1 from get_connection_invitations(null) where id = p_id) then
 raise exception 'Invitation unavailable'; end if;
 insert into invitation_replies(invitation_id,responder_id,note)
 values(p_id,auth.uid(),btrim(p_note)) returning id into result;
 return result;
end $$;

create function public.get_invitation_replies()
returns table(id uuid, invitation_id uuid, responder_id uuid, note text, status text,
 match_id uuid, title text, display_name text, other_user_id uuid, is_owner boolean, is_open boolean)
language sql stable security definer set search_path = public as $$
 select r.id,r.invitation_id,r.responder_id,r.note,r.status,r.match_id,i.title,p.display_name,p.id,
 i.owner_id = auth.uid(), (i.closed_at is null and i.expires_at > now()) from invitation_replies r
 join connection_invitations i on i.id = r.invitation_id
 join profiles p on p.id = case when i.owner_id = auth.uid() then r.responder_id else i.owner_id end
 where auth.uid() in (i.owner_id,r.responder_id)
 and invitation_pair_allowed(i.owner_id,r.responder_id)
 order by r.created_at desc limit 100
$$;

create function public.report_connection_invitation(p_id uuid,p_reason text) returns void
language plpgsql security definer set search_path = public as $$
begin
 if not exists(select 1 from get_connection_invitations(null) where id=p_id and not is_mine) then
 raise exception 'Invitation unavailable'; end if;
 insert into invitation_reports(invitation_id,reporter_id,reason) values(p_id,auth.uid(),btrim(p_reason))
 on conflict(invitation_id,reporter_id,reply_id) do update set reason = excluded.reason,reviewed_at=null;
end $$;

revoke all on function public.publish_connection_invitation(text,text,text,text[]),
 public.get_connection_invitations(text),public.close_connection_invitation(uuid),
 public.reply_to_invitation(uuid,text),public.get_invitation_replies(),
 public.report_connection_invitation(uuid,text) from public, anon;
grant execute on function public.publish_connection_invitation(text,text,text,text[]),
 public.get_connection_invitations(text),public.close_connection_invitation(uuid),
 public.reply_to_invitation(uuid,text),public.get_invitation_replies(),
 public.report_connection_invitation(uuid,text) to authenticated;
