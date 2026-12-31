// SPDX-License-Identifier: GPL-3.0-only
import { readFile } from "node:fs/promises";
import { api, command, validate } from "./discord.mjs";

async function register() {
  if (process.argv.length === 2) {
    console.log("Preview only. No Discord changes.");
    console.log(JSON.stringify(command, null, 2));
    return;
  }
  if (process.argv.length !== 3 || process.argv[2] !== "--apply") throw new Error("Use node register.mjs [--apply]");
  const env = JSON.parse(await readFile(new URL("./wrangler.jsonc", import.meta.url), "utf8")).vars;
  validate(env);
  env.BOT_TOKEN = process.env.BOT_TOKEN;
  if (!env.BOT_TOKEN) throw new Error("Set BOT_TOKEN in the temporary shell environment.");
  const me = await api(env, "GET", "/users/@me");
  if (!me.bot || me.id !== env.APPLICATION_ID) throw new Error("Bot and application do not match.");
  const path = "/applications/" + env.APPLICATION_ID + "/guilds/" + env.GUILD_ID + "/commands";
  const created = await api(env, "POST", path, command);
  console.log("Registered /" + created.name + " in the configured guild.");
}

register().catch(error => {
  // Never print file contents, request bodies or tokens on failure.
  console.error(error instanceof SyntaxError ? "Invalid configuration. Use strict JSON." : error.message);
  process.exitCode = 1;
});
