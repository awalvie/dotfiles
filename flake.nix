{
  description = "awalvie's boomer dotfiles (Linux + macOS)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # nixGL: wraps GUI apps so nix-built binaries find the host GPU driver on
    # non-NixOS Linux. Required for GL/EGL apps (alacritty) on the NVIDIA host.
    # Not used on darwin. Follows our nixpkgs so we don't fetch/eval a second,
    # stale nixpkgs just for the wrapper (nixGL detects the driver at runtime).
    nixgl = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # sofka: kubernetes TUI, not in nixpkgs. Ships its own home-manager module.
    # Keeps its own nixpkgs (stable) so we build the same binary upstream tests.
    sofka = {
      url = "github:nklmilojevic/sofka";
      inputs.home-manager.follows = "home-manager";
    };

    # slurmtui: Slurm TUI, not in nixpkgs. Keeps its own nixpkgs so we build
    # the same binary its CI tests.
    slurmtui.url = "github:awalvie/slurmtui";
  };

  outputs = { nixpkgs, home-manager, nixgl, sofka, slurmtui, ... }:
    let
      user = builtins.getEnv "USER";

      mkHome = { system, modules, extraArgs ? { } }:
        home-manager.lib.homeManagerConfiguration {
          # import (not legacyPackages) so we can scope the unfree allowance to
          # just the nixGL NVIDIA driver instead of a blanket NIXPKGS_ALLOW_UNFREE.
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate = p:
              nixpkgs.lib.hasPrefix "nvidia" (nixpkgs.lib.getName p);
          };
          extraSpecialArgs = { inherit user slurmtui; } // extraArgs;
          modules = [ sofka.homeManagerModules.default ] ++ modules;
        };
    in
    {
      homeConfigurations = {
        # Pop!_OS laptop (COSMIC, NVIDIA). `hms` -> #pop
        pop = mkHome {
          system    = "x86_64-linux";
          modules   = [ ./nix/hosts/pop.nix ];
          extraArgs = { inherit nixgl; };
        };

        # CachyOS work PC (niri + Noctalia). `hms` -> #cachyos
        cachyos = mkHome {
          system  = "x86_64-linux";
          modules = [ ./nix/hosts/cachyos.nix ];
        };

        # Intel macOS. `hms` -> #darwin
        darwin = mkHome {
          system  = "x86_64-darwin";
          modules = [ ./nix/hosts/darwin.nix ];
        };
      };
    };
}
