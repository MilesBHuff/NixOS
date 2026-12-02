#!/usr/bin/env nix eval -f
{config, pkgs, lib, ...}: {
    services.zfs.trim.enable = true;
}
