{
    description = "Milex";
    inputs = {
        nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    };
    outputs = {self, nixpkgs, ...}: let
        instance = import ./nixos/instance.nix;
        template = import ./nixos/templates/${instance.template}.nix;
    in {
        nixosConfigurations.${instance.hostname} = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = {
                inherit instance template;
            };
            modules = [
                ./nixos/configuration.nix
            ];
        };
    };
}
