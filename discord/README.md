# RX3 Labs Discord bot for Wuber 4.5.0

This optional Cloudflare Worker coordinates private addon tests in one Discord
server. It has its own installation. Keep this directory outside WoW. The addon
runs independently. The bot cannot see game chat, find drivers, send booking
requests, issue invites, handle payments or control the game.

The example has blank settings. No bot account, token or live server is included.

## Commands

Use these inside the designated testing text channel.

| Command | Who | Action |
| --- | --- | --- |
| `/wuber register` | Invited testers or staff | Open a private panel. Add Tester to register. Choose Warlock, Mage or Rider labels separately. Reopen the panel to remove roles. |
| `/wuber bug` | Invited testers or staff | Submit a bug description and reproduction steps to the private staff inbox. |
| `/wuber support` | Invited testers or staff | Submit a support request to that inbox. Staff follow up manually. |
| `/wuber session` | Staff | Post a future test time in each reader’s local time with a native Discord RSVP poll. |
| `/wuber release` | Staff | Post a version and plain-text instructions in the test channel. Files stay under staff control. |

For a session, enter a future UTC start such as `2027-01-02T02:30Z` within
31 days, plus an optional duration from 5 to 120 minutes. The default is 15.
The card posts immediately. Polls use whole hours, rounded up to the next
hour from posting, so close the poll manually if necessary. No calendar event
or reminder is created. For a release, enter a version such as `4.5.0` and
short testing notes. Neither command pings members or uploads a ZIP.

## Prepare Discord

1. In the [Discord Developer Portal](https://discord.com/developers/applications),
   create a dedicated application and bot. Choose a guild installation with the
   `bot` and `applications.commands` scopes. Disable public installation if desired.
   Install it in the RX3 Labs server. No privileged gateway intents are needed.
2. Give the bot **Manage Roles**. In the two channels below, give it View
   Channel and Send Messages. Add Send Polls in the testing channel. Keep
   Administrator off. Put the bot role below staff and all other important
   roles and above only the four opt-in labels.
3. Create four ordinary label roles with every guild permission off and no
   channel overrides. Use Tester, Warlock, Mage and Rider. Create a separate
   invitation role assigned by staff and a staff role. A self-service label
   must never grant invitation, moderation or private-channel access.
4. Create two regular private text channels. In each, explicitly deny View
   Channel for @everyone. Use the role overrides in the table. Avoid any
   other View Channel grants. This includes inherited category grants and
   individual exceptions. Members with Administrator can still see channels.

| Text channel | Explicit View Channel grants | Additional permissions |
| --- | --- | --- |
| Private testing | Staff, invitation role and bot | Staff and invited testers need Use Application Commands. The bot needs Send Messages and Send Polls. |
| Staff inbox | Staff and bot | The bot needs Send Messages. Leave invitation and tester labels out. |

The Worker rechecks both destination IDs and their channel permissions before
posting. If the inbox is shared or either target has unexpected grants, posting
fails closed. Never mirror these channels into WoW or a public chat.

## Configure and deploy

Use Node.js 24 and Wrangler 4. Run commands from this directory. The Worker
uses the built-in Web Crypto API and Discord REST. There are no runtime
packages to install. Run the offline tests and preview command first.

```sh
node --test bot.test.mjs
node register.mjs
```

1. Copy `wrangler.example.json` to `wrangler.jsonc` and fill every blank in
   `vars`. Keep it strict JSON, with quoted IDs, no comments or trailing
   commas. Use a unique Worker name. Change the limiter namespace to a
   unique numeric string if another Worker uses `44501`.
2. Find `APPLICATION_ID` and `PUBLIC_KEY` under General Information. Enable
   Discord Developer Mode to copy the server ID into `GUILD_ID`, both
   channel IDs, and seven distinct role IDs. `BOT_ROLE_ID` is the installed
   bot's managed role. `INVITED_ROLE_ID` is the role granted by staff.
   Keep `BOT_TOKEN` out of all configuration files and ZIPs.
3. Sign in to Cloudflare and deploy. The last command prompts for the token
   generated on the Bot page. It is a secret separate from the public key.

```sh
npx wrangler@4 login
npx wrangler@4 deploy
npx wrangler@4 secret put BOT_TOKEN
```

4. In the Developer Portal, set the **Interactions Endpoint URL** to the
   deployed HTTPS Worker URL followed by `/interactions`. Save and let
   Discord complete its signed verification. A browser GET should return 405.
5. In a temporary local shell, provide the same `BOT_TOKEN` only to the
   registration script. For example, in Bash or WSL, the hidden prompt below
   avoids putting the token in command history. This creates or updates
   only this application's guild-scoped `/wuber` command. Run again if the
   command structure changes.

```bash
(
  read -r -s -p 'Discord bot token ' BOT_TOKEN
  echo
  export BOT_TOKEN
  node register.mjs --apply
)
```

6. Restrict `/wuber` in Server Settings → Integrations to the private
   test channel and authorized roles. Assign the invitation role manually.
   Test role registration and removal, one dummy bug and support form,
   an RSVP poll and a sample release with consenting staff before admitting
   testers. Confirm reports stay in the staff inbox and unauthorized users
   cannot post. No live Discord or Cloudflare deployment was tested here.

## Privacy and operations

The bot verifies Discord signatures and recent timestamps. A per-user
Cloudflare limiter covers role changes, form submissions and announcements.
Responses to the person taking an action are private. Discord retains role
assignments, messages, the submitter's Discord ID in the staff report, and
poll votes. Members can see role labels and people with test channel access
can see votes. The Worker has no application database. Keep player names,
private chats, tokens, passwords and personal details out of the forms.
Set a staff retention schedule and remove reports and roles when appropriate.

If a receipt fails to arrive, check the destination before repeating the
action. Confirm channel overrides, bot hierarchy, IDs and the secret. If a
token is exposed, reset it in Discord and replace the Worker secret. To stop
the integration, disable or remove the guild installation and delete the
Worker. Existing Discord posts and label roles require separate cleanup.

## References

- [Discord interaction verification](https://docs.discord.com/developers/interactions/overview)
- [Discord guild commands](https://docs.discord.com/developers/interactions/application-commands)
- [Discord role management](https://docs.discord.com/developers/resources/guild)
- [Discord polls](https://docs.discord.com/developers/resources/poll)
- [Cloudflare secrets](https://developers.cloudflare.com/workers/configuration/secrets/)
- [Cloudflare rate limits](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/)

This code is distributed under GPL-3.0-only. See the included LICENSE in this
directory.
