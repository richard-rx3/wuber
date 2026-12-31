// SPDX-License-Identifier: GPL-3.0-only
// Discord interactions for private test coordination. No gateway or game integration.
import { api, id, roles, validate } from "./discord.mjs";

const bytes = s => Uint8Array.from(s.match(/../g), hex => parseInt(hex, 16));
const payload = content => ({ content, allowed_mentions: { parse: [] } });
const reply = (content, components = []) => Response.json({ type: 4, data: { ...payload(content), flags: 64, components } });
const error = status => new Response(null, {status});

async function verified(req, env) {
  const stamp = req.headers.get("X-Signature-Timestamp");
  const sig = req.headers.get("X-Signature-Ed25519");
  if (!/^\d{10}$/.test(stamp) || Math.abs(Date.now()/1000 - Number(stamp)) > 180 ||
      !/^[a-f0-9]{128}$/i.test(sig)) return null;
  const raw = new Uint8Array(await req.arrayBuffer());
  if (raw.length > 131072) return null;
  const prefix = new TextEncoder().encode(stamp);
  const message = new Uint8Array(prefix.length + raw.length);
  message.set(prefix);
  message.set(raw, prefix.length);
  const key = await crypto.subtle.importKey("raw", bytes(env.PUBLIC_KEY), "Ed25519", false, ["verify"]);
  if (!(await crypto.subtle.verify("Ed25519", key, bytes(sig), message))) return null;
  return JSON.parse(new TextDecoder().decode(raw));
}

function rolePanel(env, member) {
  const buttons = roles.map(role => {
    const has = member.roles.includes(env[role.toUpperCase()+"_ROLE_ID"]);
    return {
      type: 2, style: has ? 2 : 1, label: (has ? "Remove " : "Add ") + role,
      custom_id: "rx3." + (has ? "remove." : "add.") + role
    };
  });
  return reply("Add Tester to register. The other labels are optional. Server members can see roles. " +
    "Remove each label to leave. Run /wuber register again to refresh.", [{type: 1, components: buttons}]);
}

async function setRole(env, user, button) {
  const match = /^rx3\.(add|remove)\.(Tester|Warlock|Mage|Rider)$/.exec(button);
  if (!match) return "Open /wuber register again.";
  const [, action, name] = match;
  const role = env[name.toUpperCase()+"_ROLE_ID"];
  const guild = "/guilds/" + env.GUILD_ID;
  const actual = await api(env, "GET", guild + "/roles/" + role);
  if (actual.id !== role || actual.managed !== false || actual.permissions !== "0") {
    return "Staff must configure this label as an unmanaged role with zero guild permissions.";
  }
  await api(env, action === "add" ? "PUT" : "DELETE", guild + "/members/" + user + "/roles/" + role);
  return name + (action === "add" ? " added." : " removed.") + " Run /wuber register to refresh.";
}

function form(kind) {
  const field = (custom_id, label, style, max_length, placeholder) => ({
    type: 18, label, component: {type: 4, style, custom_id, required: true, min_length: 1, max_length, placeholder}
  });
  return Response.json({ type: 9, data: {
    custom_id: "rx3." + kind, title: kind === "bug" ? "Wuber bug report" : "Wuber support",
    components: [
      field("summary", "Summary for staff", 1, 100, "Include the Wuber build and a short description"),
      field("details", "Details shared with staff and your Discord ID", 2, 1200,
        kind === "bug" ? "Steps, expected result and actual result. Omit player names, passwords and tokens." :
          "What do you need help with? Omit player names, passwords and tokens.")
    ]
  }});
}

function clean(value, max) {
  if (typeof value !== "string" || value.length > max) return "";
  return value.replace(/[\u0000-\u0009\u000b-\u001f\u007f\u202a-\u202e\u2066-\u2069]/g, " ")
    .replaceAll("`", "'").replaceAll("@", "＠").trim();
}

// Check the target on each post. Reject shared, public and cross-server channels.
async function post(env, interaction, inbox, body) {
  const channel = inbox ? env.INBOX_CHANNEL_ID : env.TEST_CHANNEL_ID;
  const path = "/channels/" + channel;
  const info = await api(env,"GET",path);
  const view = 1024n;
  const acl = info.permission_overwrites || [];
  const allowed = [env.STAFF_ROLE_ID, env.BOT_ROLE_ID];
  if (!inbox) allowed.push(env.INVITED_ROLE_ID);
  if (info.id !== channel || info.guild_id !== env.GUILD_ID || info.type !== 0 ||
      !acl.some(p => p.type === 0 && p.id === env.GUILD_ID && (BigInt(p.deny) & view)) ||
      !acl.some(p => p.type === 0 && p.id === env.STAFF_ROLE_ID && (BigInt(p.allow) & view)) ||
      (!inbox && !acl.some(p => p.type === 0 && p.id === env.INVITED_ROLE_ID && (BigInt(p.allow) & view))) ||
      acl.some(p => (BigInt(p.allow) & view) && !(p.type === 0 ? allowed.includes(p.id) : p.id === env.APPLICATION_ID))) {
    throw new Error("Check channel privacy.");
  }
  return api(env, "POST", path + "/messages", { ...body, nonce: interaction.id, enforce_nonce: true });
}

async function submit(env, i, user) {
  const kind = i.data.custom_id === "rx3.bug" ? "Bug" : "Support";
  const fields = i.data.components.map(row => row.component);
  const read = (key, max) => clean(fields.find(v => v?.custom_id === key)?.value, max);
  const summary = read("summary", 100);
  const details = read("details", 1200);
  if (!summary || !details) return "Please reopen the form and complete both fields.";
  const ref = i.id.slice(-8);
  await post(env, i, true, payload("**Wuber " + kind + " · #" + ref + "**\nDiscord user " + user +
    "\n```\n" + summary + "\n\n" + details + "\n```"));
  return "Sent to the private staff inbox. Reference #" + ref + ".";
}

async function announce(env, i, sub) {
  const options = Object.fromEntries(sub.options.map(o => [o.name, o.value]));
  if (sub.name === "session") {
    const start = Date.parse(options.start);
    const diff = start - Date.now();
    const minutes = options.minutes ?? 15;
    if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}Z$/.test(options.start) || !Number.isFinite(start) ||
        new Date(start).toISOString().slice(0,16)+"Z" !== options.start || diff <= 0 || diff > 31*86400000 ||
        !Number.isInteger(minutes) || minutes < 5 || minutes > 120) {
      return "Use a future UTC start within 31 days, e.g. 2027-01-02T02:30Z, and 5 to 120 minutes.";
    }
    const seconds = start / 1000;
    const body = payload("**RX3 Labs · Wuber private test**\n<t:" + seconds + ":F> to <t:" +
      (seconds + minutes * 60) + ":t> · " + minutes + " minutes · <t:" + seconds +
      ":R>\nVote below. Test channel members can see votes. Use /wuber bug for feedback.");
    body.poll = {
      question: {text: "Can you attend this private test?"},
      answers: ["Yes", "Maybe", "No"].map(text => ({poll_media: {text}})),
      duration: Math.ceil(diff / 3600000), allow_multiselect: false, layout_type: 1
    };
    await post(env, i, false, body);
    return "Posted the test time and RSVP poll in this channel.";
  }
  const notes = clean(options.notes, 500);
  if (!/^\d{1,4}\.\d{1,4}\.\d{1,4}$/.test(options.version) || !notes || /https?:|discord\.gg|www\./i.test(notes)) {
    return "Use a numeric version such as 4.5.0 and short plain-text notes.";
  }
  await post(env, i, false, payload("**Wuber RX3 " + options.version +
    " · Private test build**\n```\n" + notes + "\n```\nKeep the test build in the private group. Use /wuber bug or /wuber support."));
  return "Posted the private build notice. No files were uploaded.";
}

// Acknowledge immediately. Run Discord calls after the interaction response.
async function finish(env, i, job) {
  let message;
  try {
    const result = await env.ACTIONS.limit({key: i.member.user.id});
    message = result.success ? await job() : "Please wait a minute before trying again.";
  } catch {
    message = "Unable to confirm the action. Check your roles or contact staff before retrying.";
  }
  try {
    const hook = "/webhooks/" + env.APPLICATION_ID + "/" + encodeURIComponent(i.token) + "/messages/@original";
    await api(env, "PATCH", hook, payload(message), false);
  } catch {
    // The action might have succeeded. Do not replay it or log private request data.
    console.warn("Discord could not display the private receipt.");
  }
}

export default {
  async fetch(req, env, ctx) {
    if (new URL(req.url).pathname !== "/interactions") return error(404);
    if (req.method !== "POST") return error(405);
    try { validate(env); } catch { return error(503); }
    const i = await verified(req, env).catch(() => null);
    if (!i || (i.application_id !== env.APPLICATION_ID &&
        !(i.type === 1 && i.application_id === undefined))) return error(401);
    if (i.type === 1) return Response.json({ type: 1 });
    const user = i.member?.user?.id;
    const staff = i.member?.roles?.includes(env.STAFF_ROLE_ID);
    if (!id(user) || !id(i.id) || !i.token || i.member.user.bot || i.guild_id !== env.GUILD_ID ||
        i.channel_id !== env.TEST_CHANNEL_ID || !(staff || i.member.roles?.includes(env.INVITED_ROLE_ID))) {
      return reply("Only invited testers and staff can use this app in the private test channel.");
    }
    if (!env.BOT_TOKEN || !env.ACTIONS) return reply("Staff must finish configuring the app.");
    let job;
    const sub = i.data?.options?.[0];
    if (i.type === 2 && i.data.name === "wuber" && sub?.type === 1) {
      if (sub.name === "register") return rolePanel(env, i.member);
      if (["bug","support"].includes(sub.name)) return form(sub.name);
      if (["session","release"].includes(sub.name)) {
        if (!staff) return reply("Only RX3 staff can post announcements.");
        job = () => announce(env, i, sub);
      }
    } else if (i.type === 3 && i.data.component_type === 2) {
      job = () => setRole(env, user, i.data.custom_id);
    } else if (i.type === 5 && ["rx3.bug","rx3.support"].includes(i.data.custom_id)) {
      job = () => submit(env, i, user);
    }
    if (!job) return reply("Please start again with /wuber.");
    ctx.waitUntil(finish(env, i, job));
    return Response.json({ type: 5, data: { flags: 64 } });
  }
};
