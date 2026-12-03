-- Accept only an explicit reply; messaging reuses existing match moderation and RPCs.
create function public.resolve_invitation_reply(p_id uuid,p_action text) returns uuid
language plpgsql security definer set search_path = public as $$
declare reply invitation_replies; invitation connection_invitations; result uuid;
begin
 select * into reply from invitation_replies where id=p_id for update;
 if not found then raise exception 'Reply unavailable'; end if;
 select * into invitation from connection_invitations where id=reply.invitation_id for update;
 if p_action = 'withdraw' and auth.uid()=reply.responder_id and reply.status='pending' then
 update invitation_replies set status='withdrawn' where id=p_id; return null;
 end if;
 if auth.uid() is distinct from invitation.owner_id
 or not invitation_pair_allowed(invitation.owner_id,reply.responder_id) then
 raise exception 'Reply unavailable'; end if;
 if reply.status='accepted' and p_action='accept' then return reply.match_id; end if;
 if reply.status <> 'pending' then raise exception 'Reply already resolved'; end if;
 if p_action='decline' then
 update invitation_replies set status='declined' where id=p_id; return null;
 end if;
 if p_action <> 'accept' or p_action is null or invitation.closed_at is not null
 or invitation.expires_at <= now() then raise exception 'Invitation unavailable'; end if;
 -- Lock the unordered pair to avoid duplicate conversations on repeated invitations.
 perform pg_advisory_xact_lock(hashtextextended(
 least(invitation.owner_id,reply.responder_id)::text || greatest(invitation.owner_id,reply.responder_id)::text,0));
 select id into result from matches where
 (user1_id=invitation.owner_id and user2_id=reply.responder_id)
 or (user2_id=invitation.owner_id and user1_id=reply.responder_id)
 order by created_at desc limit 1 for update;
 if result is not null then
 -- An unmatch is a boundary: never silently reactivate an old conversation.
 if exists(select 1 from matches where id=result and unmatched_at is not null) then
 raise exception 'A previous connection was ended'; end if;
 else
 insert into matches(user1_id,user2_id) values(
 least(invitation.owner_id,reply.responder_id),greatest(invitation.owner_id,reply.responder_id))
 returning id into result;
 end if;
 update invitation_replies set status='accepted',match_id=result where id=p_id;
 return result;
end $$;
revoke all on function public.resolve_invitation_reply(uuid,text) from public,anon;
grant execute on function public.resolve_invitation_reply(uuid,text) to authenticated;
