create function public.report_invitation_reply(p_id uuid,p_reason text) returns void
language plpgsql security definer set search_path = public as $$
declare response invitation_replies; invitation connection_invitations;
begin
 select * into response from invitation_replies where id=p_id;
 select * into invitation from connection_invitations where id=response.invitation_id;
 if auth.uid() is distinct from invitation.owner_id
 or not invitation_pair_allowed(auth.uid(),response.responder_id) then raise exception 'Reply unavailable'; end if;
 insert into invitation_reports(invitation_id,reporter_id,reply_id,reason)
 values(invitation.id,auth.uid(),p_id,btrim(p_reason))
 on conflict(invitation_id,reporter_id,reply_id) do update set reason=excluded.reason,reviewed_at=null;
end $$;
create function public.admin_invitation_reports()
returns table(id uuid,title text,body text,reason text,created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
 if auth.uid() is null or not coalesce(public.can_moderate_invitations(),false) then raise exception 'Admin required'; end if;
 return query select r.id,i.title,coalesce(reply.note,i.body),r.reason,r.created_at from invitation_reports r
 join connection_invitations i on i.id=r.invitation_id
 left join invitation_replies reply on reply.id=r.reply_id where r.reviewed_at is null order by r.created_at;
end $$;
create function public.review_invitation_report(p_id uuid,p_remove boolean) returns void
language plpgsql security definer set search_path = public as $$
declare target uuid; response_id uuid;
begin
 if auth.uid() is null or not coalesce(public.can_moderate_invitations(),false) then raise exception 'Admin required'; end if;
 select invitation_id,reply_id into target,response_id from invitation_reports where id=p_id;
 if target is null then raise exception 'Report unavailable'; end if;
 if p_remove and response_id is not null then
 update invitation_replies set note='[Removed by moderation]',
 status=case when status='pending' then 'declined' else status end where id=response_id;
 elsif p_remove then
 update connection_invitations set closed_at=now() where id=target;
 update invitation_replies set status='declined' where invitation_id=target and status='pending';
 end if;
 update invitation_reports set reviewed_at=now() where id=p_id;
end $$;
revoke all on function public.admin_invitation_reports(),public.review_invitation_report(uuid,boolean) from public,anon;
grant execute on function public.admin_invitation_reports(),public.review_invitation_report(uuid,boolean) to authenticated;

revoke all on function public.report_invitation_reply(uuid,text) from public,anon;
grant execute on function public.report_invitation_reply(uuid,text) to authenticated;
