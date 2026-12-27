Craftsmen's Terrace 0.9.5b | Forever 16001
Extract CraftsmensTerrace into _forever_/Interface/AddOns and restart WoW.
/cterrace or /craftsmen toggles the board. Esc closes it.
Gear tab: select Automatic, English, Ukrainian or Russian, then /reload.
Ukrainian item search builds gradually with optional UALLF. Native names still work.
Left-click the minimap anvil to toggle the board. Right-click for diagnostics.
Drag it around the rim. /cterrace minimap reset restores the default position.
Settings (gear tab) saves notifications per character. New work alerts start
disabled. Matching Orders watches your In Progress items and enchants.
My Professions uses your scanned professions. Open each profession first.
Customer updates default to chat and a minimap highlight. Sound is optional.
Hover for the last alert. Open Orders to clear it. Test Notification is local.
Enable Achievement-style banner in Delivery for five-second in-game alerts.
Choose My Professions for new work and toggle claims and ready items separately.
Combat pauses all order alert channels. Up to 12 pending notices are checked
again 1.5 seconds after combat. Reloading clears this queue.
Journal repairs and demo cards do not trigger alerts.
Drag the title, scroll each column with the wheel, hover to see related parts.
New Order and Edit use a progressive slider from 1 to 200. Type an exact
quantity up to 9999 or adjust it by one with +/-. Click a card with
either mouse button for its actions. One character can test both roles locally.
Allow partial fulfillment is on by default. For quantities above one, choose
how many to take, release, mark ready, send back to work or confirm. Use the
slider, +/- buttons or type a whole number before selecting an action.
Cancel Order always cancels the entire open balance after confirmation.
Dragging a card opens a separate quantity dialog with Max, Accept and Cancel.
Disable partial fulfillment for whole orders.
Each split keeps the original posting time and gets a separate ID. Release
restores a matching open balance of the same order.
Merge with existing order adds to the oldest compatible Open card. Check the
preview before submitting. Uncheck to keep a separate order. Different partial
settings or totals over 9999 keep cards separate. Comments do not block merging.
A scroll marks orders with comments. Use < and > in details to browse them.
Edit or Duplicate uses the displayed comment. Identical comments share their
first timestamp and summed quantity. Blank comments are skipped. Quantities
in the history describe the original requests, not the remaining balance.
In Progress and Ready automatically show compatible parts of one order for
one crafter on a single card. Each part keeps its ID and timestamps.
Partial actions use the oldest acceptance in In Progress or the earliest
ready time in Ready. The gold timer follows the oldest remaining part.
Group by Item folds cards from different customers. Click a group to reveal its
cards, then click or drag individual cards. Samples stay separate.
Hover over an order to check its total and the quantities in each stage.
Gathering labels identify common Classic ores, stones, herbs, hides, leather and fish.
Search lists sources before users, e.g. Herbalism/Alchemy. +N counts additional professions.
Open professions and the bank to build a persistent local catalog. Clear
profession filters to index more recipes. /cterrace catalog shows scan counts.
Open a profession with filters cleared and wait for the scan to finish.
Settings > Anonymous crafter is off by default and applies to this character.
Enable it to keep recipes and activity counts in Catalog while hiding your
directory entry and skill. Craftsmen lists public profiles only. Changing
the setting updates scanned profiles without a rescan after synchronization.
B6 still includes the character GUID. Senders can be identified. Orders stay
named. Old clients may show a dash and cached copies may retain earlier names.

Use the right-side tabs for Orders, Catalog and Craftsmen.
Choose Catalog. Pick a profession, search for an item
or use Craftsmen to browse one character's recipes. Counts show recent
Terrace activity / known crafters. Green means a recent addon message or
your own character. It cannot guarantee that someone is still online.
Details shows output per craft and bag counts / required reagents.
Click a reagent to look it up. New Order starts a public guild request.
Craftsmen with no recorded recipe are absent. Unknown makers do not block
ordering a valid item. Use Orders to return to the board.
Scanned professions and recipe IDs are automatically shared with your guild.
Order and recipe exchange requires B6 on both clients.
Quest, account-bound and bind-on-pickup items are excluded. Items that bind
on equip or use remain eligible, as do enchantments. Older orders are kept.
Type any part of a name. Scroll or use Up/Down, then Enter to select a match.
Hover to inspect items. The list shows six matches at a time.
You can also drag a bag item or enter an exact name the client can resolve.
Unknown names cannot be saved. Edit or cancel old unrecognized orders.
Drag cards to a highlighted adjacent column. Confirm receipt to finish.
My Orders filters by customer or crafter. It hides all sample cards.
Guild Order is visible to officers and guild leaders in New Order and Edit.
Gold borders and purple flags mark guild cards at the top of each column.
Guild and personal cards stay separate. Duplicates start as personal orders.
Check /cterrace debug for the detected guild role. The flag sets priority.
Comments accept 120 characters. Enter adds a line. Use the wheel to scroll.
Total reward is optional. Enter gold, silver and copper for the whole order.
Card headers show the exact amount. Open a card to preview a partial reward.
Split amounts round down. The balance retains spare copper. Pay manually.
New quantities merge only when unit prices match.
White time always starts at publication. Gold shows the current stage.
Release clears the current attempt. Taking again starts a fresh work timer.
Back to Work retains the acceptance time, including time spent in Ready.
Open orders can be edited or cancelled. Release returns an order to Open.
Confirm Receipt on Ready archives the received quantity.
Previously completed orders are archived automatically. Duplicate is available
on active cards. History shows fully closed orders, newest first.
Orders are saved by character. Settings > Show Samples adds interactive [Demo] cards.
Drag them between adjacent columns just like local orders. Demo changes reset
on /reload, and do not create saved orders.
Guild mode shares all new orders and comments, including personal orders.
Local history and samples stay private. The board updates while closed.
Upgrade everyone to B6. Stored B4/B5 events load locally. The customer imports active 0.3.0c orders.
Any client with a copy can share it while the customer is offline.
On Open cards, Your order identifies the customer locally. Verified means
a fresh direct publication or matching customer report within 90 seconds.
Witnessed means you saw the publication or a matching customer report this
session. Partial claims preserve this status. It cannot pass through a relay.
Replicated means another client reported a matching order or whole journal.
These labels cannot guarantee availability. Reloading or changing guilds
clears live evidence. The tooltip retains the last customer match time.
Unverified, Conflict and Ver. mismatch require Take Anyway, including by drag.
Version mismatch means a recent probe saw an incompatible customer client.
This advisory expires after 90 seconds. Legacy replies have no GUID, so it
uses the name only when it maps to one known author. Use /cterrace ping
to check again. A recent B6 message from that GUID takes precedence.
A conflicting customer report revokes the witness. A red Conflict can
also indicate conflicting legacy actions. Check with the customer.
No guild notes, messages of the day or guild information are modified.
Pending lasts until two seconds after sending a claim.
Provisional claims may shrink after sync. Check chat for adjustments.
Guildmates can recover the entire history, including prior comments.
Use with trusted guildmates. Only the customer
can edit, cancel or confirm receipt. The assigned crafter manages work.
Active timers use the original publication time. Completed durations stay fixed.
/cterrace debug opens the diagnostic snapshot. Ctrl+C copies it. Esc closes it.
Prefix registered uses the client check when available. Otherwise it uses
the registration result (true, Success or DuplicatePrefix).
/cterrace test replaces the local sample. Note its ID and current Loads.
Use /reload and reopen /cterrace debug. Expect the same ID, Persistence = restored,
SavedVariables = loaded and Loads increased by one. No guild is required.
One automatic guild check runs four seconds after login or joining a guild.
/cterrace ping repeats the check. Wait 10 seconds, then /cterrace users.
Replies show versions from the last check. Incoming requests from the past
minute appear separately. Self echoes do not count as other clients.
Diagnostics shows event body size in KiB, fully archived orders and queued
messages. This measures journal payloads only. Closed orders discard redundant cards. Live changes preempt repairs.
Missing events synchronize on login and every 60-70 seconds for recovery.
/cterrace sync requests an early check. Changes are sent immediately.
/cterrace clearlogs resets counters. No chat text or peer names in the report.
Run tests outside combat. A send attempt does not guarantee delivery.
Changelog 0.9.5b - Optional anonymous crafter profiles in Settings.

Changelog 0.9.5a - Hover the status light beside New Order for guild compatibility.

Changelog 0.9.5 - Classic order board. Samples and Diagnostics moved to Settings.

Changelog 0.9.4a - Diagnostics spreads catalog scans and large orders across frames.
Keep the window open until Integrity finishes. Closing it stops the scan.

Changelog 0.9.4 - Open Diagnostics and wait for Integrity, then press Ctrl+C.
Local checks compare cards with event replay. Back up SavedVariables if the
report says REVIEW. Reopen Diagnostics if an update interrupted the check.
Rapid new orders from one player can share one alert summary.

Changelog 0.9.3 - Optional achievement-style banners and combat deferral.

Changelog 0.9.1a - Refresh tooltips and highlights when board rows change.
Improve B6 roster checks, large transfers and conflicting history recovery.
Keep rejected drafts and unpublished basket rows. Fix History date labels.
Back up SavedVariables before updating. B6 remains compatible with 0.9.1.

Changelog 0.9.1 - Faster bilingual search and less idle guild polling.
Incoming orders use local client item names. /cterrace ua status reports translation misses.
Changelog 0.9.0 - English, Ukrainian and Russian UI with optional UALLF item names.
Changelog 0.8.0 - History tab. Click filters to cycle or search by name.
Scroll through pages. Select an order to inspect crafters and comments.
Repeat Order opens an editable personal draft for review or the basket.
Reopen History to refresh. Retention rules and B6 are unchanged.

Changelog 0.7.1 - B6 archival. Upgrade together. Back up before updating.
Active orders keep all events. The customer compacts fully closed orders
after 7 days without events. After 90 days only a closure marker remains.
Removal of comments and detailed events is permanent. Offline customers
can delay compaction. Checks run on login and hourly.

Changelog 0.7.0 - Receiving clients check Guild Order priority.
The roster must confirm the sender, GUID and leader or officer chat rights.
Relayed orders keep normal placement until the customer confirms them.

Changelog 0.6.0 - Basket (bag tab) and reusable templates.
Add to Basket saves a private draft. Edit keeps the total reward per row.
Save Template creates a copy. Load replaces the basket after confirmation.
Publish All posts immediately. Guild batches are limited to 75 entries.
Drafts and templates are saved per character and guild.
Changelog 0.5.1 - Workshop (hammer tab) lists your jobs and materials.
Need covers your share of In Progress jobs. Missing subtracts bags and
active incoming personal requests. Ready jobs and samples are excluded.
Negotiable jobs assume you supply everything unless unchecked.
Select rows, click Order Missing and confirm to post personal orders
with no reward and partial fulfillment. Compatible Open requests merge.
Changelog 0.5.0 - per-character alerts for new work and customer updates.
Changelog 0.4.5a - local enchant trials. Click Show Samples and open Catalog.
Clear Known craftsmen only and select Enchanting [Demo]. Orders created
from [Demo] entries reset on reload. Ordinary orders still sync.
Changelog 0.4.5 - direct enchant orders by spell ID.
Open Enchanting to scan. Choose an enchant in Catalog or New Order.
One application is one cast. Materials scale with the selected quantity.
Ready means ready to meet. Use the non-traded slot for soulbound gear.
Click Confirm Enchant only after checking the result in game.
Changelog 0.4.2 - per-sender B5 receive limits and fragment diagnostics.
Pending counts incomplete messages. Limited counts rate or queue drops.
Invalid counts processing errors. Expired counts 90-second assembly timeouts.
Use /cterrace sync to retry synchronization and /cterrace clearlogs to reset counters.
Changelog 0.4.1c - stable New Order layout with a reason when Materials is disabled.
Search now combines gathering, crafting and reagent-use labels.
Changelog 0.4.1b - Materials matches the drag dialog height. Scroll after three rows.
Changelog 0.4.1a - material estimates appear when taking or reviewing work.
Click Materials in New Order to cycle suppliers. Open and In Progress
show the selected batch and local bag shortage for your share.
Changelog 0.4.1 - reagent estimates and supply agreements.
Select a scanned recipe. Choose Customer, Crafter, Mixed or Negotiable.
Mixed adjusts customer units per craft. Shortages use local bags only.
Use Duplicate to change terms. No automatic reagent orders.
Update all participants to 0.4.1 for material-aware merging.
Changelog 0.4.0b - right-side navigation tabs.
Changelog 0.4.0a - guild recipe directory and searchable catalog preview.
Changelog 0.3.5 - compact closed orders, priority live traffic and version warnings.
Changelog 0.3.4a - session-only Witnessed status for directly observed orders.
Changelog 0.3.4 - B5 journal recovery, GUIDs and claim grace period.
Changelog 0.3.3a - distinguish your own orders from unverified copies.
Changelog 0.3.3 - per-order trust and stale order warnings.
Changelog 0.3.2f - equal coin inputs and aligned quantity controls.
Changelog 0.3.2e - compact Classic order dialog, centered money fields and text profession labels.
Changelog 0.3.2d - compact parchment letters with multiline comments.
Changelog 0.3.2c - gathering icons and a compact Classic slider capped at 200.
Changelog 0.3.2b - show reagent professions before producing professions in search.
Changelog 0.3.2a - stronger parchment, full column coverage and inline prices.
Changelog 0.3.2 - optional total reward, parchment and icon adjustments.
Changelog 0.3.1 - replicated event journal and offline fulfillment.
Changelog 0.3.0c - share orders even when Forever hides the realm name.
Changelog 0.3.0b - live guild orders, revision checks and automatic recovery.
Changelog 0.3.0a - guild discovery, version exchange and board status.
Changelog 0.2.2d - combined work cards and oldest-first partial actions.
Changelog 0.2.2c - Open order merging, item groups and per-order totals.
Changelog 0.2.2a - partial fulfillment, linked parts and quantity selection.
Changelog 0.2.1c - three columns, automatic archiving and work timers per attempt.
Changelog 0.2.1b - interactive samples and synchronized card, tooltip and detail timers.
Changelog 0.2.1a - merchant styling, drag and drop, suggestions, filters and timers.
Changelog 0.2.1 - local creation, editing, lifecycle and per-character storage.
Changelog 0.2.0a - quest-style parchment, inventory slots and opaque panels.
Changelog 0.2.0 - four-column board preview, timers and related order highlights.
Changelog 0.1.1 - prefix verification, enum results and local reload checks.
Changelog 0.1.0 - initial English diagnostics and peer discovery.
