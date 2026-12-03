-- Preserve the live message API; enforce boundaries for every client, including direct RPC calls.
create or replace function public.send_match_message(p_match_id uuid, p_content text)
returns table(id uuid, match_id uuid, sender_id uuid, type text, content text,
 created_at timestamptz, delivered_at timestamptz, read_at timestamptz)
language plpgsql security definer set search_path = public as $$
declare v_content text := nullif(trim(p_content),'');
begin
 if auth.uid() is null then raise exception 'Not authenticated'; end if;
 if v_content is null then raise exception 'Message content cannot be empty.'; end if;
 if not exists (
  select 1 from public.matches m where m.id=p_match_id
  and auth.uid() in (m.user1_id,m.user2_id)
  and m.unmatched_at is null
  and public.invitation_pair_allowed(m.user1_id,m.user2_id)
 ) then raise exception 'This conversation is unavailable.'; end if;
 return query insert into public.messages(match_id,sender_id,type,content)
 values(p_match_id,auth.uid(),'text',v_content)
 returning messages.id,messages.match_id,messages.sender_id,messages.type::text,
 messages.content,messages.created_at,messages.delivered_at,messages.read_at;
 update public.matches set last_message_at=now() where matches.id=p_match_id;
end $$;
revoke all on function public.send_match_message(uuid,text) from public,anon;
grant execute on function public.send_match_message(uuid,text) to authenticated;
