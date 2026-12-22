{
  description = "awalvie's boomer dotfiles (Linux + macOS)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };


    # slurmtui: Slurm TUI, not in nixpkgs. Keeps its own nixpkgs so we build
    # the same binary its CI tests.
    slurmtui.url = "github:awalvie/slurmtui";
  };

  outputs = { nixpkgs, home-manager, slurmtui, ... }:
    let
      user = builtins.getEnv "USER";

      mkHome = { system, modules }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = { inherit user slurmtui; };
          inherit modules;
        };
    in
    {
      homeConfigurations = {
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
