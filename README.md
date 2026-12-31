# Wuber RX3 · 4.5.3 private test

An independent RX3 Labs fork of Wuber by Anita Lift for WoW Forever, Interface
16001. The first private round is for **US Normal (PvE)** testers.
The source is public. Distribution to addon hosts is on hold while Blizzard
feedback is pending. No approval or official affiliation is implied.

## Pick a mode

| WoW command | What you see | Who receives a message |
| --- | --- | --- |
| `/wuber` | Classic phone with Ride, Trips, Drive and Eats | Nobody |
| `/wuber quiet` | Local notices, Do Not Disturb, repeat filter and ignore list | Nobody |
| `/wuber practice` | Six-step pickup lesson, starting at Choose a landing | Nobody |
| `/wuber pickup` | Choose Kharanos or Ironforge and rehearse a pickup | Nobody |
| `/wuber flight` | 24-second Ironforge flight with a six-second replay option | Nobody |
| `/wuber private SM` | Optional matching of new offers whispered to you for Scarlet Monastery | Only the selected sender if you request a pickup |
| `/wuber live SM` | Optional matching of recent posts in built-in English Services | Only the selected sender if you request a pickup |

Both real modes start **off**. You must enable the view each time. Live
sessions expire when closed or when you switch tabs. No background chat
posting, channel joining, addon relay, party check or exchanged codes.
A recent post does not confirm availability. One click attempts a whisper.
The driver decides whether to accept. Actual invitations, summons, trades and
payments use the player's own game controls.

## What's new in 4.5.3

The [4.2.6 handset](https://github.com/richard-rx3/wuber/tree/57d02453a82a6d6af1638c4162bf5f656d989512/Wuber)
returns with the original icon sheets, status strip, four destination tiles,
gold **Summon me** button and bottom navigation. Choose a destination and
tap **Summon me** for an eight-second local ride. **See all drivers** adds
decline, timeout and busy scenarios. The fold button opens a local preview.
Live testing still requires explicit opt-in. No paid ranking, automatic
invites, public advertising or automatic replies.

Both the short ride and the longer lesson show the drake, helpers and portal
inside the handset. Ironforge and Kharanos each have their own flight.
Other routes use a diagram. Live mode never animates a real driver's location.
Studio controls scale and motion. **Reset look** restores Classic.

**Quiet mode** starts on and mutes new-match notices. **Do not disturb**,
**Busy** and **Away** clear and pause the driver inbox. **Offline** ends
Live. **Ignore** hides a player in Wuber for this session. **Filter repeats**
is off by default. It can hide duplicate English summon ads in supported
public channels locally for 45 seconds. It stays on when the phone closes
until switched off or the UI reloads. All other WoW chat remains independent.

Both Request and Draft start a five-second pause across drivers and a
30-second pause for the selected driver. Closing or changing routes does
not reset these timers. Incoming duplicates share one row.

In the opt-in driver inbox, **Accept** opens an editable reply. Escape leaves
the request open. **Replied** means the client reported the expected outgoing
whisper for that request. It establishes neither delivery nor a booking.

## Try a private request

1. Exit the game. Back up the previous addon and saved variables. Move the
   old Wuber folder outside AddOns. Install only [Wuber](Wuber). Verify
   `Interface/AddOns/Wuber/Wuber.toc` in the Forever client and restart.
2. Two consenting testers each run `/wuber private SM` and click **Enable live
   for this view**. The driver selects **On duty / Inbox**.
3. The driver manually whispers **Summons to SM, whisper me** to the rider.
   No public chat, party, Discord or gold is required.
4. The rider checks the sender and clicks **Request** once. Verify delivery in
   WoW chat. Where one-click chat fails, wait for the cooldown and use **Draft**,
   review the text and press Enter.
5. The driver clicks **Accept**, then Escape. Check that the request is still
   available. Click **Accept** again and send the unchanged reply with Enter.
   Verify both chat windows and the driver's **Replied** label. Both players
   click **Stop live**. Skip all invites and trades for this test.

See the [player guide](Wuber/RX3-GUIDE.txt) and [private test plan](docs/RX3-4.5.3.md).
The simulator and its copyable plans and recaps remain available independently.

## Discord community bot

The [separate Discord project](discord/README.md) handles voluntary tester roles,
session RSVP polls, private bug and support reports, and staff release notices.
It needs its own Discord application, private channel and role configuration,
Cloudflare Worker deployment and secret. It never reads WoW, matches riders
or controls bookings. Keep it out of the game folder.

## Rebuild the packages

Use Python 3 and Lua 5.1 for the addon and Python 3 and Node.js 24 for the bot.
Run at the repository root with unused output names. Omit `--zip` for tests only.

```sh
python3 tools/rx3_local.py --zip Wuber-RX3-4.5.3-Private.zip
python3 tools/rx3_bot.py --zip RX3-Labs-Discord-Bot-4.5.0.zip
```

The addon ships only the explicitly checked runtime paths. Historical web
assets, network documentation and legacy tests outside the addon are excluded.
The Discord archive contains only reviewed source, tests, setup instructions,
licence and a blank example configuration.

## Credits

Original Wuber by Anita Lift. Independent modifications by RX3 Labs, 31 December
2026. Source under [GPL-3.0-only](Wuber/LICENSE). See [notices](Wuber/NOTICE.txt)
for texture and font licences. No paid tiers, preferred characters, external
companion application or Discord membership required.
