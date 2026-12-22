# Craftsmen's Terrace

A crafting order board for WoW Forever 1.60.1 (build 71542, Interface 16001).
Version **0.3.0b** shares new orders and comments automatically over GUILD.
Both players need 0.3.0b. Check for **Guild orders** in the board header.

## Install

Place `CraftsmensTerrace.toc` and `Core.lua` directly inside
`_forever_/Interface/AddOns/CraftsmensTerrace/`. If using a GitHub source
archive, rename the extracted folder to `CraftsmensTerrace` first.
Restart the client for a new installation.

## Try the board

1. Left-click the minimap anvil or use `/cterrace`, then select **New Order**.
2. Select a suggestion, drag an item from your bags or enter an exact name
   the client recognizes. Choose a quantity and leave
   **Allow partial fulfillment** enabled to split the work.
3. Drag a card from **Open** to **In Progress**, choose a quantity and accept.
4. Move finished items to **Ready**. Select **Confirm Receipt** to archive them.

New Order and Edit use a progressive slider from 1 to 500. Type a quantity
up to 9999 or use +/- for single-unit adjustments. Inside a card,
the selected amount applies directly to the next action. **Cancel Order**
always cancels the full open balance after a second click. For enchantments,
use a client-recognized name such as **Enchant Weapon - Crusader** and use
the comment to arrange materials and a meeting. Uncached items may require
dragging an item from your bags or waiting for client data.

**Merge with existing order** adds quantity to a matching Open card and
preserves its timer. A scroll marks cards with comments. Browse comments with
the arrows in order details. Matching comments share their first timestamp
and summed quantity. Edit or Duplicate uses the selected comment.
In Progress and Ready each show one card for compatible
parts of the same order assigned to the same crafter. Partial actions use the
oldest part in that stage first. Hover to see the individual IDs and timers.
**Group by Item** optionally folds cards from different customers. Click a
group to reveal its actionable cards.

Use **Show Samples** for temporary practice orders. Local orders persist per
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
Guild recipe exchange is planned for a later version.

## Guild orders

Officers and guild leaders can check **Guild Order** in New Order or Edit.
The checkbox stays hidden if the client cannot verify access. Check
`/cterrace debug` for the detected role. Guild cards have a gold border and
a purple flag and appear first in each column. They stay separate from
personal orders even with **Group by Item** enabled. Duplicates start personal.
This flag sets priority. Personal orders are also visible to guildmates.

## Live board

The board runs with its window closed. Each customer publishes changes to
their orders and processes crafter requests against the current revision.
Only that customer can edit, cancel or confirm receipt. Only the assigned
crafter can release work, mark it ready or return it to work. Concurrent
requests for the same revision cannot spend the same quantity twice.

The customer must be online to authorize changes and supply missing data.
Cached orders may be stale while the customer is offline. Clients exchange
revision lists on login and every 60–70 seconds to recover missed changes.
Use `/cterrace sync` to request an early check. No command is needed normally.
The board assumes unique character names within a single realm. The officer
flag is checked by the publishing addon. Use this build with trusted guildmates.

Storage is separate per realm, guild and character. Legacy local orders
remain saved separately. Demo cards and local history are never published.
Without guild connectivity the **Local** board is separate.

For a two-player test, disable **My Orders** and keep both players online.
Post a new Healing Potion ×30, take 15 from the other client and mark those
15 ready. Confirm receipt as the customer. Both boards should show 15 Open.

## Guild discovery

Four seconds after login or joining a guild, the addon sends one probe on
CTerrace01. Discovery is separate from order recovery. Run `/cterrace ping` to repeat.
After ten seconds, `/cterrace users` lists versions from the last probe and
separately marks incoming requests seen in the past minute. This is a snapshot,
not a live roster. Both players should install 0.3.0b for the test.

The request and response carry a mode, six-digit request ID, protocol number
and addon version. Legacy unversioned requests still get a legacy response.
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
