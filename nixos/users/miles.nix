#!/usr/bin/env nix eval -f
#NOTE: You need to manually set a password for this user with `passwd`.
{config, pkgs, lib, template, ...}: {
    users.users.${template.username} = {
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
        user = template.username;
    };
}
