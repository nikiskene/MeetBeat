import { PGlite } from '@electric-sql/pglite';
import { readFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
const db = new PGlite();
const load = path => readFile(new URL(path, import.meta.url), 'utf8');
await db.exec(await load('./schema.sql'));
for (const name of ['20261203090000_invitations.sql', '20261203091000_invitation_consent.sql',
  '20261203092000_invitation_moderation.sql', '20261203093000_message_boundaries.sql']) {
  await db.exec(await load(`../../supabase/migrations/${name}`));
}
const user = n => `00000000-0000-0000-0000-${String(n).padStart(12,'0')}`;
for (const n of [1,2,3]) {
  await db.query('insert into auth.users(id) values($1)',[user(n)]);
  await db.query("insert into profiles(id,birthdate) values($1,'1990-01-01')",[user(n)]);
}
const {rows:[match]}=await db.query('insert into matches(user1_id,user2_id) values($1,$2) returning id',[user(1),user(2)]);
async function send(n, content='Hello') {
  await db.exec('begin');
  try {
    await db.query("select set_config('request.jwt.claim.sub',$1,true)",[n ? user(n) : '']);
    await db.exec('set local role authenticated');
    const result=await db.query('select * from send_match_message($1,$2)',[match.id,content]);
    await db.exec('commit');
    return result.rows;
  } catch(e) { await db.exec('rollback'); throw e; }
}
let checks=0;
async function test(name, fn) { await fn(); checks++; console.log(`PASS ${name}`); }
await test('participant can send in an active conversation',async()=>assert.equal((await send(1))[0].content,'Hello'));
await test('other participant can reply',async()=>assert.equal((await send(2))[0].sender_id,user(2)));
await test('stranger cannot send',()=>assert.rejects(()=>send(3)));
await test('anonymous cannot send',()=>assert.rejects(()=>send(null)));
await test('empty message rejected',()=>assert.rejects(()=>send(1,'   ')));
await test('block enforced in either direction',async()=>{
  await db.query('insert into blocks values($1,$2)',[user(1),user(2)]);
  await assert.rejects(()=>send(1)); await assert.rejects(()=>send(2));
  await db.exec('delete from blocks');
});
await test('ended connection cannot receive messages',async()=>{
  await db.query('update matches set unmatched_at=now() where id=$1',[match.id]);
  await assert.rejects(()=>send(1)); await assert.rejects(()=>send(2));
  await db.query('update matches set unmatched_at=null where id=$1',[match.id]);
});
await test('banned participant cannot send or receive',async()=>{
  await db.query('update profiles set is_banned=true where id=$1',[user(2)]);
  await assert.rejects(()=>send(1)); await assert.rejects(()=>send(2));
  await db.query('update profiles set is_banned=false where id=$1',[user(2)]);
});
await test('deleted participant cannot send or receive',async()=>{
  await db.query('update auth.users set deleted_at=now() where id=$1',[user(2)]);
  await assert.rejects(()=>send(1)); await assert.rejects(()=>send(2));
});
await test('denied messages never reach storage',async()=>assert.equal((await db.query('select count(*)::int as n from messages')).rows[0].n,2));
console.log(`${checks} message boundary checks passed`);
await db.close();
