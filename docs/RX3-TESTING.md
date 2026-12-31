# Wuber 4.2.6 for WoW Forever

Use **Wuber-RX3-4.2.6-test.zip** for the cumulative test build. It keeps WuberDB and the existing network. Drivers are real players, including players on older builds. Choose **Practice** if you are just looking around.

## Try a pickup without spending anyone's shards

1. On first setup, choose your phone size, colours, map pins and driver chat options. On the last screen choose **Practice** and **Try sample pickup**. You can also enter `/wuber practice`. The sample uses a fictional ride and sends no booking, whisper or invite. Passive addon discovery can still run as usual.
2. To check a real listing, select a destination and click **Summon me**. Read the driver, landing and fare on **Ready for pickup?**. The first click sends no ride request or buyer whisper. Choose **Cancel** or **Practice instead**. Waiting 30 seconds, closing the phone or entering combat also clears a live review.
3. **Confirm pickup is live.** It asks one driver who may use a Soul Shard immediately. Confirm only when you are ready. There is no automatic switch to another driver on refusal. A changed offer requires review again. A seller in chat gets the displayed whisper. A raid request joins the named leader's summon queue. A repeat booking opens the driver's card again.
4. A real request can be acted on before you cancel. Wuber cannot stop a manual summon, intercept other addons or take back an earlier request. It does not pay or reimburse anybody.

## Install on Windows

1. Exit the game completely. Pause automatic updates for Wuber during the test. In the launcher, open the game folder in Explorer and locate the installation you actually launch.
2. Move any existing `_forever_\Interface\AddOns\Wuber` folder outside AddOns. Copy `_forever_\WTF\Account\<your account>\SavedVariables\Wuber.lua` and `Wuber.lua.bak`, if present, to a safe backup folder. Leave the current saved data in place.
3. Extract **Wuber-RX3-4.2.6-test.zip** into `_forever_\Interface\AddOns\`. Check for exactly one `AddOns\Wuber\Wuber.toc`. A second Wuber folder inside the first will prevent loading.
4. Restart WoW Forever. Enable **Wuber (RX3 Test)** at character selection. Log in and wait for a quiet moment. The setup card shows the version. No slash command or separate Helper is required. Existing size and theme settings are preserved. Fresh installs start at 80% or smaller if the screen requires it.
5. To replay, use **Settings → Help → Set up Wuber** or `/wuber setup`. If popup suppression is enabled, open setup yourself. This build advertises `4.2.6-dev` to other clients to avoid announcing a public release.

**Rollback.** Exit completely, move the test folder outside AddOns and restore the previous folder and both saved-data files from backup. Restoring a backup also rolls back test-session history. Restart and check the version before resuming your updater.

## First live session

Use a consenting Warlock and two helpers. Start with a small agreed fare and do the first ride with one stock client. Then swap which side runs the test build. Check the in-game trade window and each player's actual balance before recording a result.

| Check | What to verify |
| --- | --- |
| 4.2.1 · Discovery | Look for the driver before and after two quick Stop and Open cycles. Try with requests queued. Check for stale listings, duplicate refusals and unwanted whispers. Use `/wuber status` if discovery stalls. |
| 4.2.2 · Crew | After a roster change, wait for the next driver update. A former helper who has no other payment role should no longer qualify. Check the driver and current payee too. |
| 4.2.2 · Receipts | Both parties should see a genuine payment once. Test a partial payment and the balance, then a cancellation and rebooking. Do not use real gold for a failure you can check in the simulator. |
| 4.2.2 · Empty trade | On an outstanding fare, a completed trade with no detectable gold should warn both **test** clients locally. Check the balances together. Repeated automatic asks should pause for that row. Only retry manually if both sides agree the payment did not go through. |
| 4.2.3 · Destination | Compare a 3g exact landing with a 1g nearby entrance. The exact landing should lead when affordable. Check the landing name and price ceiling, then the exact confirmed price. When the displayed landing changes before a click, check the new quote and click again. |
| 4.2.4 · Ranking | Inspect the sort explanation and compare ordinary and former founder accounts with equivalent offers. Names and former perks should give no special placement. |
| 4.2.5 · Quiet | Public driver adverts and replies to public chat start off. Check that Wuber bookings still reach an open driver. Try hidden, small and normal map pins. |
| 4.2.6 · Setup | Confirm size changes are immediate, try a different colour, skip and reopen setup. Log back in and check that it remembers your preferences. |
| 4.2.6 · Pickup | Test the sample first. Cancel a direct request, a destination request, a seller whisper and a raid request at review. Check with a consenting driver that they received nothing. Then confirm one agreed pickup. A refusal should leave other drivers alone. |
| 4.2.6 · History | Compare the fare with the trade and the receipt. Check that estimates and unconfirmed payments are clearly marked. Review the [privacy notes](RX3-PRIVACY.md). |

When the trade API shows zero or is unavailable, Wuber can only infer payment from the purse for **0.6 seconds** after close. An unrelated change inside that interval can still look like payment. A genuine transfer that arrives later may be left unconfirmed. **Check both balances before paying again or blocking a rider.** An unconfirmed fare can remain on the driver's manual review list. The notice and automatic retry pause are session-local. Older clients follow their own payment rules.

For an issue, record the client build, rider or driver role, Wuber versions, locale, destination, quoted cap, event order, time between actions and observed outcome. Redact names, chat, account details and saved variables. Simulated checks cannot establish live server latency, protected-button behavior, or compatibility with the rest of your UI.

## Build and reproduce

From the repository root on `release/4.2.6`, use Python 3.10+ and Lua 5.1. The packaging tool checks the test marker, validates the inherited media files and includes only the runtime files. GitHub's repository archive contains developer files and is unsuitable for direct extraction into AddOns.

```sh
python tools/rx3-test-zip.py
python -m zipfile -e Wuber-RX3-4.2.6-test.zip ../rx3-unpacked
lua5.1 tools/zip-smoke.lua ../rx3-unpacked 4.2.6
WUBER_SMOKE_DIR=../rx3-unpacked WUBER_SMOKE_VERSION=4.2.6 lua5.1 tests/run.lua --files=zipsmoke/zip_smoke_test
lua5.1 tests/run.lua --files=rx3/observations_test,rx3/uncertain_test,rx3/destinations_test,rx3/fair_test,rx3/quiet_test,rx3/privacy_test
lua5.1 tests/run.lua --files=rx3/welcome_test,rx3/welcome_layout_test,rx3/pickup_test,rx3/extra_pickups_test
```

For the optional two-way compatibility check, point the stock path to a separate RX3 4.2.3 checkout. The test uses both addon trees and the same simulator. Use the corresponding tag and version for older clients.

```sh
RX3_STOCK_DIR=../stock/Wuber RX3_STOCK_VERSION=4.2.3 RX3_TEST_DIR=../rx3-unpacked/Wuber lua5.1 tests/run.lua --files=rx3/mixed_test
```

The Stop/Open check builds on upstream change `59bb4f7c`. The landing and price logic adapts `5cc8c5e8` and `3a826a0c`. Credit to Anita Lift and the original contributors. See [NOTICE](../NOTICE), [LICENSE](../LICENSE) and [third-party notices](THIRD-PARTY.md). Keep this build out of the upstream publishing workflow.
