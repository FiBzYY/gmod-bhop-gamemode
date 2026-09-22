# justa Bunny Hop

A Garry's Mod bunny hop gamemode by **justa**, edited by **FiBzY**. Includes timed runs, multiple movement styles, main and bonus courses, records, replay bots, and server administration.

## Features

- Main-course and bonus timers with personal bests, world records, and run statistics.
- Styles including Normal, Sideways, Half-Sideways, W-Only, A-Only, Scroll, Backwards, and gravity variants.
- Segmented runs with checkpoints, plus stage timing and stage records.
- Recorded runs and replay bots with spectator controls.
- Player rankings, map points, tiers, and leaderboards.
- SSJ and long-jump statistics and leaderboards, strafe training, and movement HUDs.
- Map voting, RTV, nominations, and map-specific Lua fixes.
- In-game zone editing, admin ranks, bans, whitelist, and record blacklist controls.
- Player settings, HUD themes, VIP features, and BASH anti-cheat integration.
- MySQL storage for records, zones, ranks, settings, and other server data.

Styles and modes are separate: mode `1` is the main course, mode `2` is the first bonus, and higher positive modes select further bonuses. Each course has its own style records. Segmented runs use negative mode values internally.

## Requirements

- A working Garry's Mod dedicated server.
- A MySQL server and an account allowed to create and update tables in the gamemode's database.
- The server binary modules **mysqloo**, **surffix**, and **setflags**, built for your server's operating system and architecture.
- Bhop maps and any content those maps require, such as mounted Counter-Strike: Source content.
- The complete `bhop/` package, including its gamemode, entities, and weapons.

Install the complete package so the timer entities and weapons are available alongside the gamemode Lua. Native modules, a MySQL server, and playable maps must also be installed separately.

## Installation

### Place the files

Download and extract the repository, then copy the complete `bhop/` folder into your server's `garrysmod/gamemodes/` directory:

```text
garrysmod/gamemodes/bhop/
```

If the GitHub ZIP extracts as `gmod-bhop-gamemode-main`, rename that extracted folder to `bhop` before installing it.

Your server should have this layout:

```text
garrysmod/
├── gamemodes/
│   └── bhop/
│       ├── bhop.txt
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

### Add the gamemode descriptor

If your package does not already provide it, create `garrysmod/gamemodes/bhop/bhop.txt` with:

```text
// Save this beside the gamemode folder, not inside it.
"bhop"
{
    "base"      "base"
    "title"     "Bunny Hop"
    "category"  "other"
    "maps"      "^bhop_"
    "menusystem" "1"
}
```

The folder and descriptor must both use the name `bhop`. See Facepunch's [gamemode structure documentation](https://wiki.facepunch.com/gmod/Gamemode_Creation).

### Install the binary modules

Download [MySQLOO](https://github.com/FredyH/MySQLOO/releases) for your server's operating system and architecture, then put its module file in `garrysmod/lua/bin/`. Create that directory if necessary. Follow the [MySQLOO installation instructions](https://github.com/FredyH/MySQLOO#install-instructions) for the selected release.

Install compatible `surffix` and `setflags` modules in the same directory. These are required by `init.lua`; MySQLOO is required by `essential/sv_database.lua`. Keep the modules' original filenames and match the architecture of the running server process, not just the operating system. Obtain the matching builds from your gamemode package or module provider; they are not bundled here.

Restart the server after installing native modules.

### Install maps and content

Put loose `.bsp` files in `garrysmod/maps/`, or install maps through your server's Workshop collection. The repository's `gamemode/maps/` directory contains Lua fixes and must stay where it is.

The complete package's `entities/` directory belongs beside `gamemode/`, as shown above. Keep its nested entity and weapon directories intact. The gamemode uses entities including `ent_timer`, `ent_restart`, `ent_booster`, and `ent_solid`, with `weapon_glock` configured as the default spawn weapon.

`init.lua` adds [Workshop content item 3711874296](https://steamcommunity.com/sharedfiles/filedetails/?id=3711874296) to client downloads and references custom fonts and materials. Make sure the required assets are installed and available on the server as well.

## MySQL setup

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

Edit the existing `local database` table near the top of `essential/sv_database.lua`:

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

`schema` is the database name, not an individual table name. Replace the repository's example connection values; they are not a hosted database service. Keep credentials in this server-only file and out of shared configuration or published commits.

### Let the gamemode create its tables

Start the server after configuring the connection. For a fresh installation, `essential/sv_database.lua` creates its tables automatically, including `bhop_times`, `bhop_stagetimes`, `bhop_zones`, `bhop_replays`, and the admin/settings tables. No separate SQL import is required for an empty server.

Look for these messages in the server console:

```text
Connected successfully to database.
Database tables are ready.
```

Check for any subsequent schema or query errors as well. Automatic table creation does not supply existing records or map zones. Back up an existing database before upgrading; creating missing tables is not a replacement for every possible legacy schema migration.

## Server configuration

The Lua paths below are relative to `bhop/gamemode/`.

Most gameplay settings are in `essential/sh_config.lua`: movement type, air acceleration, gravity, jump height, player/replay models, spawn weapon, zone settings, and community links.

`Core.MovementType` selects Flow Default (`1`), Source Flow (`2`), or the experimental StrafesNET movement (`3`). The current configuration selects `3`. The gamemode applies movement cvars at startup and performs air acceleration in Lua, so configure its movement settings here.

Other useful files:

| File | Purpose |
| --- | --- |
| `essential/sv_database.lua` | MySQL connection and schema |
| `essential/timer/styles/` | Individual style definitions |
| `modules/admin/sv_admin.lua` | Owner SteamIDs and server admin logic |
| `modules/sv_mapvote.lua` | Voting and map rotation logic |
| `modules/bash/sv_config.lua` | Anti-cheat settings |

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

Set the gamemode to `bhop` in your hosting panel, or add the following arguments to your normal dedicated-server launch command:

```text
// Replace bhop_yourmap with an installed map name, without .bsp.
+gamemode bhop +map bhop_yourmap +maxplayers 16
```

Keep your usual hostname, network, and server settings in `garrysmod/cfg/server.cfg`.

## First map setup

After connecting as an owner, open the zone editor with `!zones` in chat. Create and save the main start and end zones, then add matching bonus or stage zones where the map needs them. Zones are stored in MySQL; copying a BSP alone does not configure its timer course.

Use `!settier 1` to assign the current map a tier, choosing the appropriate value from `1` to `9`, or `kz` for no map points. Use `!admin` for the admin menu.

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
| `!replay` | Replay menu |
| `!top` | Player leaderboard |
| `!ssj` / `!ljtop` | SSJ settings / long-jump leaderboard |
| `!nominate` / `rtv` | Nominate a map / vote to change maps |
| `!help` | Command list |

## Backups and troubleshooting

Back up the MySQL database **and** `garrysmod/data/`. Replay frames are stored under `garrysmod/data/bhop/replays/`, while replay metadata is in MySQL. Custom spawn points are stored in `garrysmod/data/setspawnmaplist.txt`.

| Problem | Check |
| --- | --- |
| Gamemode does not appear or load | Check `bhop/bhop.txt`, the `bhop/gamemode/init.lua` path, and the selected gamemode. |
| `Module not found` or native module load error | Install the named module under `garrysmod/lua/bin/` and check server OS/architecture compatibility. |
| MySQL never connects | Check the connection table, database name, password, account host, database service, and network access. |
| Table creation or migration fails | Check the database user's permissions and the exact SQL error in the server console. |
| Timer does not start | Check database startup, saved start/end zones, and the supporting zone entity definitions. |
| Missing weapon, models, materials, or fonts | Install the accompanying content and any content required by the map. |
| Admin commands deny access | Check your SteamID in `Admin.Owners`, then restart and reconnect. |
| Replays disappear after moving servers | Restore both the database and the replay files from the same backup. |
