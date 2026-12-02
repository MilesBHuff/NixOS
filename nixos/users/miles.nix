#!/usr/bin/env nix eval -f
#NOTE: You need to manually set a password for this user with `passwd`.
{config, pkgs, lib, ...}: {
    users.users.miles = {
        description = "Miles B Huff";
        isNormalUser = true;
        extraGroups = [
            "wheel"
            "networkmanager"
        ];
        packages = [];
    };
    services.displayManager.autoLogin = {
        enable = true;
        user = "miles";
    };
}
