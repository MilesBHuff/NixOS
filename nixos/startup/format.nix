#!/usr/bin/env nix eval -f
{config, pkgs, lib, ...}: {
    disko.devices = let

        ################################################################################
        ## DRIVE LAYOUTS                                                              ##
        ################################################################################

        diskContents = {
            type = "gpt";
            partitions = {
                esp = {
                    name = "ESP";
                    type = "EF00";
                    size = "500M"; ## Seems to be the recommendation for non-insane setups.
                    content = {
                        type = "mdraid";
                        name = "esp";
                    };
                };
                main = {
                    name = "Main";
                    type = "BF00";
                    size = "100%"; ## This does leave space for GPT backup sectors.
                    content = {
                        type = "zfs";
                        pool = "nix-pool";
                    };
                };
            };
        };
    in {
        disk = {
            "0" = {
                type = "disk";
                device = "/dev/nvme0n1";
                content = diskContents;
            };
            "1" = {
                type = "disk";
                device = "/dev/nvme1n1";
                content = diskContents;
            };
        };

        ################################################################################
        ## RAID DEFINITIONS                                                           ##
        ################################################################################

        mdadm = {
            esp = {
                type = "mdadm";
                level = 1;
                metadata = "1.0";
                content = {
                    type = "filesystem";
                    format = "vfat";
                    mountpoint = "/boot/efi";
                    mountOptions = [
                        "utf8" "tz=UTC" ## Will not be used by Windows, so we might as well make it maximally Linux-friendly.
                        "sync" "flush" ## FAT has no journalling, so all writes should be done synchronously to help ensure data integrity.  Write issues here can prevent booting!
                        "lazytime" "noatime"
                        "umask=0077"
                        "nosuid" "nodev" "noexec"
                    ];
                };
            };
        };

        ################################################################################
        ## ZFS DEFINITIONS                                                            ##
        ################################################################################

        zpool = {
            "nix-pool" = {
                type = "zpool";
                mode = "mirror";
                mountpoint = "none";
                mountOptions = [ "lazytime" ];
                options = {
                    ashift = "12"; ## ashift=12 is 4096, appropriate for Advanced Format drives, which is basically everything these days.

                    autoexpand = "on";  ## Automatically expands the pool to use available space.
                    # autoreplace = "on"; ## Automatically replaces failed drives with newly inserted ones.
                };
                rootFsOptions = {
                    mountpoint = "none";

                    atime = "off"; ## `atime` causes data duplication on read after snapshots.
                    compression = "on";  ## Recommended on; effectively no performance hit for free space savings.  Default value is LZ4.
                    logbias = "latency"; ## Correct setting for PCs; set to "throughput" if server.

                    acltype = "posixacl";       ## Required for `journald`.
                    aclinherit = "passthrough"; ## Doesn't affect POSIX ACLs, but can be needed for non-POSIX ones to work as intended.
                    aclmode = "passthrough";    ## Setting is supposedly ignored by ZoL.

                    xattr = "sa";       ## Helps performance.
                    dnodesize = "auto"; ## Helpful when using xattr=sa

                    redundant_metadata = "most"; ## This reduces metadata redundancy, which is appropriate when mirroring.

                    encryption = "aes-256-gcm";
                    keyformat = "passphrase";
                    keylocation = "prompt";

                    "com.sun:auto-snapshot" = "false"; ## Not sure that we need this.
                };
                postCreateHook = "zfs snapshot nix-pool@blank";

                datasets = {
                    "reservation" = {
                        type = "zfs_fs";
                        mountpoint = null;
                        options = {
                            mountpoint = "none";
                            canmount = "off";
                            "org.openzfs.systemd:ignore" = "on";
                            "com.sun:auto-snapshot" = "false";
                        };
                        postCreateHook = ''
                            poolSize="$(zpool list -Hp -o size nix-pool)"
                            zfs set reservation="$((poolSize / 10))" nix-pool/reservation
                        ''; #NOTE: Must be manually re-run if the pool is expanded.
                    };
                    "system" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/";
                        options = {
                            mountpoint = "/";
                            "org.openzfs.systemd:ignore" = "on"; ## Is `neededForBoot`.
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot nix-pool/system@blank";
                    };
                    "nix" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/nix";
                        options = {
                            mountpoint = "/nix";
                            "org.openzfs.systemd:ignore" = "on"; ## Is `neededForBoot`.
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot nix-pool/nix@blank";
                    };
                    "persist" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/.persist";
                        options = {
                            mountpoint = "/.persist";
                            "org.openzfs.systemd:ignore" = "on"; ## Is `neededForBoot`.
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot nix-pool/persist@blank";
                    };
                    "persist/home" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/home";
                        options = {
                            mountpoint = "/home";
                            "org.openzfs.systemd:ignore" = "off";
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot nix-pool/persist/home@blank";
                    };
                    "persist/srv" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/srv";
                        options = {
                            mountpoint = "/srv";
                            "org.openzfs.systemd:ignore" = "off";
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot nix-pool/persist/srv@blank";
                    };
                };
            };
        };

        ################################################################################
        ## SPECIAL DEVICES                                                            ##
        ################################################################################

        nodev = {
            "/tmp" = {
                fsType = "tmpfs";
                mountOptions = [
                    "size=20%"
                    "nosuid" "mode=1777" ## `/tmp` requires special permissions.
                    "lazytime" "noatime"
                ];
            };
        };
    };
}
