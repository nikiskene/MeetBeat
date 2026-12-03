import { PGlite } from '@electric-sql/pglite';
import { readFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
const db = new PGlite();
const user = n => `00000000-0000-0000-0000-${String(n).padStart(12, '0')}`;
const load = path => readFile(new URL(path, import.meta.url), 'utf8');
await db.exec(await load('./schema.sql'));
for (const name of ['20261203090000_invitations.sql', '20261203091000_invitation_consent.sql', '20261203092000_invitation_moderation.sql', '20261203093000_message_boundaries.sql']) {
  await db.exec(await load(`../../supabase/migrations/${name}`));
}
for (const n of [1,2,3,4,5,6,99]) {
  await db.query('insert into auth.users(id) values($1)',[user(n)]);
  await db.query(`insert into profiles(id,display_name,city,birthdate,latitude,longitude)
    values($1,$2,'Vienna','1990-01-01',48.2,16.3)`,[user(n),`Member ${n}`]);
}
await db.query('insert into user_roles values($1,$2)',[user(99),'super_admin']);
await db.exec(`update profiles set birthdate=current_date-interval '17 years' where id='${user(4)}';
 update profiles set is_banned=true where id='${user(5)}';
 update profiles set latitude=0,longitude=0 where id='${user(6)}';`);
async function as(n, sql, params=[], role='authenticated') {
  await db.exec('begin');
  try {
    await db.query("select set_config('request.jwt.claim.sub',$1,true)",[n ? user(n) : '']);
    await db.exec(`set local role ${role}`);
    const result = await db.query(sql,params);
    await db.exec('commit');
    return result.rows;
  } catch(e) { await db.exec('rollback'); throw e; }
}
let checks=0;
async function test(name, fn) { await fn(); checks++; console.log(`PASS ${name}`); }
const publish = (n,title='A quiet coffee',body='A quiet cafe and a conversation without pressure.') => as(n,
 `select publish_connection_invitation('coffee',$1,$2,array['Quiet setting']) id`,[title,body]);
const feed = n => as(n,"select * from get_connection_invitations('coffee')");
const reply = (n,id) => as(n,'select reply_to_invitation($1,$2) id',[id,'Coffee and quiet sounds perfect.']);
const resolve = (n,id,action='accept') => as(n,'select resolve_invitation_reply($1,$2) id',[id,action]);
await test('anonymous publish denied',()=>assert.rejects(()=>publish(null)));
await test('anon role cannot read feed',()=>assert.rejects(()=>as(null,'select * from get_connection_invitations(null)',[],'anon')));
await test('minor cannot publish',()=>assert.rejects(()=>publish(4)));
await test('banned member cannot publish',()=>assert.rejects(()=>publish(5)));
await test('invalid text rejected',()=>assert.rejects(()=>publish(1,'x','short')));
const [{id: first}] = await publish(1);
await test('owner sees their own invitation',async()=>assert.equal((await feed(1))[0].id,first));
await test('nearby member sees invitation',async()=>assert.equal((await feed(2))[0].title,'A quiet coffee'));
await test('minor cannot read feed',async()=>assert.equal((await feed(4)).length,0));
await test('banned member cannot read feed',async()=>assert.equal((await feed(5)).length,0));
await test('distance excludes far member',async()=>assert.equal((await feed(6)).length,0));
await test('far member cannot reply by guessed ID',()=>assert.rejects(()=>reply(6,first)));
await test('unsupported comfort rejected',()=>assert.rejects(()=>as(1,
 "select publish_connection_invitation('coffee','A quiet coffee','Enough detail for a meeting.',array['Diagnosis'])")));
await test('unsupported BEAT rejected',()=>assert.rejects(()=>as(1,
 "select publish_connection_invitation('unknown','A quiet coffee','Enough detail for a meeting.',array[]::text[])")));
await test('owner cannot reply to self',()=>assert.rejects(()=>reply(1,first)));
await test('strangers cannot mutate table',()=>assert.rejects(()=>as(2,'delete from connection_invitations')));
const [{id: response}] = await reply(2,first);
await test('reply does not open conversation',async()=>assert.equal((await db.query('select * from matches')).rows.length,0));
await test('duplicate reply rejected',()=>assert.rejects(()=>reply(2,first)));
await test('stranger cannot read replies',async()=>assert.equal((await as(3,'select * from get_invitation_replies()')).length,0));
await test('responder cannot accept own reply',()=>assert.rejects(()=>resolve(2,response)));
await test('stranger cannot accept reply',()=>assert.rejects(()=>resolve(3,response)));
const [{id: match}] = await resolve(1,response);
await test('owner acceptance opens one conversation',async()=>assert.equal((await db.query('select * from matches')).rows.length,1));
await test('accept retry is idempotent',async()=>assert.equal((await resolve(1,response))[0].id,match));
await test('accepted reply cannot be withdrawn',()=>assert.rejects(()=>resolve(2,response,'withdraw')));
await test('block removes invitations and replies',async()=>{
 await db.query('insert into blocks values($1,$2)',[user(1),user(2)]);
 assert.equal((await feed(2)).length,0);
 assert.equal((await as(2,'select * from get_invitation_replies()')).length,0);
 await assert.rejects(()=>resolve(1,response));
 await db.exec('delete from blocks');
});
await test('replacement closes previous invitation',async()=>{
 await publish(1,'A fresh invitation');
 assert.equal((await feed(1)).length,1);
 await assert.rejects(()=>reply(3,first));
});
const current = (await feed(1))[0].id;
const [{id: pending}] = await reply(3,current);
await test('withdraw prevents subsequent acceptance',async()=>{
 await resolve(3,pending,'withdraw'); await assert.rejects(()=>resolve(1,pending));
});
await test('only owner can close invitation',()=>assert.rejects(()=>as(2,'select close_connection_invitation($1)',[current])));
await test('expiry blocks feed and replies',async()=>{
 await db.query("update connection_invitations set expires_at=now()-interval '1 second' where id=$1",[current]);
 assert.equal((await feed(1)).length,0); await assert.rejects(()=>reply(2,current));
});
const [{id: reported}] = await publish(1);
await test('report requires visible invitation',()=>assert.rejects(()=>as(6,'select report_connection_invitation($1,$2)',[reported,'Spam invitation'])));
await as(2,'select report_connection_invitation($1,$2)',[reported,'Spam invitation']);
await test('reports private to admins',async()=>{
 assert.equal((await as(2,'select * from invitation_reports')).length,0);
 await assert.rejects(()=>as(2,'select * from admin_invitation_reports()'));
 assert.equal((await as(99,'select * from admin_invitation_reports()')).length,1);
});
await test('moderator removal closes invitation',async()=>{
 const [{id}] = await as(99,'select * from admin_invitation_reports()');
 await as(99,'select review_invitation_report($1,true)',[id]);
 assert.equal((await feed(2)).length,0);
 assert.equal((await as(99,'select * from admin_invitation_reports()')).length,0);
});
await test('unmatched conversation cannot be silently reopened',async()=>{
 await db.query('update matches set unmatched_at=now() where id=$1',[match]);
 const [{id}] = await publish(1);
 const [{id: r}] = await reply(2,id);
 await assert.rejects(()=>resolve(1,r));
});
await test('host can report an unsolicited reply before accepting',async()=>{
 const [{id}] = await publish(1);
 const [{id: r}] = await reply(3,id);
 await assert.rejects(()=>as(2,'select report_invitation_reply($1,$2)',[r,'Harassing reply']));
 await as(1,'select report_invitation_reply($1,$2)',[r,'Harassing reply']);
 const [report] = await as(99,'select * from admin_invitation_reports()');
 assert.equal(report.body,'Coffee and quiet sounds perfect.');
 await as(99,'select review_invitation_report($1,true)',[report.id]);
 await assert.rejects(()=>resolve(1,r));
 assert.equal((await feed(1)).length,1); // Moderating a reply must not remove its host's invitation.
});
await test('expired invitation cannot open a conversation',async()=>{
 const [{id}] = await publish(1);
 const [{id: r}] = await reply(3,id);
 await db.query("update connection_invitations set expires_at=now()-interval '1 second' where id=$1",[id]);
 await assert.rejects(()=>resolve(1,r));
 const rows=await as(1,'select * from get_invitation_replies()');
 assert.equal(rows.find(row=>row.id===r).is_open,false);
});
await test('distance setting is mutual',async()=>{
 await publish(1);
 await db.query('update profiles set latitude=48.25 where id=$1',[user(2)]);
 await db.query('insert into discovery_settings values($1,1)',[user(1)]);
 assert.equal((await feed(2)).length,0);
 await db.exec('delete from discovery_settings');
 await db.query('update profiles set latitude=48.2 where id=$1',[user(2)]);
});
await test('deleted accounts cannot publish or receive replies',async()=>{
 const [{id}] = await publish(1);
 await db.query('update auth.users set deleted_at=now() where id=$1',[user(1)]);
 await assert.rejects(()=>publish(1));
 await assert.rejects(()=>reply(2,id));
});
await db.close();
console.log(`${checks} invitation database checks passed`);
