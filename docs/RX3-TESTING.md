# Wuber 4.2.3 for WoW Forever

This unofficial RX3 test build includes the changes from the 4.2.1 and 4.2.2 branches. Start with **4.2.3**. The archived Wuber 4.2.0 code is the baseline. This build continues to use the original Wuber folder, character settings, WuberDB, and network. Drivers you contact may be real people running older builds.

## Install on Windows

1. Exit the game completely. Pause automatic updates for Wuber during the test. In the launcher, open the game folder in Explorer and locate the installation you actually launch.
2. Move any existing `_forever_\Interface\AddOns\Wuber` folder outside AddOns. Copy `_forever_\WTF\Account\<your account>\SavedVariables\Wuber.lua` and `Wuber.lua.bak`, if present, to a safe backup folder. Leave the current saved data in place.
3. Extract **Wuber-RX3-4.2.3-test.zip** into `_forever_\Interface\AddOns\`. Check for exactly one `AddOns\Wuber\Wuber.toc`. A second Wuber folder inside the first will prevent loading.
4. Restart WoW Forever. Enable **Wuber (RX3 Test)** in AddOns at character selection. Log in, run `/wuber test`, then open the rider screen with `/wuber`. The Helper app is optional.
5. Run `/dump Wuber.VERSION, Wuber.WireVersion()`. Expect `4.2.3` and `4.2.3-dev`. The development suffix prevents an update prompt on stock clients.

**Rollback.** Exit completely, move the test folder outside AddOns and restore the previous folder and both saved-data files from backup. Restoring a backup also rolls back test-session history. Restart and check the version before resuming your updater.

## First live session

Use a consenting Warlock and two helpers. Start with a small agreed fare and do the first ride with one stock client. Then swap which side runs the test build. Check the in-game trade window and each player's actual balance before recording a result.

| Check | What to verify |
| --- | --- |
| 4.2.1 · Discovery | Look for the driver before and after two quick Stop and Open cycles. Try with requests queued. Check for stale listings, duplicate refusals and unwanted whispers. Use `/wuber status` if discovery stalls. |
| 4.2.2 · Crew | After a roster change, wait for the next driver update. A former helper who has no other payment role should no longer qualify. Check the driver and current payee too. |
| 4.2.2 · Receipts | Both parties should see a genuine payment once. Test a partial payment and the balance, then a cancellation and rebooking. Do not use real gold for a failure you can check in the simulator. |
| 4.2.2 · Empty trade | On an outstanding fare, a completed trade with no detectable gold should warn both **test** clients locally. Check the balances together. Repeated automatic asks should pause for that row. Only retry manually if both sides agree the payment did not go through. |
| 4.2.3 · Destination | Compare a 3g exact landing with a 1g nearby entrance. The exact landing should lead when affordable. Look for the landing name, fallback warning and maximum price. When the displayed landing changes before a click, check the new quote and click again. |
| 4.2.3 · Fallback | If only the entrance is available, its name should appear. A declined request can retry a nearby driver within the price ceiling. Check the actual landing before accepting a summon. Test with a low balance and a free guild driver too. |

When the trade API shows zero or is unavailable, Wuber can only infer payment from the purse for **0.6 seconds** after close. An unrelated change inside that interval can still look like payment. A genuine transfer that arrives later may be left unconfirmed. **Check both balances before paying again or blocking a rider.** An unconfirmed fare can remain on the driver's manual review list. The notice and automatic retry pause are session-local. Older clients follow their own payment rules.

For an issue, record the client build, rider or driver role, Wuber versions, locale, destination, quoted cap, event order, time between actions and observed outcome. Redact names, chat, account details and saved variables. Simulated checks cannot establish live server latency, protected-button behavior, or compatibility with the rest of your UI.

## Build and reproduce

From the repository root on `release/4.2.3`, use Python 3.10+ and Lua 5.1. The packaging tool checks the test marker, validates the inherited media files and includes only the runtime files. GitHub's repository archive contains developer files and is unsuitable for direct extraction into AddOns.

```sh
python tools/rx3-test-zip.py
python -m zipfile -e Wuber-RX3-4.2.3-test.zip ../rx3-unpacked
lua5.1 tools/zip-smoke.lua ../rx3-unpacked 4.2.3
WUBER_SMOKE_DIR=../rx3-unpacked WUBER_SMOKE_VERSION=4.2.3 lua5.1 tests/run.lua --files=zipsmoke/zip_smoke_test
lua5.1 tests/run.lua --files=rx3/observations_test,rx3/uncertain_test,rx3/destinations_test
```

For the optional two-way compatibility check, point the stock path to a separate Wuber 4.2.0 checkout. The test uses both addon trees and the same simulator. Use the corresponding tag and version for older clients.

```sh
RX3_STOCK_DIR=../stock/Wuber RX3_STOCK_VERSION=4.2.0 RX3_TEST_DIR=../rx3-unpacked/Wuber lua5.1 tests/run.lua --files=rx3/mixed_test
```

The Stop/Open check builds on upstream change `59bb4f7c`. The landing and price logic adapts `5cc8c5e8` and `3a826a0c`. Credit to Anita Lift and the original contributors. See [NOTICE](../NOTICE), [LICENSE](../LICENSE) and [third-party notices](THIRD-PARTY.md). Keep this build out of the upstream publishing workflow.
