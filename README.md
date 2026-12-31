# Wuber RX3 · 4.4.0 RC1

**Local release candidate for WoW Forever (Interface 16001).** This is a free,
independent RX3 Labs fork of Wuber by Anita Lift. The testing freeze covers
4.3.x. This branch has the 4.4 candidate for review. It has not been published
to addon hosts or endorsed by Blizzard.

Use it to find a landing, rehearse a pickup or coordinate with someone already in
your party. The public directory, cross-addon bookings and gameplay automation
are absent from this build. If you need to find a stranger to summon you, this
candidate cannot do that.

## Get started

1. Exit WoW completely. Back up your old addon and its saved variables. Move
   the previous Wuber folder outside the AddOns directory.
2. Install only [Wuber](Wuber) in the Forever client's `Interface/AddOns`
   folder. You should see `Interface/AddOns/Wuber/Wuber.toc`. Restart the game.
3. Type `/wuber practice` for a fictional pickup, or `/wuber` for the planner.

The [player guide](Wuber/RX3-GUIDE.txt) covers controls, private plans, data
retention and rollback. The interface includes English and translated core
controls for nine other client locales. Some instructions remain in English.

## What you can do

- Search 138 places, compare travel estimates and see a compact map preview.
  The minimap launcher starts hidden. Use Studio to enable it.
- Run the six-step animated practice pickup with decline, timeout, pausing,
  reduced motion and a sample payment.
- Use a Warlock checklist or check Mage food and water counts. Keep both
  helpers present for a summon. The addon never invites, casts or trades.
- Use Party with a member of an existing, same-server group. Select each other
  and privately read out a plan code and a reply. No public listings, automatic
  messaging, whispers or partner data in the new journal.
- Save favourite places, choose a theme, customise colours and import a version
  1 RX3 theme code. Up to 12 old appearance profiles migrate into numbered slots.
- Keep an optional journal of up to 25 self-reported trips. See income and
  spending totals, copy a local export, or erase notes.

## Candidate checks

From the repository root with Python 3 and Lua 5.1 installed, run

```sh
python3 tools/rx3_local.py --zip Wuber-RX3-4.4.0-RC1.zip
```

Omit `--zip` to check only. The build rejects unlisted files and runs the
local simulator tests before packaging. Use a fresh output name. See the
[release review](docs/RX3-4.4.0.md) for the audit mapping, limits and test plan.

The earlier networked implementation is preserved in the
[4.3.0 source snapshot](https://github.com/richard-rx3/wuber/tree/14f748dda490ae875b870d2247b01dc648fee438).
Older network guides, web copy, lab tools and historical tests outside
`Wuber/` describe that code. They are excluded from the release candidate.
The current runtime is the full [Wuber folder](Wuber) and its explicit TOC.

## Credits and licence

Original Wuber by Anita Lift. Independent modifications by RX3 Labs, 31 December
2026. The Lua and XML source is distributed under [GPL-3.0-only](Wuber/LICENSE).
The included [notices](Wuber/NOTICE.txt) cover textures and Inter fonts. No
developer payment, premium code or external helper is required.
