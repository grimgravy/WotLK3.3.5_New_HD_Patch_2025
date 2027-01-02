# WotLK3.3.5_New_HD_Patch_2025

![Contributions Welcome](https://img.shields.io/badge/contributions-welcome-brightgreen?style=for-the-badge)

## Description
A respectful Creatures & Mounts patch for WoW 3.3.5

The goal is to stay as close as possible to the original models of the characters, creatures and mounts from WotLK.
This patch/mod only affect characters, creatures and mounts.
No scenery or landscape (.wmo) assets have been updated.
Not everything has been HD-ified, but a good part have been.

The patch contains some raw ported model from retail client, but also a lot of custom models and textures.

## Download the ready-made patch (patch-Z.MPQ)

You do **not** need to build anything on your PC.

### Option 1: Release (recommended, no GitHub login needed)

1. Open the [**Releases** page](https://github.com/grimgravy/WotLK3.3.5_New_HD_Patch_2025/releases)
   of this repository and open the latest release.
2. Download **every** part (`patch-Z.MPQ.001`, `patch-Z.MPQ.002`, ...)
   and `SHA256SUMS.txt` into the same folder. The patch is about
   4 GB, so it is split into parts because each release file has a
   size limit.
3. Join the parts into one file. On Windows, open Command Prompt
   in that folder and run:

   ```cmd
   copy /b patch-Z.MPQ.001+patch-Z.MPQ.002 patch-Z.MPQ
   ```

   If the release has more than two parts, add them in order with
   `+` (for example `...+patch-Z.MPQ.003`).
4. Optional but recommended: check the joined file against
   `SHA256SUMS.txt`:

   ```cmd
   certutil -hashfile patch-Z.MPQ SHA256
   ```

   The hash must match the `patch-Z.MPQ` line in `SHA256SUMS.txt`.
5. Copy `patch-Z.MPQ` into the `Data` folder of your WoW 3.3.5
   client, delete the client's `Cache` folder and start the game.

### Option 2: Actions artifact (fallback)

If there is no release yet, GitHub also builds `patch-Z.MPQ` with
GitHub Actions:

1. Sign in to GitHub (a free account is enough — GitHub only lets
   signed-in users download build artifacts, even from public
   repositories).
2. Open the [**Actions** tab](https://github.com/grimgravy/WotLK3.3.5_New_HD_Patch_2025/actions)
   of this repository.
3. Click the most recent **successful** (green check) run of the
   **Build patch-Z** workflow.
4. Scroll down to the **Artifacts** section at the bottom of the
   run page and click **`patch-Z.MPQ`** to download it.
   It is a big download (about 4 GB) and contains the same parts
   and `SHA256SUMS.txt` as a release.
5. Extract it, join the parts as in Option 1, copy `patch-Z.MPQ`
   into the `Data` folder, delete `Cache` and start the game.

Notes:

- Only the repository maintainer can start a new build
  (**Actions > Build patch-Z > Run workflow**). Leaving the tag
  field empty creates only an artifact; filling it with a version
  such as `v1.0.0` also publishes a release with the parts.
- Artifacts expire after a while (GitHub shows the expiry date on
  the run page). Releases do not expire, so prefer Option 1.
- Prefer to build it yourself? Clone this repository and
  double-click `build-patch-Z.bat` — it uses the bundled
  `MPQEditor.exe` (Ladik's MPQ Editor) and creates the same
  `patch-Z.MPQ`. The script verifies that the `World` folder and
  the `.dbc` files really got into the MPQ and that no source
  files (`.csv`, `.md`, `.txt`, `.bat`, `.exe`, `.ps1`) stayed
  inside it.

## Uninstall

Delete `patch-Z.MPQ` from the client's `Data` folder and delete
the client's `Cache` folder. Nothing else is changed.

If you use other letter patches (`patch-A.MPQ` ... `patch-Y.MPQ`),
keep in mind that `patch-Z.MPQ` loads last and wins over them for
the same files.

## Known issues

- The Father Winter's Helper / Winter's Little Helper preview can
  appear white in some character/collections previews, while the
  summoned helper in the world is colored. This is tracked in
  issue #7 of the upstream repository.

## DBCs files
See CSVs files to see all the modifications (please use [WDBX Editor 1.0.4](https://github.com/WowDevTools/WDBXEditor/releases/download/1.0.4/WDBX.Editor.zip))

## Client requirements
- Patched 3.3.5 client (for 4GB Ram & MPQ interface editing support)
- Blizzlike content

## Instructions for use
If you want to implement this repository on your server (presumably monetized) for your player base, please take the time to credit everyone who created it.

#### You don't have the authorization to modify/edit [Kraulspine](https://bsky.app/profile/kraulspine.bsky.social) assets or [Epsilon](https://epsilonwow.net) assets without proper authorization.

As for the intellectual property of Bl'zzard and M'crosoft, there's obviously no moral problem with completely disregarding it and rendering it obsolete. The day a capitalist structure actually cares about its workforce and artists, pigs will fly.
On a legal level, however, rofl.

## Credits and SO
- [Finsternis](https://www.wowmodding.net/profile/1049-finsternis/)
- [Morfium](https://github.com/Morfium-G)
- [Atraxian](https://www.wowmodding.net/profile/12181-atraxian/)
- A lot of Ogres & other models by [Kraulspine](https://bsky.app/profile/kraulspine.bsky.social)
- A lot of mounts by [TomKek](https://www.youtube.com/@Tomkektv)
- Onyxia & Nefarian by Dragonmash's [Epsilon team](https://epsilonwow.net)
- CrystalDryad & FrostNymph by Silverbabywolfz/Kass
- Necromancer by Ascension
- Hd baked textures generator script by [Maribeth/OdysseyMods](https://www.nexusmods.com/profile/OdysseyMods) + some Audia fixes
- Instigator of this repository/patch [valsan-azerty-boi](https://github.com/valsan-azerty-boi)
- All other anonymous contributors

<br />
<img src="https://staticdelivery.nexusmods.com/mods/1416/images/891/891-1780092959-308305056.jpg" width="250" alt="HD Zul'Jin custom model by valsan-azerty-boi" />
