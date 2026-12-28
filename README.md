# justa Bunny Hop

A Garry's Mod bunny hop gamemode by **justa**, edited by **FiBzY**. Includes timed runs, 22 movement styles, main and bonus courses, segmented runs, replay bots, player progression, training tools, and server administration.

> [!IMPORTANT]
> **Run the server at 100 ticks per second.** Add `-tickrate 100` to your [server launch arguments](#start-the-server) and restart the server.

**Recommended server platform: Linux x86-64.** The five native modules supplied in [`lua/bin/`](lua/bin/) are **Linux 64-bit only**. Their `.dll` filenames are correct for GMod Linux modules; they are not Windows DLLs and will not load in a Windows, 32-bit, or ARM server process.

The repository includes the complete [`bhop/`](bhop/) gamemode, Linux64 modules, a `cfg/` folder, and a [MySQL server snapshot](database/justa_bhop.sql) with **7,210 saved zones across 2,537 maps**. Install the matching maps and import the database to use those zones without placing them again.

## Features

### Timer, courses, and records

- Main-course and numbered bonus timers, stage timing, stage records, PBs, WRs, and run statistics.
- Separate records for each style and course, plus segmented main/bonus runs.
- Rankings, tier-based map points, completion statistics, maps-left lists, and player profiles.
- World records, personal records, your own WR list, SSJTop and LJTop, with your placement highlighted on supported leaderboard rows.
- Recent-record menus with style/course filters and a **WRs Only** option.
- Optional auto restart when you exceed your PB or finish a run.
- Long-run protection for restart, noclip, and spectate: after the configured time threshold, confirmation uses a hold-progress panel.

### Movement styles and fixes

The active style registry loads these 22 styles:

| Group | Included styles |
| --- | --- |
| Direction restrictions | Normal, Sideways, Half-Sideways, W-Only, A-Only, Backwards, Surf Half-Sideways |
| Jumping and stamina | Scroll, EZ Scroll, Stamina, 400 Velocity |
| Gravity and speed | Low Gravity, High Gravity, Moonman, Swift, Slow, Major League Gaming |
| Special movement | Prespeed, Autostrafe, Speedrun, Energy Boost, Unreal |

- Three movement backends: Flow Default, Source Flow, and StrafesNET. The supplied configuration selects **Flow Default (`Movement.MovementType = 1`)**.
- Unreal-style directional dodging, double jumping, and weapon boosts.
- Movement fixes for prediction, steps, teleports, crouching, non-jump surfaces, and selectable CS:S/Haze landing behavior.
- Lua booster corrections for supported vertical basevelocity and gravity outputs, plus map-specific fixes.
- SurfFix integration, including the supplied native Linux64 module. Movement fixes remain dependent on the map and selected configuration.

### Checkpoints, replays, and practice

- Segmented checkpoint saving, selection, deletion, teleporting, and hold-to-freeze editing.
- Checkpoint restoration includes position, velocity, view angles, grounded/airborne state, timer/replay state, gravity/booster state, and player targetname/classname used by map filters.
- EventQueueFix integration saves and restores pending map outputs and trigger cooldowns with checkpoints when the native module is loaded.
- Replay recording and bots, main/bonus/style selection, spectator controls, pause/seeking, and playback speed controls.
- Replays save the player's configured FOV; older or default-FOV recordings use the fallback value.
- Practice noclip, saved custom noclip speed, custom spawn points, replay paths, landing markers, and landing prediction.

### Jump statistics and training

- Kawaii-based LJ statistics with distance, prestrafe, maximum speed, strafes, sync, gains/losses, settings, and bundled LJ sounds.
- Longjump, dropjump, upjump, ladderjump, weirdjump, countjump, bhopjump, and surfjump classification; leaderboard eligibility is handled separately.
- SSJ and first-jump timing feedback, with minimum qualifying thresholds for SSJTop and LJTop.
- CS:S and MMod strafe trainers, a movement gauge, key/mouse timing feedback, showkeys, offsets, nulls, and deadzone displays.
- Spectator/replay trainer support where recorded data is available; replay mouse-timing readings are estimates.

### Achievements and player customization

- Persistent achievements for meeting the developer, watching another player's replay, improving a PB, and playing with the current map's Normal main-course WR holder.
- Ranked Normal main-course completion milestones at **1, 50, 200, and 500 maps**, plus **1,000 cumulative jumps**. Existing qualifying completions are checked when a player joins.
- Server-wide achievement announcements with rarity, rainbow achievement titles, and an unlock percentage.
- Custom HUDs, themes, crosshair editor, timer and training options, weapon settings, and performance settings including fog control.
- Simplistic HUD presets can hide the timer, zone status, style, stage splits, spectator HUD and individual corners.
- VIP names, tags and colors appear in supported menus and announcements. VIP+ players can use `!paint` to save one drawing per map and load it privately.
- English, French, and Simplified Chinese language files.

### Maps, zoning, and administration

- RTV, map extensions, nominations, map requests, and readable map names in voting menus.
- Map-name matching accepts partial names, spaces, and full map names, such as `!nominate blue shade` or `!nominate bhop_blue_shade_fix`.
- In-game box and polygon zone placement. Polygon outlines support diagonal edges, more than four corners, and concave shapes; zones remain upright volumes.
- Numbered bonus/stage placement, start/end zones, reset zones, teleport pairs, blockers, boosters, gravity, and helper zones.
- Map-specific Lua fixes and `!showtargetname` diagnostics for map trigger interaction.
- Admin ranks, bans, whitelist, VIP management, record blacklists, player reports, and BASH anti-cheat integration.
- MySQL storage with schema setup/migrations; SQLite is available for local testing.
- Optional Discord WR/report integrations through Reqwest, with webhook settings stored in server data files.

Styles and modes are separate: mode `1` is the main course, mode `2` is the first bonus, and higher positive modes select further bonuses. Each course has its own style records. Segmented runs use negative mode values internally.

## Requirements

- **100 ticks per second** (`-tickrate 100` in the server launch arguments).
- A working **Linux x86-64 Garry's Mod dedicated server**, recommended to match the bundled modules. See Facepunch's [Linux dedicated-server guide](https://wiki.facepunch.com/gmod/Linux_Dedicated_Server_Hosting).
- A MySQL server and an account allowed to create and update tables in the gamemode's database. Use **MySQL 8.x** for the supplied export, which was generated by MySQL 8.4 and uses `utf8mb4_0900_ai_ci`.
- The supplied **mysqloo**, **surffix**, and **setflags** modules for the intended server setup. **eventqueuefix** supplies checkpoint event restoration; **reqwest** supplies optional Discord/HTTP features.
- Bhop maps and any content those maps require, such as mounted Counter-Strike: Source content.
- The complete `bhop/` package, including its gamemode, entities, and weapons.

The repository supplies the gamemode, configuration folder, database export, and native modules. You still need the Garry's Mod server, database service, playable maps, and required map/Workshop content. The bundled `cfg/server.cfg` is currently blank; it is a starting file, not a finished server configuration.

## Installation

### Place the files

Download and extract the repository, then copy its folders to these destinations:

| Repository path | Server destination |
| --- | --- |
| `bhop/` | `garrysmod/gamemodes/bhop/` |
| `lua/bin/` | `garrysmod/lua/bin/` |
| `cfg/` | `garrysmod/cfg/` — keep your existing `server.cfg` if you already have one |
| [`loadingscreen/load/`](loadingscreen/load/) | Optional PHP loading page for your web host. See [Loading screen](#loading-screen). |
| `database/justa_bhop.sql` | Import into MySQL as described below; it is not a gamemode Lua file |

Copy the **inner `bhop/` folder** from the downloaded repository. Do not rename or install the entire `gmod-bhop-gamemode-main` folder as the gamemode. The resulting path is:

```text
garrysmod/gamemodes/bhop/
```

Your server should have this layout:

```text
garrysmod/
├── gamemodes/
│   └── bhop/
│       ├── bhop.txt
│       ├── content/               # Bundled materials and sounds
│       ├── icon24.png
│       ├── logo.png
│       ├── entities/
│       │   ├── entities/          # Timer and other scripted entities
│       │   └── weapons/           # Gamemode weapons
│       └── gamemode/              # Gamemode Lua files
│           ├── init.lua
│           ├── cl_init.lua
│           ├── shared.lua
│           ├── sh_init.lua
│           ├── essential/
│           ├── modules/
│           ├── userinterface/
│           └── maps/              # Lua map fixes, not playable map files
├── lua/
│   └── bin/                       # Server binary modules
├── maps/                          # Playable .bsp map files
└── cfg/
    └── server.cfg
```

The important check is that `init.lua` ends up at `garrysmod/gamemodes/bhop/gamemode/init.lua`. Avoid an extra nested repository folder. Copy the whole `bhop/` folder, including its entities, weapons, and any supplied content directories, and keep their existing structure.

The descriptor is already included as `bhop/bhop.txt`. Keep it beside `bhop/gamemode/`; no descriptor needs to be created for this package.

### Loading screen

Copy [`index.php`](loadingscreen/load/index.php) and its [`backgrounds/`](loadingscreen/load/backgrounds/) folder to a PHP web host under `/load/`. The page uses its own inline CSS and JavaScript. You can leave the legacy backend and library files off the web host.

In `index.php`, replace `YOUR_SERVER_IP` and adjust the port for each server you use. The `t` parameter selects a matching entry in `$_SERVERS`. Set the existing `sv_loadingurl` line in `garrysmod/cfg/server.cfg` to your hosted URL. Garry's Mod fills in [the SteamID and map parameters](https://wiki.facepunch.com/gmod/Loading_URL).

```cfg
sv_loadingurl "https://example.com/load/index.php?t=ThisServerIdentifier&s=%s&m=%m"
```

For player names, set `STEAM_WEB_API_KEY` in the PHP server environment. Without a key the page displays `Unknown Player`. PHP's BCMath extension enables the short SteamID format. Without it the page shows the SteamID64. Set `snowEnabled` to `false` in `index.php` to turn off the snow.

### Install the binary modules

Copy all five supplied files from `lua/bin/` into `garrysmod/lua/bin/`:

| Bundled module | Purpose |
| --- | --- |
| `gmsv_mysqloo_linux64.dll` | MySQL connection and queries |
| `gmsv_surffix_linux64.dll` | Native surf movement fixes |
| `gmsv_setflags_linux64.dll` | Convar flag changes used by movement setup |
| `gmsv_eventqueuefix_linux64.dll` | Map-output scheduling and checkpoint event snapshots |
| `gmsv_reqwest_linux64.dll` | Optional HTTP requests for Discord integrations |

**All five files are Linux x86-64 ELF binaries.** Use a 64-bit GMod server process, keep their filenames unchanged, and do not rename them to `.so`. Windows, 32-bit Linux, and ARM require separate compatible builds; those builds are not included.

Stop the server before replacing modules, then restart the process. A map change does not replace an already loaded module. Native engine updates can still require updated SurfFix/EventQueueFix builds.

EventQueueFix is optional at startup: if it cannot load, the gamemode reports the failure and checkpoint event restoration is unavailable. The supplied Lua currently skips EventQueueFix on `bhop_badges2` because of a booster issue. The Lua booster fix and native EventQueueFix serve different purposes.

### Install maps and content

Put loose `.bsp` files in `garrysmod/maps/`, or install maps through your server's Workshop collection. The repository's `gamemode/maps/` directory contains Lua fixes and must stay where it is.

The complete package's `entities/` directory belongs beside `gamemode/`, as shown above. Keep its nested entity and weapon directories intact. The gamemode uses entities including `ent_timer`, `ent_restart`, `ent_booster`, and `ent_solid`. The current configuration spawns players unarmed and uses `weapon_glock` for replay bots; both are configurable.

`init.lua` adds [Workshop content item 3711874296](https://steamcommunity.com/sharedfiles/filedetails/?id=3711874296) to client downloads and references custom fonts and materials. Make sure the required assets are installed and available on the server as well.

### Animated Steam avatars

The expanded scoreboard, main menu and player profiles use a [Bhop avatar panel](bhop/gamemode/userinterface/cl_animatedavatars.lua) adapted from [William Venner's addon](https://github.com/WilliamVenner/gmod-animated-avatars). The gamemode sends the panel with the other UI files. `init.lua` requests the converter assets from [Workshop item 3626277245](https://steamcommunity.com/sharedfiles/filedetails/?id=3626277245). No separate server addon or `lua/vgui` installation is required.

Players see the standard Steam picture while the animation loads or if it is unavailable. Use `cl_animated_avatars 0` for static pictures or `cl_animated_avatars 1` to enable animations. The setting applies to open Bhop panels immediately. Run `bhop_avatar_status` in the client console with the menu open to check the converter files and your avatar's current frame.

## MySQL setup

Choose between the **included server snapshot**, which supplies the existing map zones and server data, or a **fresh database**, where the gamemode creates empty tables. Create the database and user first in either case.

### Create the database and user

Install MySQL, or use the database supplied by your game host. For a fresh database on the same machine as the game server, run this in a MySQL client as a database administrator:

```sql
-- Replace the example password before running this.
CREATE DATABASE justa_bhop
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_general_ci;

CREATE USER 'gmoduser'@'localhost'
    IDENTIFIED BY 'CHANGE_THIS_PASSWORD';

-- Permissions apply only to this gamemode database.
-- Table creation and migrations also need schema modification permissions.
GRANT ALL PRIVILEGES ON justa_bhop.* TO 'gmoduser'@'localhost';
```

For a remote database, use the game server's connecting host/IP in the MySQL account instead of `localhost`, and allow that server to reach the database port. If your host creates the database and user for you, use its supplied details and skip the SQL above.

### Set the connection details

Edit the existing `local database` table near the top of `bhop/gamemode/essential/sv_database.lua`:

```lua
-- Replace these values with your database connection details.
local database = {
    ip = "127.0.0.1",
    port = 3306,
    username = "gmoduser",
    password = "CHANGE_THIS_PASSWORD",
    schema = "justa_bhop"
}
```

`schema` is the database name, not an individual table name. Set your own database host and credentials; the bundled connection settings are not a hosted database service. Keep credentials in this server-only file and out of shared configuration.

### Import the included server setup

[`database/justa_bhop.sql`](database/justa_bhop.sql) is the full server export supplied on **December 5, 2026**, not an empty schema. Its 23 tables include:

| Included data | Tables/examples |
| --- | --- |
| 7,210 saved zones across 2,537 map names | `bhop_zones`, including bonus/stage identifiers and polygon points |
| Map tiers, options, and play counts | `bhop_map`, `bhop_mapplays` |
| Player times, stage times, replay metadata, and run IDs | `bhop_times`, `bhop_stagetimes`, `bhop_replays`, `bhop_runid_counter` |
| Player settings, playtime, and achievements | `bhop_settings`, `bhop_playtime`, and achievement tables |
| LJTop and SSJTop records | `ljtop_records`, `ssjtop_records` |
| Administration and other server history | Admin/VIP/whitelist entries, bans, record blacklist, reports, requests, notifications, and `jac_log` |

Import into an **empty MySQL database before starting the gamemode for the first time**. The dump creates and populates its tables; it is not a merge script for an existing installation. Back up any existing database first. The exported server used MySQL 8.4, and the file uses MySQL 8's [`utf8mb4_0900_ai_ci` collation](https://dev.mysql.com/doc/refman/8.0/en/charset-unicode-sets.html), so use a compatible MySQL 8.x server.

```bash
# Run from the extracted repository on the database host or a machine with the MySQL client.
# Create the empty justa_bhop database and user first, using the SQL above.
# Replace the host, user, or database name if your setup differs. --password prompts securely.
mysql --host=127.0.0.1 --user=gmoduser --password --default-character-set=utf8mb4 justa_bhop < database/justa_bhop.sql
```

Alternatively, select the empty database in phpMyAdmin and import `database/justa_bhop.sql`. The dump does not create a database or select one for you. Check that the import completes before starting GMod; it should restore 7,210 rows in `bhop_zones`.

The supplied snapshot includes the original server's admin, VIP, whitelist, and moderation entries. Review those for your own server and set your owner SteamID before opening it to players.

Install the maps with the **same names** as the saved zones. The SQL file does not include `.bsp` files or Workshop content. It also contains only replay metadata: the matching recordings under `garrysmod/data/bhop/replays/` are separate files and are **not included** in this package. Importing the SQL alone does not restore playable recordings for the old WRs.

### Fresh setup and startup checks

For a fresh server with no imported data, skip the import and start the gamemode after configuring the connection. `essential/sv_database.lua` creates its tables automatically, including `bhop_times`, `bhop_stagetimes`, `bhop_zones`, `bhop_replays`, and the admin/settings tables. This starts with empty records and zones.

For an imported setup, start the server after the import finishes. The gamemode loads the saved data and runs its normal schema checks/migrations.

Look for these messages in the server console:

```text
Connected successfully to database.
Database tables are ready.
```

Check for any subsequent schema or query errors as well. Automatic table creation does not supply the snapshot's existing records or zones; those come from the import. Back up an existing database before upgrading; creating missing tables is not a replacement for every possible legacy schema migration.

### SQLite for local testing

For an empty local/LAN setup, `SQL.UseSQLite = true` near the top of `bhop/gamemode/essential/sv_database.lua` selects GMod's local `garrysmod/sv.db` and does not require MySQLOO. Restart after changing the setting. The supplied server dump is MySQL SQL and is not directly importable into SQLite; use MySQL for the preconfigured server setup.

## Server configuration

The Lua paths below are relative to `bhop/gamemode/`.

Most gameplay settings are in `essential/sh_config.lua`: movement type, air acceleration, gravity, jump height, player/replay models, spawn weapon, zone settings, and community links.

`Movement.MovementType` selects Flow Default (`1`), Source Flow (`2`), or StrafesNET movement (`3`). The current configuration selects `1`. The gamemode applies movement cvars at startup and performs air acceleration in Lua, so configure its movement settings here.

Other useful files:

| File | Purpose |
| --- | --- |
| `essential/sv_database.lua` | MySQL connection and schema |
| `essential/timer/styles/` | Individual style definitions |
| `modules/admin/sv_admin.lua` | Owner SteamIDs and server admin logic |
| `modules/sv_mapvote.lua` | Voting and map rotation logic |
| `modules/bash/sv_config.lua` | Anti-cheat settings |
| `modules/sv_achievements.lua` | Achievement definitions and developer SteamID |
| `modules/sv_boosterfix.lua` | Lua booster correction logic |
| `modules/movementfixes/` | Prediction, landing, step, and teleport fixes |
| `essential/lang/` | English, French, and Simplified Chinese text |

`Core.RestartMessageTime` controls how many minutes a run must last before restart/noclip/spectate confirmation is required. `Core.PlayerWeapon` controls the player's spawn weapon; `Core.DefaultBotWeapon` controls replay bots.

Discord features read server-only files from `garrysmod/data/`: `bhop_wr_webhook.txt`, `bhop_wr_webhook_offstyles.txt`, `bhop_reports_webhook.txt`, and optionally `bhop_steam_api_key.txt` for Steam avatars. BASH has its own `bash2_discord_webhook.txt`. These local service settings are not bundled.

### Set the server owner

Replace the existing `Admin.Owners` assignment near the top of `modules/admin/sv_admin.lua` with your own SteamID:

```lua
-- Replace the example with your SteamID, using STEAM_0:X:Y format.
Admin.Owners = {
    ["STEAM_0:1:12345678"] = true
}
```

Restart the server and reconnect to receive owner access. This gamemode has its own rank system; changing only an external admin addon's rank does not configure `Admin.Owners`.

### Start the server

In your hosting panel, select `bhop` and set the **tickrate to 100**. If the panel has no tickrate field, add `-tickrate 100` to the startup arguments. This option goes on the command line and won't take effect in `server.cfg`.

If you launch the server yourself, use these arguments and replace `bhop_yourmap` with an installed map name without the `.bsp` extension.

```text
-tickrate 100 +gamemode bhop +map bhop_yourmap +maxplayers 16
```

Keep your hostname, network, and server settings in `garrysmod/cfg/server.cfg`. The supplied file is blank, so fill it in for a new server or retain your existing configured file.

## First map setup

If you imported the supplied database, zones load automatically for matching installed map names; check them in-game before replacing them. For a new map or fresh database, connect as an owner and open the zone editor with `!zones` in chat. Create and save the main start and end zones, then add matching bonus or stage zones where the map needs them. Copying a BSP alone does not configure its timer course.

The editor offers box and polygon placement. In Polygon mode, add corners around the perimeter, use Backspace to undo a point, and finish the outline with right-click or option 2. Polygon zones can have diagonal sides and more than four corners; crossing edges are rejected. Set the height separately when using live height placement.

Use `!settier 1` to assign the current map a tier, choosing the appropriate value from `0` to `9`, or `kz`. Tier 0 and KZ award no map points. Use `!admin` for the admin menu.

Before opening the server to players, complete a run and confirm that the timer starts and finishes, the record appears in `!wr`, and the replay is available. Change maps and return to confirm that saved zones and records load correctly.

## Basic controls

| Key or chat command | Action |
| --- | --- |
| `F1` / `!menu` | Main menu and options |
| `F2` / `!spec` | Spectator controls |
| `F3` / `!wr` | Map records |
| `!r` | Restart the run |
| `!styles` | Style and mode selection |
| `!seg` / `!cp` | Segmented mode / checkpoints |
| `!autorestart` | Restart-after-PB / restart-after-finish options |
| `!replay` | Replay menu |
| `!top` | Player leaderboard |
| `!recent` | Recent records, style/course filters, and WRs Only |
| `!ssj` / `!ssjtop` | SSJ settings / SSJ leaderboard |
| `!lj` / `!ljsettings` / `!ljtop` | LJ stats, settings, and leaderboard |
| `!trainer` / `!gauge` | Strafe trainer options / movement gauge |
| `!hit` | Landing-prediction display |
| `!crosshair` | Crosshair controls |
| `!nominate` / `rtv` | Nominate a map / vote to change maps |
| `!zones` / `!settier` | Zone editor / tier management (admin access required) |
| `!showtargetname` | Map targetname diagnostics |
| `!help` | Command list |

## Backups and troubleshooting

Back up the MySQL database **and** `garrysmod/data/`. Replay frames are stored under `garrysmod/data/bhop/replays/`, while replay metadata is in MySQL. Custom spawn points are stored in `garrysmod/data/setspawnmaplist.txt`. SQLite users must also back up `garrysmod/sv.db`.

| Problem | Check |
| --- | --- |
| Gamemode does not appear or load | Check `bhop/bhop.txt`, the `bhop/gamemode/init.lua` path, and the selected gamemode. |
| `Module not found` or native module load error | Copy the supplied files to `garrysmod/lua/bin/` and confirm the server process is Linux x86-64. Also check the module's runtime libraries and engine compatibility. |
| EventQueueFix cannot load | Check its exact console error and module version; checkpoint map-output restoration is unavailable until it loads. |
| SQL import reports an unknown `utf8mb4_0900_ai_ci` collation | Use a compatible MySQL 8.x server for the supplied export. |
| SQL import reports existing tables or duplicate entries | Import into an empty database before the first gamemode startup; the snapshot is not an incremental merge. |
| MySQL never connects | Check the connection table, database name, password, account host, database service, and network access. |
| Table creation or migration fails | Check the database user's permissions and the exact SQL error in the server console. |
| Timer does not start | Check database startup, imported/saved start and end zones, the exact map name, and the supporting zone entities. |
| Missing weapon, models, materials, or fonts | Install the accompanying content and any content required by the map. |
| Admin commands deny access | Check your SteamID in `Admin.Owners`, then restart and reconnect. |
| Replays disappear after moving servers | Restore both the database and the replay files from the same backup. |

https://github.com/FiBzYY/gmod-bhop-friction-fix
