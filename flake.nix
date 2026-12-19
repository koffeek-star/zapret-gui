{
  description = "Quickshell GUI for zapret-discord-youtube on NixOS with instant strategy switching";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (
        pkgs:
        let
          pkg = pkgs.callPackage ./default.nix { };
        in
        {
          ctl = pkg.ctl;
          gui = pkg.gui;
          default = pkg.gui;
        }
      );

      nixosModules = {
        zapret-gui = import ./module.nix;
        default = self.nixosModules.zapret-gui;
      };
    };
}
