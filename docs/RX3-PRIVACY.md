# Wuber RX3 4.2.6 • Data and payment history

Open **Help** to read the short disclosure or run **Set up Wuber** again. Open **Trips** to inspect a ride. Hover over its row for the fare and any observed amount. If a payment looks uncertain, compare balances with the other player before trading again.

## Reading a receipt

The amount on the right is the agreed fare. The receipt describes what the rider's client saw. It does not prove what the other player received.

| Label | Meaning |
| --- | --- |
| Trade seen | The trade amount matched the change in your balance. The tooltip includes any tip seen in the trade. |
| Estimated | At least one payment relied on a balance change without a matching amount in the trade window. |
| Partial | The recorded amount is below the fare. Check with the driver before deciding what is still owed. |
| Unconfirmed | The ride ended without a payment the rider's client could establish. A late payment can update the same entry. |
| Fare only | An older record contains a fare without payment evidence. A dash means the price is unknown. |
| Gift or On the house | The ride had no fare. An observed voluntary tip can still appear in the details. |

Lifetime fare totals use the original fare records and exclude tips. A ride marked unpaid stays out of those totals. An unrelated purchase close to a trade can affect an estimate. A real payment can arrive too late for the 0.6-second balance fallback when the trade amount is unavailable. Neither player should treat the history as a reason to pay twice.

## What is kept

WoW stores **WuberDB** in the account's SavedVariables. It can contain character and driver names, server and faction information, settings, recent drivers and contacts, trip locations and dates, fares, activity totals and diagnostic events. A pending trade can include a balance snapshot to help recover after a reload. Driver data can include customer notes, fare records and a block list.

The rider history keeps up to 100 entries. Lifetime totals and other records can persist longer. The receipt adds only a status and, when detected, an amount in copper to an existing trip. No additional identity, balance history or chat transcript is needed for that receipt.

To start fresh, close the game and back up the account's Wuber.lua and Wuber.lua.bak files in SavedVariables before moving them outside the game folder. This resets settings and history across the account. It cannot remove copies already held by other players or separate apps.

## What other people may see

- In-game discovery uses addon channels, whispers and, when enabled, group and guild messages. Players can learn and remember which characters offer rides. Listings include information such as availability, location and price.
- A request or summon can reveal your character, destination, group and ride status to the people involved. Drivers and crew can exchange payment information. Public adverts and replies have their own settings. Check the separate thank-you whisper setting as well.
- Review a recap or diagnostic report before sharing it. Reports are local copies in this build. The old Helper feedback queue accepts no new submissions, and the former Pioneer claim sheet is disabled. An older installation may already have queued feedback.

## Dependencies and limits

The [addon manifest](../Wuber/Wuber.toc) declares OpenMap as optional and WuberDB as the saved variable. No desktop Helper, extra account or OpenMap installation is required. Existing Helper data can still contribute server, channel and driver information. A separate installed Helper may read saved files or contact external services independently. This addon cannot disable or audit that application.

The package includes its Lua modules, bindings, media and licensing files. See [NOTICE](../NOTICE) for fonts, artwork and other credits. This is a review of the test build's code and manifest. It does not certify external services or other software installed on a player's computer.

### Implementation references

- [Storage and totals](../Wuber/Core/Stats.lua), [saved character data](../Wuber/Core/Base.lua) and [diagnostic history](../Wuber/Core/Log.lua)
- [Rider trade handling](../Wuber/Net/Rides.lua), [Trips](../Wuber/UI/Rider/Trips.lua) and [driver trade handling](../Wuber/Drive/Trade.lua)
- [Discovery](../Wuber/Net/Discovery.lua), [guild and group sharing](../Wuber/Net/GroupRoute.lua), [Helper channel data](../Wuber/Net/HelperChannels.lua) and [reports](../Wuber/UI/Bug.lua)
