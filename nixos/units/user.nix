#!/usr/bin/env nix eval -f
#NOTE: You need to manually set a password for this user with `passwd`.
{config, pkgs, lib, instance, ...}: {
    users.users.${instance.user.name} = {
        description = instance.user.description;
        isNormalUser = true;
        extraGroups = [
            "wheel"
            "networkmanager"
        ];
        packages = [];
    };
    services.displayManager.autoLogin = {
        enable = true;
        user = instance.user.name;
    };
}
