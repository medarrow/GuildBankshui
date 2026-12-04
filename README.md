# GuildBankshui

**Feng shui for your guild bank.** A [Bagshui](https://github.com/veechs/Bagshui)-style window for the **Turtle WoW guild bank** (1.12.1 client).

![GuildBankshui showing all three tabs of a raid guild's bank, sorted into Bagshui's groups](screenshots/guildbankshui.png)

<sup>Rendered from the addon's own layout code with the game's textures (see [Tools](#tools)), not captured in game.</sup>

## Features

- Items sorted into category groups laid out like Bagshui's default profile: Explosives, Bags, Openable, Junk, Food, Drink, Health, Mana, Potions/Runes, Buffs, Recipes, Trade Goods, Bind on Equip, Gear, Quest Items and more.
- Within a group: best quality first, then by name.
- One tab at a time, or every tab at once with the **All tabs** button.
- Search: items that don't match fade out.
- Free slots stack into a single **Empty** slot that shows how many are left.
- Quality borders, red tint for items your character can't use, gray for tabs you can't withdraw from.
- The bank's money, with Deposit and Withdraw buttons, and your remaining weekly withdrawals.

![Searching for "essence": the matches stay bright, everything else fades](screenshots/guildbankshui-search.png)

## Using it

| Action | Result |
| --- | --- |
| Right-click an item | Withdraw it |
| Click an item, then click a bag slot | Withdraw into that slot |
| Shift-click an item | Link it in chat, or split the stack |
| Ctrl-click an item | Preview it in the dressing room |
| Drop a bag item on the window, or right-click it in your bags | Deposit into the selected tab |
| Tab buttons (bottom left) | Show that tab; it also becomes the deposit target |
| Bank icon (top right) | Turtle's own window, for logs, tab settings and buying tabs |

On Turtle's window, the **GuildBankshui** button brings you back.

### Slash commands

```
/gbshui on | off        use this window or Turtle's
/gbshui columns <8-30>  item slots per line (default 14)
/gbshui size <24-48>    slot size (default 35)
/gbshui tab | all       show the selected tab or every tab
/gbshui reset           move the window back to the middle
```

## Installation

1. Download `GuildBankshui-<version>.zip` from the [latest release](https://github.com/medarrow/GuildBankshui/releases/latest).
2. Extract it into `World of Warcraft\Interface\AddOns\`, so the files end up in `Interface\AddOns\GuildBankshui\`.
3. Restart the game (1.12 only finds new addon folders at startup).

Bagshui doesn't need to be installed. Bag addons that deposit or withdraw through Blizzard's bag click code or `PickupContainerItem()` (Bagshui included) work with it.

## How it works

Turtle's guild bank keeps every tab's items in its `GuildBank` table and talks to the server with addon messages. GuildBankshui reads that table and sends the same `WithdrawItem`, `DepositItem` and split messages Turtle's own slots send. Turtle's window stays open but moves off screen while GuildBankshui is up, because its bag hooks and cursor only work while it's visible. It goes back in place when the bank closes.

Categories match on item type, name and tooltip text, using the same enUS strings as Bagshui's built-in categories. Other client languages fall back to fewer groups.

## Tools

The `tools` folder runs the addon outside the game:

- `tools\test.lua` runs 56 checks against a stand-in WoW API and a fake guild bank: grouping, sorting, search, withdraw, deposit, split, tab switching, and handing over to Turtle's window and back.

  ```powershell
  C:\Tools\Lua\lua50.exe tools\test.lua
  ```

- `tools\snapshot.lua` and `tools\render.py` draw the screenshots in this README. The snapshot runs the real addon code and writes where every frame lands. The renderer draws them with textures from the client's extracted MPQs and Turtle's fonts.

## Building a release

```powershell
.\build.ps1
```

This writes `dist\GuildBankshui-<version>.zip` with the addon files only (no tools or screenshots), with the version read from the `.toc` file.

## License

[MIT](LICENSE). The images in `Images\` come from Bagshui (MIT, © veechs).
