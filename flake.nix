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

    # The DMS package and user service are configured in modules/nixos/desktop.nix.
    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The greeter comes from the upstream dms-greeter flake module.
    dms-greeter = {
      url = "github:AvengeMedia/dank-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    cachyos-settings = {
      url = "github:Daaboulex/cachyos-settings-nix";
      inputs.nixpkgs.follows = "nixpkgs";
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
    dms-greeter,
    ...
  } @ inputs: let
    system = "x86_64-linux";
    username = "atan";

    specialArgs = {inherit username inputs;};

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
    mkHome = host:
      home-manager.lib.homeManagerConfiguration {
        pkgs = self.nixosConfigurations.${host}.pkgs;
        extraSpecialArgs = specialArgs;
        modules = [
          zen-browser.homeModules.beta
          ./hosts/${host}/home.nix
          # NixOS customises glibc-locales through i18n.glibcLocales. Keep the
          # build-only standalone evaluation aligned with that locale config.
          {
            i18n.glibcLocales =
              self.nixosConfigurations.${host}.config.i18n.glibcLocales;
          }
        ];
      };

    # NixOS with Home Manager as a module.
    mkHost = host:
      nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = [
          # Package overlays must be applied through the NixOS module system.
          {
            nixpkgs.overlays = [blockyOverlay];
          }

          ./hosts/${host}/configuration.nix
          home-manager.nixosModules.home-manager
          dms-greeter.nixosModules.default
          cachyosSettingsModule

          {
            home-manager = {
              useGlobalPkgs = true;

              # Keep HM packages in the user's profile; the embedded NixOS
              # module is the sole activation owner on this host.
              useUserPackages = true;

              extraSpecialArgs = specialArgs;
              sharedModules = [zen-browser.homeModules.beta];
              users.${username} = import ./hosts/${host}/home.nix;
            };
          }
        ];
      };
  in {
    homeConfigurations.${username} = mkHome "nixos-x550jx";

    nixosConfigurations.nixos-x550jx = mkHost "nixos-x550jx";
  };
}
