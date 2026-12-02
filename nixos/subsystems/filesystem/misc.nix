#!/usr/bin/env nix eval -f
{config, pkgs, lib, ...}: {
    ## Drives that are primarily or totally dedicated to ZFS should have Linux's default I/O scheduler disabled, since they have their own built-in.
    #TODO: Dynamically populate the relevant disks.
    services.udev.extraRules = ''
        ACTION=="add|change", KERNEL=="nvme0n1", ATTR{queue/scheduler}="noop"
        ACTION=="add|change", KERNEL=="nvme1n1", ATTR{queue/scheduler}="noop"
    '';
}
