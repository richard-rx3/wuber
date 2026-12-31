// SPDX-License-Identifier: GPL-3.0-only
export const roles = ["Tester", "Warlock", "Mage", "Rider"];
export const id = value => typeof value === "string" && /^[1-9]\d{16,19}$/.test(value);

export function validate(env) {
  const ids = ["APPLICATION_ID", "GUILD_ID", "TEST_CHANNEL_ID", "INBOX_CHANNEL_ID",
    "STAFF_ROLE_ID", "INVITED_ROLE_ID", "BOT_ROLE_ID", ...roles.map(role => role.toUpperCase()+"_ROLE_ID")];
  for (const key of ids) if (!id(env[key])) throw new Error("Check " + key);
  if (new Set(ids.map(key => env[key])).size !== ids.length) throw new Error("Discord IDs must be distinct");
  if (!/^[0-9a-f]{64}$/i.test(env.PUBLIC_KEY)) throw new Error("Check PUBLIC_KEY");
}

const sub = (name, description, options = []) => ({ type: 1, name, description, options });
export const command = {
  type: 1, name: "wuber", description: "RX3 Labs private addon testing",
  options: [
    sub("register", "Register or leave and manage your optional tester roles"),
    sub("bug", "Send a private Wuber bug report to RX3 staff"),
    sub("support", "Ask RX3 staff for private addon support"),
    sub("session", "Staff only. Schedule a private Wuber test with an RSVP poll", [
      { type: 3, name: "start", description: "UTC start such as 2027-01-02T02:30Z, within 31 days", required: true, min_length: 17, max_length: 17 },
      { type: 4, name: "minutes", description: "Duration in minutes, default 15", min_value: 5, max_value: 120 }
    ]),
    sub("release", "Staff only. Announce a private test build to invited testers", [
      { type: 3, name: "version", description: "Version such as 4.5.0", required: true, min_length: 5, max_length: 14 },
      { type: 3, name: "notes", description: "Short testing instructions without links or mentions", required: true, min_length: 1, max_length: 500 }
    ])
  ]
};

export async function api(env, method, path, body, authorize = true) {
  const headers = { "User-Agent": "DiscordBot (https://github.com/richard-rx3/wuber, 4.5.0)" };
  if (authorize) headers.Authorization = "Bot " + env.BOT_TOKEN;
  if (body) headers["Content-Type"] = "application/json";
  const resp = await fetch("https://discord.com/api/v10" + path, {
    method, headers, body: body ? JSON.stringify(body) : undefined, redirect: "error",
    signal: AbortSignal.timeout(6500)
  });
  if (!resp.ok) throw new Error("Discord returned HTTP " + resp.status);
  return resp.status === 204 ? null : resp.json();
}

