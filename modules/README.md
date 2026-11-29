# Reusable NixOS and Home Manager modules

Files placed under `modules/` are reusable definitions and are **not** auto-
imported just because they exist. The flake's `desktopProfiles` registry pairs
the system and home modules for each desktop. A registered user selects the
profiles they want; the host imports the union of its users' selected system
modules, while Home Manager imports each user's selected home modules. This
keeps the shared baseline lean: session packages are installed only on hosts
where a user requests them.

Keep module classes distinct: NixOS modules belong under `modules/system/` and
Home Manager modules under `modules/home/`. Do not import a module of one class
into the other module system.

The Niri session and DMS greeter belong to the reusable **NixOS** module
`modules/system/niri-session.nix`. Currently `atan` selects the sole profile,
`niri-dms`, on `nixos-x550jx`. That causes the host to install the session and
offer it at the greeter to **all local users**, not just `atan`. The
machine/user-owned Niri configuration is not migrated here.

DMS shell and its user service belong to the reusable **Home Manager** module
`modules/home/niri-dms.nix`. It is imported only for users selecting
`niri-dms`, not via shared `base/home/` imports. The DMS user unit is bound to
`niri.service` and only runs in a Niri session. DMS settings options are
available, but the current profile leaves them empty: existing settings files
stay writable and unmanaged. The host greeter does not imply every user's Home
Manager profile runs DMS. NixOS account settings are separately auto-imported
from `overrides/users/<user>/system/`; the current `atan` account lives there.

To add another desktop later, define reusable system and home modules, register
them as a new `desktopProfiles` entry, and select that profile for the desired
users in `flake.nix`. Do not add its session to the shared baseline. There is
currently no COSMIC profile and no other registered host or user beyond
`nixos-x550jx` and `atan`.
