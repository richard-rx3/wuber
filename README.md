# Wuber RX3 · 4.4.1 Private Simulation

**Open WoW Forever, type `/wuber` and click Book next to Ember.** Watch a
fictional pickup at Scarlet Monastery complete in about eight seconds. Any
class can try it solo. No party, booking codes, real drivers or gold needed.

This is a free, independent RX3 Labs fork of Wuber by Anita Lift for Interface
16001. The source is public. The ZIP is intended for private testing. The
4.3.x beta freeze remains in place. This build has no public directory,
cross-client booking, automatic invites, chat messages, trades or casting.

## Install and test

1. Exit the game. Back up your old addon and saved variables. Move the old
   Wuber folder outside AddOns so earlier files cannot remain in the new build.
2. Copy only [Wuber](Wuber) into the Forever client's `Interface/AddOns`.
   Verify `Interface/AddOns/Wuber/Wuber.toc` and restart the game.
3. Type `/wuber` for Drivers or `/wuber drivers Ratchet` to choose a different
   destination. Search all 138 places through **All places**.

| Fictional driver | Expected result |
| --- | --- |
| Ember | Accepts at 2 seconds, ready at 5, complete at 8 |
| Mist | Declines at 2 seconds |
| Cinder | Times out at 12 seconds |
| Ash | Busy, with booking unavailable |

These four cases repeat at every destination. Use **Cancel** to stop a run.
Choose **Back to drivers** to try another one. The old party handshake has
been removed. Results disappear when the window closes.

## Coordinate privately

Choose **Test together** to prepare a scenario for a private Discord channel.
Use **Select plan** and Ctrl+C, then paste it yourself. Each tester runs a
separate simulation and can share the outcome through **Select recap**.
Wuber never connects to Discord. The [private test sheet](docs/RX3-4.4.1.md)
includes a message for testers, expected results and a reporting template.

## Other tools

- Ride keeps destination search, estimates, map previews and favourites.
- Drive checks Warlock shards and Mage food or water. Stock is read-only.
- Practice keeps the six-step lesson, animated flight and sample payment.
- Trips stores up to 25 manually entered records when retention is enabled.
  Test runs never count toward the journal.
- Studio controls size, colour, motion, appearance slots and the optional
  minimap launcher. Core controls support English and nine other client
  locales. Some text remains in English.

See the [player guide](Wuber/RX3-GUIDE.txt) for commands, privacy and rollback.

## Verify and package

From the repository root, with Python 3 and Lua 5.1 available, run

```sh
python3 tools/rx3_local.py --zip Wuber-RX3-4.4.1-Private.zip
```

Use a new output path. Omit `--zip` for checks only. The script checks the
runtime file list, prohibited APIs, Lua conventions and text, then runs six
offline suites. Private in-game verification remains necessary.

Older network guides, web assets and historical tests outside `Wuber/` refer
to earlier versions. Only the allowlisted [addon folder](Wuber) ships.
The [4.4.0 review](docs/RX3-4.4.0.md) documents the previous release candidate.

## Credits and licence

Original Wuber by Anita Lift. Independent modifications by RX3 Labs,
31 December 2026. Lua and XML are distributed under [GPL-3.0-only](Wuber/LICENSE).
See the [notices](Wuber/NOTICE.txt) for textures and Inter fonts. No developer
payment or external companion is required. No Blizzard endorsement is implied.
