{
  description = "Atan's NixOS + Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # The DMS package and user service are configured by opted-in Home Manager users.
    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Opted-in Niri hosts import the upstream dms-greeter flake module.
    dms-greeter = {
      url = "github:AvengeMedia/dank-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    cachyos-settings = {
      url = "github:Daaboulex/cachyos-settings-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
    };

    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay";

    # Latest stable Blocky release (nixpkgs' blocky is older).
    blocky-latest = {
      url = "github:0xERR0R/blocky/v0.36.0";
      flake = false;
    };
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    zen-browser,
    nix-cachyos-kernel,
    ...
  } @ inputs: let
    hosts = {
      nixos-x550jx = {
        system = "x86_64-linux";
        users = ["atan"];
      };
    };
    userProfiles = {
      atan.desktopProfiles = ["niri-dms"];
    };
    desktopProfiles = {
      niri-dms = {
        systemModules = [./modules/system/niri-session.nix];
        homeModules = [./modules/home/niri-dms.nix];
      };
    };
    defaultHost = "nixos-x550jx";
    defaultUser = builtins.head hosts.${defaultHost}.users;
    importNixFiles = import ./lib/import-nix-files.nix {lib = nixpkgs.lib;};
    profilesForUser = username: userProfiles.${username}.desktopProfiles or [];
    profilesForHost = host:
      nixpkgs.lib.unique (nixpkgs.lib.concatMap profilesForUser host.users);

    mkHomeModules = hostName: username: let
      localHomeModule = "/home/${username}/.config/nix/home.nix";
      impureEvaluation = builtins.getEnv "HOME" != "";
    in
      [./home.nix]
      ++ importNixFiles ./overrides/users/${username}/home
      ++ importNixFiles ./overrides/hosts/${hostName}/home
      ++ nixpkgs.lib.concatMap
      (profile: desktopProfiles.${profile}.homeModules)
      (profilesForUser username)
      ++ nixpkgs.lib.optional
      (impureEvaluation && builtins.pathExists localHomeModule)
      localHomeModule;

    # cachyos-settings-nix targets an older nixpkgs API. Patch the two
    # option names that moved in 26.05 before importing the generated file.
    cachyosSettingsModule = let
      source = builtins.readFile "${inputs.cachyos-settings}/module.nix";

      replacements = [
        {
          name = "journald";
          old = ''services.journald.settings.Journal.SystemMaxUse = upstreamDefault "50M";'';
          new = ''services.journald.extraConfig = upstreamDefault "SystemMaxUse=50M";'';
        }
        {
          name = "systemd-user-manager";

          old = builtins.concatStringsSep "\n" [
            "        systemd.user.settings.Manager = lib.mapAttrs (_: upstreamDefault) {"
            "          DefaultTimeoutStopSec = \"10s\";"
            "          DefaultLimitNOFILE = \"1024:1048576\";"
            "        };"
          ];

          new = ''
            systemd.user.extraConfig = upstreamDefault "DefaultTimeoutStopSec=10s\nDefaultLimitNOFILE=1024:1048576";
          '';
        }
      ];

      patched =
        builtins.foldl'
        (
          source: {
            name,
            old,
            new,
          }:
            assert nixpkgs.lib.assertMsg (nixpkgs.lib.hasInfix old source)
            "CachyOS compatibility patch: could not find '${name}' in module.nix";
              builtins.replaceStrings [old] [new] source
        )
        source
        replacements;
    in
      builtins.toFile "cachyos-settings-module.nix" patched;

    blockyOverlay = final: prev: {
      blocky = prev.blocky.overrideAttrs (old: rec {
        version = "0.36.0";
        src = inputs.blocky-latest;
        vendorHash = "sha256-YGQYm/JbitlfvEAZ+akfV0l19swMSMycg6PYrWhIskk=";

        ldflags = [
          "-s"
          "-w"
          "-X github.com/0xERR0R/blocky/util.Version=${version}"
        ];
      });
    };

    # Standalone Home Manager output for build/evaluation experiments.
    # On this NixOS host, the embedded module below owns activation; do not
    # run `home-manager switch` against this output on the same account.
    mkHome = hostName: username:
      home-manager.lib.homeManagerConfiguration {
        pkgs = self.nixosConfigurations.${hostName}.pkgs;
        extraSpecialArgs = {inherit inputs username;};
        modules =
          [zen-browser.homeModules.beta]
          ++ mkHomeModules hostName username
          ++ [
            # NixOS customises glibc-locales through i18n.glibcLocales. Keep the
            # build-only standalone evaluation aligned with that locale config.
            {
              i18n.glibcLocales =
                self.nixosConfigurations.${hostName}.config.i18n.glibcLocales;
            }
          ];
      };

    # NixOS with Home Manager as a module.
    mkHost = hostName: let
      host = hosts.${hostName};
    in
      nixpkgs.lib.nixosSystem {
        inherit (host) system;
        specialArgs = {
          inherit inputs;
          userNames = host.users;
        };
        modules =
          [
            # Package overlays must be applied through the NixOS module system.
            {
              nixpkgs.overlays = [
                blockyOverlay
                nix-cachyos-kernel.overlays.pinned
                # Make `pkgs.neovim`/`pkgs.neovim-unwrapped` the nightly build
                # everywhere, including Home Manager via `useGlobalPkgs`.
                inputs.neovim-nightly-overlay.overlays.default
              ];
            }

            ./configuration.nix
            ./hosts/${hostName}/hardware-configuration.nix
          ]
          ++ importNixFiles ./overrides/hosts/${hostName}/system
          ++ nixpkgs.lib.concatMap
          (username: importNixFiles ./overrides/users/${username}/system)
          host.users
          ++ nixpkgs.lib.concatMap
          (profile: desktopProfiles.${profile}.systemModules)
          (profilesForHost host)
          ++ [
            home-manager.nixosModules.home-manager
            cachyosSettingsModule

            {
              home-manager = {
                # Use the global package set for Home Manager users on this host.
                useGlobalPkgs = true;
                # Keep HM packages in the user's profile; the embedded NixOS
                # module is the sole activation owner on this host.
                useUserPackages = true;

                extraSpecialArgs = {inherit inputs;};
                sharedModules = [zen-browser.homeModules.beta];
                users = nixpkgs.lib.genAttrs host.users (username: {
                  imports = mkHomeModules hostName username;
                  _module.args.username = username;
                });
              };
            }
          ];
      };
  in {
    homeConfigurations.${defaultUser} = mkHome defaultHost defaultUser;

    nixosConfigurations = nixpkgs.lib.mapAttrs (hostName: _: mkHost hostName) hosts;
  };
}
