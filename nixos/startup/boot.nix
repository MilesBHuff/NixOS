#!/usr/bin/env nix eval -f
{config, pkgs, lib, ...}: {
    #TODO:  ZFSBootMenu in ESP
    boot.supportedFilesystems.zfs = true;
    boot.zfs.forceImportRoot = false;
    boot.zfs.removeLinuxDRM = true;
    boot.zfs.requestEncryptionCredentials = true;
    #TODO:  systemd-boot for ZFS
    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;
    #TODO:  rollback `/` to blank snapshot for impersistence
    #TODO:  after system regenerates, copy `/.persist/` to `/`
}
