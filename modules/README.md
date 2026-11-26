# Reusable NixOS and Home Manager modules

Files placed under `modules/` are reusable definitions and are **not** auto-
imported. Import one explicitly from an active file under `base/` or from a
selected host/user override when it is needed. This keeps merely defining a
module separate from enabling it on every host or user.

Keep module classes distinct: NixOS modules belong under `modules/system/` and
Home Manager modules under `modules/home/`. Do not import a module of one class
into the other module system.
