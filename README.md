# Craftsmen's Terrace

A crafting order board for WoW Forever 1.60.1 (build 71542, Interface 16001).
Version **0.9.5b** shares new orders and comments automatically over GUILD.
Upgrade all participants to B6 before sharing new orders. Check for **Guild orders** in the board header.

## Language

Use the gear tab to cycle between Automatic, English, Українська and Русский.
Run `/reload` to apply this account-wide choice. Automatic selects Russian on
ruRU, Ukrainian when UALLF is loaded on other clients, and English otherwise.
Some diagnostics and messages remain in English.

Item names follow the game client. Ukrainian mode can also use UALLF names
for known items. The index fills gradually outside combat while Shift is up
and the item-link tooltip is free. Search accepts both the original name and
the translated name. Hover a known enchant to learn its translated spell name
when UALLF provides one. Updating UALLF invalidates cached translations.
Changing the interface language does not install another game locale.

Active orders take priority over background indexing, including after login.
If a lookup fails, Terrace schedules one more check after 30 seconds.
`/cterrace ua status` reports cached names and session counts for unavailable
item data, tooltip failures and untranslated results. An untranslated result
alone does not prove the name is missing from UALLF.

## B6 diagnostics

**Pending** counts incomplete messages. Each sender can occupy eight of the
64 slots. Single-fragment messages skip this queue. The receiver allows a
burst of 48 fragments per sender and replenishes 12 per second.
**Limited** counts fragments dropped at either limit. **Invalid** records
validation or processing errors. **Expired** counts incomplete messages
discarded after 90 seconds. Use `/cterrace clearlogs` to reset counters and
`/cterrace sync` to request another sync if orders are missing.
Traffic limits and guild priority checks are separate.

## Install

Download **CraftsmensTerrace.zip** from [Releases](https://github.com/Kilaronikus/CraftsmensTerrace/releases).
Extract directly into `_forever_/Interface/AddOns/`. The ZIP includes the
`CraftsmensTerrace` folder. Skip GitHub's automatic source archives.
Restart WoW after first installation. For updates, replace the files and use `/reload`.

## History

Open the book tab **History** to browse fully closed orders. The list starts
with the last 30 days, newest first. Click the filters to cycle through
ownership, status and time range. Search by item, customer or crafter.
Scroll or use **Previous** and **Next** to move eight entries at a time.
Reopen the tab for a fresh snapshot.

One row covers the entire order. A partially delivered order with a canceled
balance appears under **Partial** and in both relevant status filters.
Select a row to see the dates, duration, quantities and advertised reward.
Use the arrows to page through crafters and any retained comments. Compact
records only keep crafter names, so **My Work** uses name matching for them.
Closure markers, active orders and samples are excluded.

**Repeat Order** opens a private draft with the original item, total quantity
and reward. Review it before creating the order or adding it to the basket.
Priority, comments and material agreements are not copied. Totals above the
editor limits require separate orders.

## Basket and templates

Choose **Add to Basket** in New Order, or open the bag tab and click
**+ Add Item**. Drafts and named templates are stored separately for each
character and guild. Local mode has its own basket. Demo orders stay out
of the basket.

**Edit** reopens the order form. Changing quantity keeps the total reward
for that row. **Save Template** stores a copy, including comments, material
terms, guild priority and merge choices. Select a template and click
**Load** to reuse it. Replacing a nonempty basket, overwriting a template,
deleting a template and clearing the basket require a second click.

**Publish All** posts the list immediately. The addon rechecks guild
permissions before posting. Compatible Open orders can merge. Templates
remain available after publication. For lists over 75 entries, the guild
button shows **Publish first 75** and keeps the rest in the basket for the
next batch. B6 delivers individual orders as its queue drains.

## Workshop

Open the hammer tab to see your **In Progress** and **Ready** work.
Click a job to inspect its card. Only accepted work in progress contributes
to the materials list. Pending claims, incomplete recipes and samples are
excluded. Ready jobs no longer consume materials in this estimate.

**Need** is your share after customer contributions. For your own craft
you cover both shares. Each job rounds up to whole crafts using the
minimum yield. Negotiable jobs assume you supply everything unless you
clear **Include negotiable materials**.

**Missing** subtracts your bags and existing personal orders for that
material (Open, In Progress or Ready) once across the whole list.
Guild priority orders and work you supply yourself do not count as incoming.
The estimate assumes your current stock and incoming supplies are available
for these jobs. It does not track inventory reservations or partially
crafted units still marked In Progress.

Select the materials, click **Order Missing**, then **Confirm**. The
quantities are checked again before posting. Requests allow partial
fulfillment, have no reward, and merge with compatible Open orders.
Unavailable items and amounts over 9999 are excluded from batch ordering.

## Notifications

Open **Settings** (the gear on the right). Preferences are saved separately
for each character. **Test Notification** previews the selected delivery
methods locally. It never posts an order.

Enable **Achievement-style banner** under Delivery for a five-second,
click-through notice. Select **My Professions** for relevant new work.
Use the two customer checkboxes for claims and ready items independently.
Ready means the crafter marked that quantity ready for pickup. Releases
use the other channels only. Banners are off by default.

Combat hides the active banner and delays new order alerts across all
delivery methods. After 1.5 seconds out of combat the addon rechecks the
latest 12 queued notices against the board and your filters. Claimed work
shows only its remaining open quantity. Closed and superseded parts are
skipped. The queue is local to this session and guild.

- **Disabled** is the default for new work. Customer updates are independent.
- **Matching Orders** watches items and direct enchants you already have
  In Progress, regardless of customer.
- **My Professions** uses your scanned professions. Open each profession
  on this character first. Select which professions to watch and optionally
  enable **Known recipes only**. A reagent used by a profession does not
  automatically count as a product of that profession.
- **Include additional quantities** reports the increase and remaining
  Open balance when a customer adds to an order.

By default, a crafter taking, releasing or marking your order ready sends
a chat message and highlights the minimap button if Orders is out of view.
Hover for the latest alert. Open Orders to clear it. Sound is opt-in and
limited to one cue per two seconds. A claim can still be provisional.

Only fresh, accepted changes sent directly by another player trigger alerts.
Reloads, duplicates, sample orders and journal repairs stay silent. Check
the board for changes made while offline.

When several new orders arrive quickly from one customer, the first
alert is immediate outside combat. Further pending orders from that
customer can share a single summary. Personal updates have priority.

## Checking the board

Click **Settings > Diagnostics** or run `/cterrace debug`. On a large board wait for
the integrity check to finish, then press Ctrl+C to copy the selected report.
The check compares active cards with a local replay and verifies journal
keys. It does not change orders or contact other players.

- **OK** means the local checks passed. A matching peer inventory describes
  one past comparison with one roster-matched player.
- **REVIEW** means the report found a discrepancy, conflict, orphan or
  preserved record needing attention. Keep a backup of SavedVariables.
  If events are missing, try `/cterrace sync` with a replica online.
- **interrupted** means the board changed during the check. Reopen Diagnostics.
  **INCOMPLETE** means the check could not finish. Preserve the save for review.

Journal and archived sizes count payload bytes only. The archive is part
of the journal. Neither figure measures Lua memory or total save file size.

## Direct enchants

For a local trial, click **Settings > Show Samples**, open **Catalog**, clear
**Known craftsmen only** and select **Enchanting [Demo]**. You can also
pick a search result ending in **[Demo]** in **New Order**. Only entries
marked **[Demo]** are simulations. Real orders still sync normally.
Sample recipes use Classic reagent counts and disappear with **Hide Samples**.
Sample orders reset on reload.

Open Enchanting to share learned recipes. Select a direct enchant in
**Catalog** or **New Order**. If two spells have the same name, choose
the suggestion with the desired spell ID. Each application requires one
cast. Materials scale with the number of applications, including partial
claims. Recipes producing scrolls or other items use ordinary item orders.

**Ready** means the enchanter is ready to meet. For soulbound gear the
owner places it in the non-traded slot of the trade window. Apply the
enchant in game, check the result, then use **Confirm Enchant** to archive
the completed quantity. The addon does not cast spells or verify trades.

## Materials

New Order keeps **Materials** visible even without a recipe. The disabled
button explains missing or incomplete data. You can still place the order.
For a scanned recipe, click **Materials** to cycle through
Negotiable (default), Customer, Crafter and Mixed. In Mixed, use the arrows
to select a reagent and adjust the customer's units per craft with − and +.

Open an **Open** or **In Progress** card to view the materials panel. It also
appears when choosing a quantity during a drag from Open to In Progress.
Each batch rounds up using minimum yield. Scroll for more than three reagents
in the compact Take Order dialog or five on the full card.
Shortages compare local bags with the crafter's share. Customers reviewing
another player's work see their own share. Negotiable and self-crafted orders
use the full batch. No extra orders are created.

Fixed terms are saved per craft. Use **Duplicate** to change them. Only
matching terms merge. Clients before 0.4.1 may show the materials as a
technical comment and cannot enforce separate merges. Update everyone
before testing supplied orders.

## Try the board

1. Left-click the minimap anvil or use `/cterrace`, then select **New Order**.
2. Select a suggestion, drag an item from your bags or enter an exact name
   the client recognizes. Choose a quantity and leave
   **Allow partial fulfillment** enabled to split the work.
3. Drag a card from **Open** to **In Progress**, choose a quantity and accept.
4. Move finished items to **Ready**. Select **Confirm Receipt** to archive them.

New Order and Edit use a progressive slider from 1 to 200. Type a quantity
up to 9999 or use +/- for single-unit adjustments. Inside a card,
the selected amount applies directly to the next action. **Cancel Order**
always cancels the full open balance after a second click. Uncached items may require
dragging an item from your bags or waiting for client data.

**Merge with existing order** adds quantity to a matching Open card and
preserves its timer. A scroll marks cards with comments. Comments support up to 120 characters. Enter adds a line and the mouse wheel scrolls longer notes. Browse comments with
the arrows in order details. Matching comments share their first timestamp
and summed quantity. Edit or Duplicate uses the selected comment.
In Progress and Ready each show one card for compatible
parts of the same order assigned to the same crafter. Partial actions use the
oldest part in that stage first. Hover to see the individual IDs and timers.
**Group by Item** optionally folds cards from different customers. Click a
group to reveal its actionable cards.

Use **Settings > Show Samples** for temporary practice orders. Local orders persist per
character in `CraftsmensTerraceDB`. Run `/cterrace debug` to inspect the client
build, saved data and guild connectivity.

Right-click the anvil for diagnostics. Drag it around the minimap to save a
new position. Use `/cterrace minimap reset` to return it to seven o'clock.

## Standalone search

Open a profession and let its recipe list load. The addon indexes visible
outputs, enchants and reagents in small batches. Clear profession filters
to expose more recipes. Open the bank to include stored items. No external
addon is required. The catalog grows as characters encounter items and is
shared across those characters for each client language.

Search labels list gathering, crafting and consuming professions in that
order, e.g. Herbalism/Alchemy or Alchemy/Leatherworking. Each profession
appears once. A +N counts additional professions beyond the first two.
Open professions to collect recipe associations.

The catalog excludes quest items and items that bind on pickup or to an
account. Items that bind on equip or use remain searchable. The filter
checks the item type, not the binding of a particular copy in your bags.
Enchantments remain available as spells. Older entries are checked at login
and hidden until item data loads. Existing orders are preserved.

Type part of a name in New Order. Exact names appear first, followed by
prefix, word and substring matches. Scroll or use Up/Down and Enter.
Hover for tooltips. Run `/cterrace catalog` for the local entry count,
observed learned recipes on this character and latest scan status.
Hidden or previously learned recipes may remain until observed again.

## Guild catalog preview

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

By default, opening a profession shares your character name and GUID, profession,
reported skill, output and ingredient IDs and quantities with your guild.
Bag contents stay local. Other users can retain and relay your last snapshot
while you are offline. Both sides need B6 for catalog exchange. The catalog never takes priority over order messages.

Unchanged scans generate no profession update. Changed professions transfer
as a complete snapshot on request, up to 46,080 bytes. Filtered lists merge
into prior results. Linked trades do not establish personal ownership.
Open each profession again after upgrading. Profiles may become stale after
a profession change. Optional and alternative reagent slots are not priced or
automatically ordered. Check scan status with `/cterrace catalog`.

## Guild orders

Officers and guild leaders can check **Guild Order** in New Order or Edit.
The checkbox stays hidden if the client cannot verify access. Check
`/cterrace debug` for the detected role. Guild cards have a gold border and
a purple flag and appear first in each column. They stay separate from
personal orders even with **Group by Item** enabled. Duplicates start personal.
This flag sets priority. Personal orders are also visible to guildmates.

Since 0.7.0 the receiver matches the live guild sender and customer GUID
against the roster. A leader or a rank allowed to speak in officer chat
qualifies. Short names must be unique. A relayed or reloaded order waits
for a matching report from its customer in this session. Without confirmation
or rank data the card remains usable in normal order, with **Guild priority
not confirmed** on hover. A roster update rechecks the rank. Priority
does not change quantities, payments, ownership or journal replay.

## Order rewards

Enter the **Total reward** for the requested quantity in gold, silver and
copper. Leave it blank for an unspecified reward. Priced cards show amounts beside the corresponding coin icons.
Select a quantity in details to preview its share.
The addon records the offer only. Players exchange coins in game themselves.

A partial claim rounds down to whole copper. The balance retains the remainder.
Editing an Open card affects only its remaining units. Additions merge at
the same price per unit. Saved 0.3.1 events still load without prices.

## Live board

The addon exchanges events directly on GUILD, even with the window closed.
No server, hub or coordinator is required. A player with a cached copy can take,
release, finish or reopen their work while the customer is offline. Only the
customer may edit, cancel open units or confirm receipt.

### Order trust

On Open cards, Your order identifies the customer locally. Verified means
a fresh direct publication or matching customer report within 90 seconds
from a sender matched to the customer GUID in the local guild roster.
An ambiguous short name or a contradictory GUID fails the sender check.
Without roster data, sync can continue without granting direct evidence.
The roster identifies the sender of a copy. B6 cannot authenticate the
original author of a relayed event or summary.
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

**Upgrade together.** Discovery sees older clients. B6 exchanges orders only
with B6 clients and rebuilds the local index from saved B4/B5 events. Each customer imports their own active 0.3.0c orders once.
Other players receive those orders when a copy becomes available. Old local
orders and samples stay private. The previous guild data is retained locally.

**Pending** holds Mark as Ready until two seconds after the local send succeeds.
The crafter may still release the claim. **Provisional** means another crafter may have claimed the same units.
Clients replay events by server time, logical counter and event ID. For 100
units, claims of 70 then 50 settle at 70 and 30 if partial work is allowed.
Check chat for adjustments and verify the balance before crafting or trading.
A late event may change even a Ready or confirmed quantity.

Events are broadcast as they happen. On login and every 60–70 seconds,
clients compare checksums of their sorted event sets and fetch missing bodies
by content key in pages of 24. A new session ID isolates changes made after
restoring a backup. For two legacy versions of one action on the same order,
both bodies survive. Only the first in server time, logical clock, ID and
checksum order affects the balance. Different orders remain separate.
Diagnostics counts affected orders. The deterministic choice may differ
from the customer's intent. Confirm the balance before crafting.
Use `/cterrace sync` for an early check. If nobody online has a copy,
the missing history must wait for a replica to return.

### Storage and traffic

**History retention (0.7.1).** Orders with any active quantity keep their
entire journal. Seven days after the last event on a fully closed order,
the customer's client can replace its events with one B6 summary. The
summary keeps the order ID, dates, customer, item or enchant, guild flag,
completed and canceled quantities, total reward and quantities per crafter.
Comments and individual actions are removed. After 90 days from the last
event only the ID and timestamp remain to block stale copies. These markers
persist and still occupy space. Checks run on load and hourly. Offline
customers and unresolved conflicts can delay compaction.

Update everyone together. B5 cannot process these records. Back up your
SavedVariables before upgrading if you need the original history.
Compaction is irreversible. Downgrading cannot restore deleted events.
Conflicting closures and certain late events are held locally for review
when detectable. Capacity limits can delay or prevent convergence.
See [B6 audit and recovery limits](B6-AUDIT.md) for details.

Diagnostics reports journal body bytes in KiB, archived orders and queued
messages. The WoW save file also contains keys, settings and other data.
Player actions take priority over history, even during multi-packet transfers.
Each client periodically advertises its journal digest and sends individual
checks for its own active orders. Targeted repairs can still include checks
for other customers. The wire protocol remains B6.

**Privacy and trust.** Each character stores a copy of the retained guild history.
New guildmates can recover that history. Relayed authorship and closure
records depend on trusted guild clients. A matching checksum is not proof of origin.
GUIDs identify customers and crafters. Only imported B2 assignments without a
GUID use names until the first action. Each client checks display priority
independently. This does not authenticate the entire journal.

For an offline test, disable **My Orders**. Post 30 Healing Potions and wait
until the crafter sees the card. Log the customer out. Take 15 and mark them
Ready. Log the customer back in while the crafter is online. Confirm receipt
and check that both boards show 15 Open.

## Guild discovery

Four seconds after login or joining a guild, the addon sends one probe on
CTerrace01. Discovery is separate from order recovery. Run `/cterrace ping` to repeat.
After ten seconds, `/cterrace users` lists versions from the last probe and
separately marks incoming requests seen in the past minute. This is a snapshot,
not a live roster. Both players should install 0.4.0a or later for the test.

The request and response carry a mode, six-digit request ID, protocol number
and addon version. B6 replies append the board protocol number. Legacy unversioned requests still get a legacy response.
Only matching versioned replies count as peers. A successful send or a self
echo alone does not confirm delivery to another player.

## Tests

Install Python and the `lupa` package, then run `python tests/board.py`.
The tests run Core.lua under Lua 5.1 with simulated WoW events and frames.
Check the actual layout, mouse input and guild delivery in the client.

## Packaging

The install folder and addon identifier are both `CraftsmensTerrace`.
Read the version and interface number from [the manifest](CraftsmensTerrace.toc).
To build an installable ZIP from a committed revision, run

```sh
git archive --format=zip --prefix=CraftsmensTerrace/ -o CraftsmensTerrace.zip HEAD -- CraftsmensTerrace.toc Core.lua README.txt
```

See [the command reference](README.txt) and [design notes and roadmap in Ukrainian](DESIGN.md).
