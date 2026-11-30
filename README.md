# SimpleThreat

A tiny **World of Warcraft: Forever** addon that shows your threat on enemy nameplates.

| Number | Circle |
|---|---|
| ![Number style: the green 100 under the Vicious Gray Bear's health bar is your threat %](docs/screenshot-number.webp) | ![Circle style: the green circle right of the Saltwater Crocolisk's health bar means the mob is on you](docs/screenshot-circle.webp) |

Each enemy you're in combat with gets a marker under the bottom-right corner of its health bar: either a number, your threat as a percentage of what it takes to pull the mob, or just a colored circle. The color says where you stand:

| Color | Meaning |
|---|---|
| Green | The mob is on you. |
| Yellow | At risk: you're about to pull it, or you're tanking it but someone is close to taking it. |
| Red | The mob is on someone else. |

The marker disappears when you're not on the mob's threat list, so out of combat nothing shows.

### Settings

Type `/st`, or open **Options → AddOns → SimpleThreat**:

| Setting | Choices | Default |
|---|---|---|
| Style | Number, Circle | Number |
| Position | Top left, Top right, Bottom left, Bottom right (corner of the health bar) | Bottom right |
| Horizontal offset | −50 to 50 pixels; negative moves left | 0 |
| Vertical offset | −50 to 50 pixels; negative moves down | 0 |

### Forever's hidden threat values

WoW: Forever sometimes hides threat from addons, for example in combat or in instances. An addon can still display the hidden number and color the marker, but can't compare the value, so it can't tell "at risk" apart from the other states. While threat is hidden, the color is only **green** (you're tanking) or **red** (you're not), never yellow.

If you want the yellow warning there too, Blizzard's own nameplates can show it: **Options → Nameplates → Threat Display → Health Bar Color**. It works alongside SimpleThreat.

## Install

The addon is for the **WoW: Forever** client (interface `16001`). Its folder must end up as `Interface/AddOns/SimpleThreat` inside the `_forever_` game folder:

| OS | AddOns folder |
|---|---|
| macOS | `/Applications/World of Warcraft/_forever_/Interface/AddOns` |
| Windows | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns` |

### Option 1: download a release (players)

1. Open the [latest release](https://github.com/danielgospodinow/simple-threat/releases/latest) and download `SimpleThreat-<version>.zip`.
2. Unzip it into your AddOns folder, so you end up with `AddOns/SimpleThreat/SimpleThreat.toc`.
3. Restart the game completely. The game only finds new addons at startup; `/reload` isn't enough the first time.

**To update:** delete the old `SimpleThreat` folder, unzip the new release, and `/reload`.

### Option 2: symlink a clone (developers)

This links the AddOns folder to a git clone, so your edits show up in-game after a `/reload`.

macOS, from the clone's folder:
```bash
ln -s "$PWD/SimpleThreat" "/Applications/World of Warcraft/_forever_/Interface/AddOns/SimpleThreat"
```

Windows, in a Command Prompt run as administrator, from the clone's folder:
```bat
mklink /D "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\SimpleThreat" "%CD%\SimpleThreat"
```

Then restart the game completely.

## Releasing

Every change under `SimpleThreat/` must raise `VERSION` (`MAJOR.MINOR.PATCH`); CI fails the pull request otherwise. When it reaches `main`, the release workflow builds `SimpleThreat-<version>.zip` and publishes it as a GitHub release.
