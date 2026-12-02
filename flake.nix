{
    description = "Milex";

    inputs = {
        nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    };

    outputs = {self, nixpkgs, ...}: {
        nixosConfigurations = builtins.mapAttrs
            (name: template: nixpkgs.lib.nixosSystem {
                system = "x86_64-linux";

                specialArgs = {
                    template = import template;
                };

                modules = [
                    ./nixos/configuration.nix
                ];
            })
            {
                pc   = ./nixos/templates/pc.nix;
                nas  = ./nixos/templates/nas.nix;
                edge = ./nixos/templates/edge.nix;
                ai   = ./nixos/templates/ai.nix;
            };
    };
}
