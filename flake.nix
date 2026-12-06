{
  description = "A Vradical New Configuration Conflagaration";

  inputs = {
    # select PRIMARY nixpkgs
    # from inputs below
    nixpkgs.follows = "nixpkgs-unstable";
    # to be overriden
    # secret-settings.url = "";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    flake-parts.url = "github:hercules-ci/flake-parts";
    rad-flake.url = "github:freddyGiant/rad-flake";

    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs-unstable";
    rad-flake.inputs.flake-parts.follows = "flake-parts";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (
      {
        config,
        lib,
        inputs,
        ...
      }:
      {
        imports = [
          ./conflaguration.nix
          ./policy.nix
          ./hosts/tranticicero
          ./hosts/homonculus
          ./features/encryption.nix
          ./features/niri.nix
        ];

        systems = [
          "x86_64-linux"
        ];
        perSystem = { pkgs, ... }: {
          formatter = pkgs.nixfmt-tree;
        };
      }
    );
}
