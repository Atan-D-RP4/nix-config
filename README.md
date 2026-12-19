# NixOS + Home Manager

`nix/` is the self-contained flake root for the `nixos-x550jx` laptop (ASUS
X550JX). The single-flake layout is designed to share distinct NixOS and Home
Manager baselines across hosts and users. Its checked-in baseline does not read
from `../prog`, `../core`, or the wider dotfiles repository. On an impure
evaluation, it additionally imports `/home/<user>/.config/nix/home.nix` when
that optional per-user file exists; see
[Optional impure per-user override](#optional-impure-per-user-override).

The target feature baseline is Nix-native: system services, the desktop stack,
DNS, performance tuning, and the everyday shell / terminal / editor / dev
environment are all described by this tree. Personal application configs are
migrated gradually (see [Baseline and migration status](#baseline-and-migration-status)).
Cloning the whole dotfiles repo to `/etc/nixos` is supported by `bootstrap.sh`,
but only `nix/` is required to build this
configuration. The directory can be copied on its own to a NixOS machine as
long as the selected host exists in the flake and its
`hosts/<host>/hardware-configuration.nix` matches that machine.

## Layout

```
nix/
├── flake.nix
├── flake.lock                    # pins the flake inputs
├── bootstrap.sh                  # first-switch bootstrap for a /etc/nixos layout
├── migrate.sh                    # helper for the old dotfiles migration
├── configuration.nix             # shared NixOS baseline and base/system imports
├── kanata.kbd                    # shared keymap for every registered host
├── home.nix                      # shared Home Manager defaults and base/home imports
├── lib/
│   └── import-nix-files.nix       # one-level discovery of direct regular *.nix files
├── base/
│   ├── system/                    # active system config applied to every host
│   │   ├── desktop.nix            # shared desktop plumbing (not Niri/greetd)
│   │   ├── dns.nix
│   │   ├── performance.nix
│   │   └── secure-boot.nix
│   └── home/                      # active Home Manager config applied to every user
│       ├── desktop.nix            # shared desktop tools (not DMS)
│       ├── dev.nix
│       ├── dotfiles.nix
│       ├── editors.nix
│       ├── shell.nix
│       └── terminals.nix
├── hosts/
│   └── nixos-x550jx/
│       ├── hardware-configuration.nix
│       └── system/
│           ├── configuration.nix   # host-only settings
│           ├── mkcert-rootCA.pem
│           └── zellij-web.nix
├── modules/
│   ├── system/niri-session.nix   # reusable Niri session + DMS greeter
│   ├── home/niri-dms.nix         # reusable per-user DMS shell/service
│   └── README.md                 # selected via flake desktopProfiles
└── users/
    └── atan/
        ├── system/                # NixOS account settings, auto-imported
        │   └── account.nix
        └── home/                  # shared Home Manager settings
            ├── identity.nix
            └── zellij-web.nix
```

`configuration.nix` owns the portable NixOS settings, including Kanata and
`hardware.uinput`; it auto-imports direct, regular `*.nix` files in
`base/system/`. `home.nix` owns generic Home Manager defaults (`xdg.enable`,
`home.preferXdgDirectories`, `xdg.binHome`, `EDITOR`, and `VISUAL`) and
auto-imports direct `*.nix` files in `base/home/`. Both use the shared
`lib/import-nix-files.nix` helper. Discovery is one level only: it ignores
directories, symlinks, and non-`.nix` files. Adding a file to `base/` activates
it for every host or user of that module class; add it to Git before evaluating
a Git-based flake.

`modules/` holds reusable NixOS and Home Manager definitions; placing a file
there does not activate it. The flake registry's `desktopProfiles` maps each
desktop to its system and home modules, and each registered user selects a list
of profiles. A host imports the **union** of profiles selected by its users into
NixOS. Required session packages are installed only when a user requests that
profile; once installed on a host, its greeter session is offered to **all local
users**, even users who did not select its Home Manager modules. Each user's
Home Manager configuration imports only that user's selected profile modules.
The shared desktop baseline does not unconditionally enable Niri or DMS.

The flake also auto-imports direct, regular `*.nix` files from each registered
host's `hosts/<host>/system/` and optional `.../home/` directories, and each
registered user's `users/<user>/system/` (NixOS account settings) and
`.../home/` (Home Manager settings) directories. Host-specific Home Manager
modules for one user go under `hosts/<host>/users/<user>/home/`. Discovery is
one level only; keep NixOS and Home Manager modules in their respective module
systems. The flake imports host hardware separately. `base/home/dotfiles.nix`
retains the custom directories and fonts, plus ripgrep and Python startup
settings.

Currently `atan` selects the sole desktop profile, `niri-dms`, on
`nixos-x550jx`: it pairs `modules/system/niri-session.nix` (Niri session and
DMS greeter) with `modules/home/niri-dms.nix` (DMS shell and user service).
The machine/user-owned Niri config is deliberately not migrated. No other
desktop profile, host, or user is registered; in particular, COSMIC is not
configured.

Every registered host receives `nix/kanata.kbd` by default; a host needing a
different layout can override `services.kanata.keyboards.default.config` in a
module under `hosts/<host>/system/` using Nix module priorities (for example,
`lib.mkForce`). The flake currently registers only `nixos-x550jx` and user
`atan`. Adding module files does not register a new host or user: update the
registry in `flake.nix` as well. Account settings belong under
`users/<user>/system/`; host-only settings and hardware belong under
`hosts/<host>/system/` and `hosts/<host>/hardware-configuration.nix`,
respectively.

These are Nix modules, not sequential config files: import order alone does not
make a later definition win. Options merge according to their types; where a
host or user must replace a common scalar setting, use the appropriate Nix
priority (for example `lib.mkForce`).

## Baseline and migration status

| Area | State |
|---|---|
| System baseline (`configuration.nix`) | Nix-native: flakes, GC, NetworkManager, SSH, fish, Docker, CLI tools, shared Kanata and uinput |
| Home Manager baseline (`home.nix`) | Nix-native: generic XDG defaults and editor environment; `base/home/dotfiles.nix` retains custom directories and fonts |
| Shared desktop (`base/system/desktop.nix`) | Nix-native: portals, audio, graphics, fonts, Bluetooth, power, printing; no Niri session or greeter opt-in |
| Niri session / DMS greeter (`niri-dms` profile's NixOS module) | Nix-native; installed on `nixos-x550jx` because `atan` selects the profile, then offered to all local users at the greeter. Compositor package is Chaotic Nyx `niri_git`, substituted from `nyx-cache.chaotic.cx` (not nixpkgs' stable `niri`, and not built locally) |
| DMS shell / service (`niri-dms` profile's Home Manager module) | Nix-native for `atan` only; user unit is bound to `niri.service` and runs only in Niri |
| DNS (`base/system/dns.nix`) | Nix-native: local Blocky resolver on `127.0.0.1` / `::1` |
| Performance (`base/system/performance.nix`) | Nix-native: CachyOS settings, `ananicy-cpp`, `scx_rustland` |
| Shell / readline (`base/home/shell.nix`) | Nix-native: fish, starship, fzf, direnv, atuin, `~/.inputrc` |
| Kitty (`base/home/terminals.nix`) | Nix-native `programs.kitty`: font, settings, keybindings, fish integration |
| Dev tools (`base/home/dev.nix`) | Nix-native: git / delta / gh, toolchains, zellij package |
| Neovim (`base/home/editors.nix`) | Nix-native default program plus a separately installed nightly overlay package; no authored config linked |
| Kanata | Shared system service reading `nix/kanata.kbd` for every registered host |
| Niri authored config | Intentionally machine/user-owned; not migrated or symlinked by this flake |
| DMS settings | Existing files remain user-owned and writable; the current Home Manager profile declares no DMS settings |
| Zellij / Neovim authored configs | Not migrated yet. No live symlink |
| `core/` shell files, `mimeapps.list`, lf / ranger | Not migrated yet. No live symlink |

The shared baseline has no `mkOutOfStoreSymlink` entries and no build-time
references to `prog/` or `core/`. A managed file is generated into the store
and installed at activation. The optional impure user module is deliberately
outside the flake source and can add its own dependencies. `migrate.sh` is a
legacy extraction helper for the old dotfiles layout; the flake does not import
it, and its output is not authoritative.
Until an application config is ported, that application keeps whatever file
already exists in `$HOME` (for example a dotty-managed config), and changing
it does not involve Nix. Niri is intentionally such a machine/user-owned config;
the DMS shell/service is Home Manager-managed for opted-in users, while their
existing DMS settings remain outside Nix until explicitly ported.

## Deploy

### Fresh install (bare NixOS → this configuration)

1. Install NixOS normally. On first boot, open a shell as the sudo-capable
    user that will own the desktop. The current host registry selects the
    `atan` user and its `niri-dms` desktop profile; update the registry in
    `flake.nix` and the user's system account override for a different account.

2. Put `nix/` on the machine. Either clone the whole dotfiles repo (needed if
   you also want the rest of the dotfiles checkout), or copy only `nix/`.

   Whole repo:

   ```sh
   sudo mv /etc/nixos "/etc/nixos.orig-$(date +%F)"
   sudo git clone <repo-url> /etc/nixos
   ```

   Nix-only copy:

   ```sh
   sudo mv /etc/nixos "/etc/nixos.orig-$(date +%F)"
   sudo install -d /etc/nixos/nix
   sudo cp -a /path/to/dotfiles/nix/. /etc/nixos/nix/
   ```

   If the machine's generated hardware config is not already in
   `nix/hosts/<host>/hardware-configuration.nix`, copy it there before
   building, or let `bootstrap.sh` adopt it from `/etc/nixos.orig-*` (next
   step). Fresh installs regenerate filesystem UUIDs and swap details.

   The dotfiles submodules use SSH URLs, but they are only needed by the
   dotfiles checkout, not by this flake. If you cloned the whole repo and want
   those submodules, initialize them as your user:

   ```sh
   git -C /etc/nixos submodule update --init --recursive
   ```

   (Alternatively, rewrite the URLs for this clone:
   `git -C /etc/nixos config url."https://github.com/".insteadOf git@github.com:`.)

3. Bootstrap a `/etc/nixos` layout:

   ```sh
   sudo /etc/nixos/nix/bootstrap.sh
   ```

   The script:

    - requires system modules in `nix/hosts/$HOST/system/`,
    - adopts `/etc/nixos.orig-*/hardware-configuration.nix` into
     `/etc/nixos/nix/hosts/$HOST/hardware-configuration.nix` when available,
   - makes the tree `root:wheel` with group-write and setgid directories,
   - adds `/etc/nixos` to your `safe.directory` list,
   - initializes submodules when the checkout has a `.git` directory
     (skipped for a Nix-only copy),
   - runs the first `nixos-rebuild switch --flake /etc/nixos/nix#nixos-x550jx`
     with flakes temporarily enabled; this also activates the embedded Home
     Manager configuration.

   If `nix/` lives somewhere other than `/etc/nixos/nix`, skip `bootstrap.sh`
   and run the rebuild directly with that path:

   ```sh
   sudo nixos-rebuild switch --flake /path/to/nix#nixos-x550jx
   ```

4. Log out and back in (or reboot) so the new groups (`input`, `uinput`,
   `video`, `audio`, `docker`) apply. If `atan` is a new account on this
   install, set a password before logging in: `sudo passwd atan`.

### If the machine is not `nixos-x550jx`

The host name and disk layout in `nix/hosts/nixos-x550jx/` are for this
laptop; Kanata's default keymap is shared at `nix/kanata.kbd`. For another
machine:

- create `nix/hosts/<host>/hardware-configuration.nix` and direct system
  modules under `nix/hosts/<host>/system/`; add host-wide Home Manager modules
  under `nix/hosts/<host>/home/` or per-user host-specific modules under
  `nix/hosts/<host>/users/<user>/home/` as needed;
- regenerate the hardware file on that machine and adjust host-only settings
  (including `resume_offset` for a different swapfile; see
  [Host specifics](#host-specifics));
- add the host and its users to the registry in `flake.nix`, assigning each
  user's desired `desktopProfiles`. A user's NixOS account modules go under
  `nix/users/<user>/system/`, and their shared Home Manager modules under
  `nix/users/<user>/home/`. Outputs are not auto-discovered, but direct module
  files are. A host gets only the system desktop profiles requested by its
  registered users; any resulting greeter session is available to all its local
  users. To offer another desktop later, define its system and home modules and
  add it to `desktopProfiles` before selecting it for a user; there is no extra
  desktop or COSMIC configuration today. If the shared Kanata layout is
  unsuitable, override its keymap in the host system module using a Nix module
  priority such as `lib.mkForce`.

## Everyday workflow

After changing any system module, Home Manager module, package list, or native
program config, rebuild with:

```sh
sudo nixos-rebuild switch --flake /etc/nixos/nix#nixos-x550jx
```

The NixOS flake embeds Home Manager, and that embedded module is the sole
activation owner. Nix reuses unchanged derivations, so a Home Manager-only
change does not rebuild unchanged system packages; the top-level system
generation is still switched as a whole, with the updated embedded Home
Manager generation.

The flake also exposes `homeConfigurations.atan` for build and evaluation
experiments. Do not activate it with `home-manager switch` on this host: the
standalone and embedded evaluations are distinct, and the embedded NixOS
module owns the user's active generation.

### Git hooks and project language checks

`nix develop` installs this repository's pre-commit hook. `nix flake check`
runs the non-mutating checks; `nix fmt` runs formatting. The broader Nix lint
and formatter hooks are manual because the existing tree has findings:

```sh
nix develop -c prek run --hook-stage manual --all-files
```

Other Nix flakes can reuse this flake's language hook profiles through
`lib.mkPreCommit`. Add this repository as an input (replace the URL with the
location you use for this config), then create a check and development shell in
the project flake:

```nix
checks = forEachSystem (system: {
  pre-commit = inputs.atan-nix-config.lib.mkPreCommit {
    inherit system;
    src = self;
    languages = ["rust" "lua" "c"];
  };
});

formatter = forEachSystem (system: self.checks.${system}.pre-commit.formatter);

devShells = forEachSystem (system: {
  default = let
    hooks = self.checks.${system}.pre-commit;
  in
    nixpkgs.legacyPackages.${system}.mkShell {
      inherit (hooks) shellHook;
      buildInputs = hooks.enabledPackages;
    };
});
```

The language profiles provide manual-stage `rustfmt`/Clippy, StyLua/LuaCheck,
and `clang-format` hooks. They are manual to avoid unexpectedly changing or
compiling project files on every commit. Run them with the same `prek` command
above. Lua projects should provide a `.luacheckrc` appropriate to their runtime
(e.g. the `vim` global for Neovim plugins); Clippy may need dependencies already
available locally. Add `clang-tidy` explicitly per C project when it has a
usable `compile_commands.json`.

### Optional impure per-user override

Both the embedded Home Manager configuration and the standalone
`homeConfigurations.<user>` output optionally import
`/home/<user>/.config/nix/home.nix`. Pure flake evaluation skips this external
path; use `--impure` to make Nix check for and import it. This lets a user test
personal or host-specific Home Manager changes without editing the flake:

```sh
sudo nixos-rebuild build --impure --flake /etc/nixos/nix#nixos-x550jx
sudo nixos-rebuild switch --impure --flake /etc/nixos/nix#nixos-x550jx
```

The file is local and unpinned, so impure builds depend on its contents in
addition to `flake.lock`. It must be readable by the account running Nix; do
not put secrets in Nix options, since evaluated configuration can be stored in
the world-readable Nix store. For a reproducible build, omit `--impure`.

Because there are no live symlinks, editing a managed config has no effect
until the rebuild. Kitty, readline, fish, and git are generated from the
modules above; the DMS settings options are exposed but left empty by the
current profile, so existing settings remain user-editable. Niri's authored config remains
machine/user-owned and is edited outside this workflow, as are zellij and
Neovim authored configs that have not been migrated.

To check evaluation without switching:

```sh
sudo nixos-rebuild dry-activate --flake /etc/nixos/nix#nixos-x550jx
```

### Remote host status

The remote target's feature baseline is this Nix-native tree; the dotfiles
checkout is not required for its build or activation. Nothing in this README
asserts that the remote `nixos-x550jx` machine has already been switched to
the current revision. Build and evaluate the flake locally as needed, then
apply it on the machine. The host has no passwordless
sudo and no root SSH key, so run the switch interactively (or through
`ssh -t`) rather than expecting an unattended remote activation.

### Editing the root-owned repo as your user

A `/etc/nixos` checkout is `root:wheel` with group write. Your user is in
`wheel`, so normal editing works. Tell git the tree is safe:

```sh
git config --global --add safe.directory /etc/nixos
```

The setgid directories keep newly created files group-writable for `wheel`.
A Nix-only copy has no git metadata; edit it with the same group permissions
or with `sudo` as appropriate.

## First boot notes

- **Groups**: the user is in `wheel`, `networkmanager`, `docker`, `video`,
  `audio`, `input`, `uinput`. Log out and back in after the first switch.
- **Kanata** is a system service (`kanata-default.service`) because it needs
  `/dev/uinput` and the input devices. `nix/configuration.nix` reads the shared
  `nix/kanata.kbd` keymap into the store for all hosts; the `defcfg` options
  are supplied separately through `extraDefCfg`. Edit the keymap and rebuild,
  or restart the service after the new config is in the store:
  `sudo systemctl restart kanata-default`.
  The same root enables `hardware.uinput` for the kernel module, udev rule,
  and group. A host-specific keymap can override the shared default via Nix
  module priorities.
- **Niri / greeter**: `atan` selects the `niri-dms` desktop profile in the flake
  registry; the host imports its reusable NixOS Niri session and DMS greeter
  module because one of its users requested it. The greeter manages greetd.
  The Niri session is available to every local user at this greeter, not only
  users whose Home Manager profile includes DMS. The authored Niri config remains
  machine/user-owned: `Mod+Shift+r` reloads the machine's existing config.
- **DMS**: `atan`'s selected profile imports the reusable per-user Home Manager
  DMS shell/service module. Its user unit is bound to `niri.service` and runs
  only in a Niri session, not every graphical session. A future registered user
  can select the same profile without changing the shared Home Manager
  baseline. The repo's Niri config skips its `app2unit` DMS launch on NixOS;
  keep one launch mechanism if that config changes. Existing DMS settings under
  `~/.config/DankMaterialShell` and `~/.config/dms` remain user-owned and
  writable: the DMS module exposes settings options, but the current profile
  leaves them empty and does not generate replacement settings files. They can
  be declared deliberately later if settings are ported.
- **Audio**: PipeWire enables WirePlumber by default. The shared Home Manager
  module starts EasyEffects with the graphical user session; presets remain
  user-editable under `~/.local/share/easyeffects/`. Do not also launch it
  from a machine-local Niri startup config on NixOS. The repo's Niri config
  retains its EasyEffects launch for Arch/CachyOS only.
- **Portals**: the shared system portal backends are configured in
  `base/system/desktop.nix`; Niri's portal preferences are in
  `modules/system/niri-session.nix`. The Niri config, when present, guards the
  Arch-only `/usr/lib/xdg-desktop-portal*` spawns and `killall`; on NixOS the
  portals are systemd user units, so those lines are no-ops.
- **Session env**: `TERMINAL=kitty`, `BROWSER=zen-beta`, and `EDITOR=nvim` are
  set for the desktop so Niri's binds resolve after greetd login. The opted-in
  DMS Home Manager module exports the five `DMS_*_LAYER` variables to the
  systemd user manager and the Home Manager session environment.
- **Lua IPC**: Niri's `init.lua`/`events.lua` need `luajit`, `dkjson`, and
  `luv`; `LUA_PATH`/`LUA_CPATH` are set in `modules/system/niri-session.nix` for
  when that config is used.
- **DNS**: NetworkManager is told not to manage `/etc/resolv.conf`; Blocky
  listens locally on `127.0.0.1` and `::1`. If DNS does not resolve after the
  first switch, check `systemctl status blocky`.
- **Performance**: CachyOS settings, `ananicy-cpp`, and the `scx_rustland`
    scheduler are enabled by `base/system/performance.nix`.

## Host specifics

- **Boot**: UEFI + GRUB, `copyKernels`, 10-generation limit, 5-second timeout.
- **Filesystem**: btrfs subvolumes (`@root`, `/home`, `/nix`, `/swap`),
  `compress=zstd:5` on `/`, noatime everywhere on btrfs, restrictive `/boot`
  permissions.
- **Swap / hibernate**: an 8 GiB `/swap/swapfile` at priority 10.
  `boot.resumeDevice` follows the root device from the generated
  `hardware-configuration.nix`; `resume_offset = 533760` is for this
  machine's swapfile. If the swapfile is recreated, recompute the offset
  (`btrfs inspect-internal map-swapfile -r /swap/swapfile`) and update
    `hosts/nixos-x550jx/system/configuration.nix`.
- **zswap**: lz4 compression, 30% of RAM as the pool limit, `zsmalloc`,
  shrinker enabled, 90% accept threshold. `maxPoolPercent` is a percentage of
  RAM, not an 8 GiB pool size.
- **Snapper**: `/home` only, hourly timeline snapshots, 12 hourly / 7 daily /
  4 weekly / 3 monthly.
- **GPU**: Intel HD4600 alongside the GTX 950M. The host enables the
  proprietary NVIDIA `legacy_580` driver (`open = false`) and PRIME offload
  for the GTX 950M; Intel remains the primary GPU.
- **Networking / locale**: NetworkManager plus `wpa_supplicant`,
  `Asia/Kolkata`, `en_US.UTF-8`, US console keymap.
