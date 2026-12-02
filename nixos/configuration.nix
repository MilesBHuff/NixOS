#!/usr/bin/env nix eval -f
{config, pkgs, lib, ...}: {
    system.stateVersion = "26.11";
    imports = [

        ## Fundamentals
        ./initializations.nix
        ./hardware-configuration.nix ## Run `nixos-generate-config` to update this file.
        ./units/guest.nix

        ## Pre-install configs
        "./subsystems/localization.nix"
        "./subsystems/time.nix"
        "./subsystems/networking.nix"

        ## Drive provisioning
        ./startup/format.nix
        ./startup/mounts.nix ## Overrides `hardware-configuration.nix`.  Comment to not override.
        ./startup/boot.nix

        ## Initial user creation
        ./units/user.nix

        ## Swap configuration
        ./units/swap.nix
        ./actions/hibernate.nix

        ## Drive configuration
        ./units/rotational-settings.nix
        ./units/scrub.nix
        ./units/snapshots.nix
        ./units/defragment.nix

        ## Core daemons and such
        ./actions/restart.nix
        ./units/antivirus.nix

        ## System-specific imports
    ] ++ template.imports;
}
