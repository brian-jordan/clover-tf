{
  description = "OpenTofu for the clover projects";

  # Same nixpkgs as clover-nixpkgs.
  inputs.nixpkgs.url = "git+https://github.com/NixOS/nixpkgs?ref=nixos-26.11&rev=1fbe61b5b2777efca71359c92e61e1a638760997&shallow=1";

  outputs =
    { nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.aarch64-darwin;
    in
    {
      devShells.aarch64-darwin.default = pkgs.mkShellNoCC {
        packages = [ pkgs.opentofu ];
      };

      formatter.aarch64-darwin = pkgs.nixfmt-tree;
    };
}
