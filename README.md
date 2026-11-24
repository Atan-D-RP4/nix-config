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
├── flake.lock                    # pinned to the target's known-good revisions
├── bootstrap.sh                  # first-switch bootstrap for a /etc/nixos layout
├── configuration.nix             # common NixOS module: imports modules/system/*
├── home.nix                      # common Home Manager module: imports modules/home/*
├── hosts/
│   └── nixos-x550jx/
│       ├── configuration-override.nix # host-only NixOS settings (boot, disks, services)
│       ├── hardware-configuration.nix
│       ├── kanata.kbd            # local keymap, read into the store at eval time
│       └── home-override.nix     # host-only Home Manager settings
├── users/
│   └── atan.nix                  # user-specific Home Manager settings
└── modules/
    ├── system/
    │   ├── base.nix              # portable system baseline
    │   ├── desktop.nix           # niri, DMS + greeter, audio, graphics, portal, fonts
    │   ├── dns.nix               # local Blocky resolver
    │   └── performance.nix       # CachyOS-style sysctl / scheduler tuning
    └── home/
        ├── shell.nix             # fish, starship, fzf, direnv, atuin, readline
        ├── editors.nix           # neovim package (no authored config linked)
        ├── terminals.nix         # native Kitty configuration
        ├── dev.nix               # git, delta, gh, zellij package, dev packages
        ├── desktop.nix           # DMS layer/session variables, small desktop tools
        └── dotfiles.nix          # native XDG dirs, ripgrep, Python startup, fonts
```

`configuration.nix` composes the common NixOS modules under `modules/system/`;
`home.nix` composes the common Home Manager modules under `modules/home/`.
The flake composes the NixOS root with
`hosts/<host>/configuration-override.nix` and the host's hardware file, and
composes the Home Manager root with `users/<user>.nix` and
`hosts/<host>/home-override.nix`. NixOS and Home Manager are separate module
types: do not import one root into the other. `kanata.kbd` remains beside the
host-specific system override.

The flake currently registers only `nixos-x550jx` and its `atan` Home Manager
profile. Creating another host or `users/<name>.nix` file does not register it
automatically; update the host/user registry in `flake.nix` and define any
host-specific NixOS account settings in that host's system override.

These are Nix modules, not sequential config files: import order alone does not
make a later definition win. Options merge according to their types; where a
host or user must replace a common scalar setting, use the appropriate Nix
priority (for example `lib.mkForce`).

## Baseline and migration status

| Area | State |
|---|---|
| System baseline (`base.nix`) | Nix-native: flakes, GC, NetworkManager, SSH, fish, Docker, CLI tools |
| Desktop stack (`desktop.nix`) | Nix-native: niri, DMS shell + greeter, portals, audio, graphics, fonts, Bluetooth, power, printing |
| DNS (`dns.nix`) | Nix-native: local Blocky resolver on `127.0.0.1` / `::1` |
| Performance (`performance.nix`) | Nix-native: CachyOS settings, `ananicy-cpp`, `scx_rustland` |
| Shell / readline (`shell.nix`) | Nix-native: fish, starship, fzf, direnv, atuin, `~/.inputrc` |
| Kitty (`terminals.nix`) | Nix-native `programs.kitty`: font, settings, keybindings, fish integration |
| Dev tools (`dev.nix`) | Nix-native: git / delta / gh, toolchains, zellij package |
| Neovim (`editors.nix`) | Nix-native default program plus a separately installed nightly overlay package; no authored config linked |
| Kanata | Host-specific system service reading `hosts/nixos-x550jx/kanata.kbd` |
| niri / DMS authored configs | Not migrated yet. No live symlink; the machine keeps its existing dotty-managed or manual config |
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
it does not involve Nix.

## Deploy

### Fresh install (bare NixOS → this configuration)

1. Install NixOS normally. On first boot, open a shell as the sudo-capable
    user that will own the desktop. The current host registry selects the
    `atan` Home Manager profile; update `flake.nix` and the host's system
    override when configuring a different account.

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

    - requires a configured `nix/hosts/$HOST/configuration-override.nix`,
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

The host name, disk layout, and Kanata keymap in
`nix/hosts/nixos-x550jx/` are for this laptop. For another machine:

- create `nix/hosts/<host>/configuration-override.nix`,
  `hardware-configuration.nix`, and `home-override.nix` for the new host;
- regenerate the hardware file on that machine and adjust host-only settings
  (including `resume_offset` for a different swapfile; see
  [Host specifics](#host-specifics));
- add the host and its users to the registries in `flake.nix`; create each
  user's Home Manager module under `nix/users/` and define their NixOS account
  settings in a system module. Outputs are not auto-discovered.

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
until the rebuild. Kitty, readline, fish, git, and the rest of the baseline
are generated from the modules above. Configs that are not migrated yet
(niri, DMS, zellij, Neovim) are still edited in their existing machine-local
files and are outside this workflow.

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
  `/dev/uinput` and the input devices. Its keymap is
  `nix/hosts/nixos-x550jx/kanata.kbd`, read into the store by
   `hosts/nixos-x550jx/configuration-override.nix`; the `defcfg` options are
   supplied separately through `extraDefCfg`. Edit the keymap and rebuild, or
   restart the service after the new config is in the store:
  `sudo systemctl restart kanata-default`.
  `hardware.uinput.enable` provides the kernel module, udev rule, and group.
- **Niri**: `programs.niri.enable` installs and starts niri. The authored niri
  config is not managed by this flake yet, so `Mod+Shift+r` reloads the
  machine's existing config. Once the config is ported, this README will
  describe it as Nix-managed.
- **DMS**: `programs.dms-shell` installs the pinned DMS package and enables its
  systemd user service; the native greeter module manages greetd. The service
  receives the five overlay-layer variables. If an existing machine-local niri
  config also launches DMS through `app2unit`, remove that duplicate launch
  before switching. DMS settings under `~/.config/DankMaterialShell` are not
  managed by Nix yet and keep their existing machine-local contents.
- **Portals**: the system-level portal backends are configured in
   `modules/system/desktop.nix`. The niri config, when present, guards the
  Arch-only `/usr/lib/xdg-desktop-portal*` spawns and `killall`; on NixOS the
  portals are systemd user units, so those lines are no-ops.
- **Session env**: `TERMINAL=kitty`, `BROWSER=zen-beta`, and `EDITOR=nvim` are
  set as NixOS session variables so niri's binds resolve after greetd login.
  The module also exports the five `DMS_*_LAYER` variables to the systemd user
  manager and the Home Manager session environment.
- **Lua IPC**: niri's `init.lua`/`events.lua` need `luajit`, `dkjson`, and
   `luv`; `LUA_PATH`/`LUA_CPATH` are set in `modules/system/desktop.nix` for
  when that config is used.
- **DNS**: NetworkManager is told not to manage `/etc/resolv.conf`; Blocky
  listens locally on `127.0.0.1` and `::1`. If DNS does not resolve after the
  first switch, check `systemctl status blocky`.
- **Performance**: CachyOS settings, `ananicy-cpp`, and the `scx_rustland`
   scheduler are enabled by `modules/system/performance.nix`.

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
   `hosts/nixos-x550jx/configuration-override.nix`.
- **zswap**: lz4 compression, 30% of RAM as the pool limit, `zsmalloc`,
  shrinker enabled, 90% accept threshold. `maxPoolPercent` is a percentage of
  RAM, not an 8 GiB pool size.
- **Snapper**: `/home` only, hourly timeline snapshots, 12 hourly / 7 daily /
  4 weekly / 3 monthly.
- **GPU**: Intel HD4600 only. The GTX 950M is intentionally left without a
  proprietary driver; enable `hardware.nvidia` + PRIME manually if needed
  (Maxwell needs the 580 branch, `open = false`).
- **Networking / locale**: NetworkManager plus `wpa_supplicant`,
  `Asia/Kolkata`, `en_US.UTF-8`, US console keymap.
