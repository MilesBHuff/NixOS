#!/usr/bin/env nix eval -f
{config, pkgs, lib, ...}: {
    services.printing.enable = true;
}
