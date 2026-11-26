{
  config,
  lib,
  pkgs,
  ...
}: {
  # === Performance / scheduler tuning (CachyOS parity) ===

  cachyos.settings = {
    enable = true;
    journal.enable = lib.mkForce false;
    sysctl.enable = true;
    audio.enable = true;
    ioSchedulers.enable = true;
    thp.enable = true;
    coredump.enable = true;
    ntsync.enable = true;
    serviceManager.enable = true;
  };

  # cachyos.settings.sysctl sets vm.swappiness and vm.page-cluster; keep the
  # extra knobs the deployed host uses.
  boot.kernel.sysctl = {
    "vm.vfs_cache_pressure" = 100;
    "kernel.nmi_watchdog" = 1;
  };

  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  services.scx = {
    enable = true;
    scheduler = "scx_rustland";
  };
}
