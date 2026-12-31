// SPDX-License-Identifier: GPL-3.0-only
import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import app from "./worker.mjs";
import { validate, command } from "./discord.mjs";

const example = JSON.parse(await readFile(new URL("./wrangler.example.json",import.meta.url)));
const keys = await crypto.subtle.generateKey("Ed25519", true, ["sign","verify"]);
const env = Object.fromEntries(Object.keys(example.vars).map((key,i) => [key, String(100000000000000000n+BigInt(i))]));
env.PUBLIC_KEY = Buffer.from(await crypto.subtle.exportKey("raw",keys.publicKey)).toString("hex");
env.BOT_TOKEN = "generated-test-value";
env.ACTIONS = {limit: async () => ({success:true})};
const user = { id: "300000000000000000" };
const slash = (name,options={}) => ({
  type: 2, data: {name:"wuber",options:[{ name, type:1, options:Object.entries(options).map(([name,value])=>({name,value})) }]}
});
const button = custom_id => ({type:3,data:{component_type:2,custom_id}});
const modal = kind => ({ type: 5, data: {
  custom_id:"rx3."+kind, components:["summary","details"].map(custom_id => ({
    type:18,component:{type:4,custom_id,value:"Private sample @everyone ```"}
  }))
}});
const staff = {member:{user,roles:[env.STAFF_ROLE_ID]}};
const channel = id => ({
  id, type:0, guild_id:env.GUILD_ID,
  permission_overwrites:[
    {type:0,id:env.GUILD_ID,deny:"1024",allow:"0"},
    {type:0,id:env.STAFF_ROLE_ID,deny:"0",allow:"1024"},
    {type:0,id:env.BOT_ROLE_ID,deny:"0",allow:"1024"},
    ...id===env.TEST_CHANNEL_ID ? [{type:0,id:env.INVITED_ROLE_ID,deny:"0",allow:"1024"}] : []
  ]
});

async function request(data,fixture={}) {
  const body = JSON.stringify({
    application_id: env.APPLICATION_ID, guild_id:env.GUILD_ID, channel_id:env.TEST_CHANNEL_ID,
    id:"200000000000000000", token:"test-interaction", member:{user,roles:[env.INVITED_ROLE_ID]}, ...data
  });
  const stamp = String(Math.floor(Date.now()/1000) - (fixture.age || 0));
  const signature = await crypto.subtle.sign("Ed25519",keys.privateKey,new TextEncoder().encode(stamp+body));
  const r = new Request("https://test.invalid/interactions", {method:"POST",body:body+(fixture.changed?" ":""),headers:{
    "x-signature-timestamp": stamp, "x-signature-ed25519":Buffer.from(signature).toString("hex")
  }});
  const promises = [];
  const res = await app.fetch(r,{...env,...fixture.env},{waitUntil: p => promises.push(p)});
  await Promise.all(promises);
  return {status:res.status, response:res.ok ? await res.json() : null};
}

// Every Discord request is intercepted. No network access or bot token required.
const calls = [];
let getChannel, rolePermissions;
globalThis.fetch = async (url,options) => {
  const path = new URL(url).pathname;
  const json = options.body ? JSON.parse(options.body) : null;
  calls.push({path,method:options.method,auth:options.headers.Authorization,json});
  if (options.method==="GET" && path.includes("/channels/")) return Response.json(getChannel(path.split("/").at(-1)));
  if (options.method==="GET" && path.includes("/roles/")) return Response.json({id:path.split("/").at(-1), managed:false, permissions:rolePermissions});
  if (["PUT","DELETE"].includes(options.method)) return new Response(null,{status:204});
  return Response.json({});
};
test.beforeEach(() => {calls.length=0; getChannel=channel; rolePermissions="0";});
const posts=()=>calls.filter(c=>c.method==="POST");

test("example configuration excludes bot credentials and requires distinct IDs",()=>{
  validate(env);
  assert.throws(()=>validate({...env,MAGE_ROLE_ID:env.STAFF_ROLE_ID}));
  assert.throws(()=>validate(example.vars));
  assert(!("BOT_TOKEN" in example.vars));
  assert.deepEqual(command.options.map(s=>s.name),["register","bug","support","session","release"]);
});

test("verified ping succeeds and invalid, stale or unrelated requests fail",async()=>{
  assert.deepEqual((await request({type:1})).response,{type:1});
  assert.deepEqual((await request({type:1,application_id:undefined})).response,{type:1});
  assert.equal((await request({...slash("register"),application_id:undefined})).status,401);
  assert.equal((await request({type:1},{changed:true})).status,401);
  assert.equal((await request({type:1},{age:300})).status,401);
  assert.equal((await request({type:1,application_id:user.id})).status,401);
  assert.equal(calls.length,0);
});

test("staff, guild, channel and invitation limits apply to commands and components",async()=>{
  for (const i of [slash("session"),slash("release"),{...button("rx3.add.Mage"),guild_id:user.id},
      {...slash("register"),member:{user,roles:[]}}, {...modal("bug"),channel_id:env.INBOX_CHANNEL_ID},
      {...modal("support"),member:undefined}]) {
    assert.equal((await request(i)).response.data.flags,64);
  }
  assert.equal(calls.length,0);
});

test("role buttons are explicit, reversible, personal and restricted to inert labels",async()=>{
  const panel=(await request(slash("register"))).response;
  const buttons=panel.data.components[0].components;
  assert.equal(panel.data.flags,64);
  assert.equal(buttons.length,4);
  for (const b of buttons) {
    const name=b.custom_id.split(".")[2];
    const role=env[name.toUpperCase()+"_ROLE_ID"];
    const action=await request(button(b.custom_id));
    assert.deepEqual(action.response,{type:5,data:{flags:64}});
    assert(calls.at(-2).path.endsWith("/members/"+user.id+"/roles/"+role));
    assert.equal(calls.at(-2).method,"PUT");
    assert.equal(calls.at(-1).auth,undefined);
    await request(button("rx3.remove."+name));
    assert.equal(calls.at(-2).method,"DELETE");
  }
  calls.length=0;
  rolePermissions="8";
  await request(button("rx3.add.Mage"));
  await request(button("rx3.add.Staff"));
  assert(!calls.some(c=>["PUT","DELETE"].includes(c.method)));
});

test("bug and support forms lead to the private staff inbox, with a private receipt", async()=>{
  for(const kind of ["bug","support"]){
    const form=(await request(slash(kind))).response;
    assert.equal(form.type,9);
    assert.equal(form.data.components[0].type,18);
    await request(modal(kind));
    assert(calls.at(-1).json.content.includes("Reference #"));
  }
  assert.equal(posts().length,2);
  for(const post of posts()){
    assert(post.path.endsWith("/channels/"+env.INBOX_CHANNEL_ID+"/messages"));
    assert(post.json.content.includes(user.id));
    assert(!post.json.content.includes("@everyone"));
    assert.deepEqual(post.json.allowed_mentions.parse,[]);
    assert(post.json.enforce_nonce);
  }
});

test("reports fail closed on a shared inbox, cross-server target or action limit",async()=>{
  getChannel=id=>({...channel(id),permission_overwrites:channel(env.TEST_CHANNEL_ID).permission_overwrites});
  await request(modal("bug"));
  getChannel=id=>({...channel(id),guild_id:user.id});
  await request(modal("bug"));
  getChannel=channel;
  await request(modal("support"),{env:{ACTIONS:{limit:async()=>({success:false})}}});
  assert.equal(posts().length,0);
  assert(calls.at(-1).json.content.includes("wait"));
});

test("staff schedule a future test and post release notes only to the test channel",async()=>{
  const start=new Date(Date.now()+7200000).toISOString().slice(0,16)+"Z";
  await request({...staff,...slash("session",{start})});
  await request({...staff,...slash("release",{version:"4.5.0",notes:"Test @everyone"})});
  assert.equal(posts().length,2);
  const [session,release]=posts();
  assert.equal(session.json.poll.answers.length,3);
  assert.match(session.json.content,/<t:[0-9]+:F>/);
  assert.match(session.json.content,/15 minutes/);
  assert.match(release.json.content,/4\.5\.0/);
  assert(!release.json.content.includes("@everyone"));
  for(const post of posts())assert(post.path.endsWith("/channels/"+env.TEST_CHANNEL_ID+"/messages"));
  await request({...staff,...slash("session",{start:"2020-01-01T00:00Z"})});
  await request({...staff,...slash("release",{version:"4.5.0",notes:"https://example.invalid"})});
  assert.equal(posts().length,2);
});
