#!/usr/bin/env nix eval -f
{config, pkgs, lib, instance, ...}: {
    virtualisation.virtualbox.guest.enable = instance.vm == 1;
}
