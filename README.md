# Craftsmen's Terrace

A crafting order board for WoW Forever 1.60.1 (build 71542, Interface 16001).
Version **0.2.2a** supports local orders with partial fulfillment. Guild
messages currently carry connectivity probes only.

## Install

Place `CraftsmensTerrace.toc` and `Core.lua` directly inside
`_forever_/Interface/AddOns/CraftsmensTerrace/`. If using a GitHub source
archive, rename the extracted folder to `CraftsmensTerrace` first.
Restart the client for a new installation.

## Try the board

1. Open `/cterrace` and select **New Order**.
2. Enter a name or drag an item from your bags. Choose a quantity and leave
   **Allow partial fulfillment** enabled to split the work.
3. Drag a card from **Open** to **In Progress**, choose a quantity and accept.
4. Move finished items to **Ready**. Select **Confirm Receipt** to archive them.

Use **Show Samples** for temporary practice orders. Local orders persist per
character in `CraftsmensTerraceDB`. Run `/cterrace debug` to inspect the client
build, saved data and guild connectivity.

## Packaging

The install folder and addon identifier are both `CraftsmensTerrace`.
Read the version and interface number from [the manifest](CraftsmensTerrace.toc).
To build an installable ZIP from a committed revision, run

```sh
git archive --format=zip --prefix=CraftsmensTerrace/ -o CraftsmensTerrace.zip HEAD -- CraftsmensTerrace.toc Core.lua README.txt
```

See [the command reference](README.txt) and [design notes and roadmap in Ukrainian](DESIGN.md).
