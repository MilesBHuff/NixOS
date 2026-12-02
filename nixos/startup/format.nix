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
                        pool = "sys-pool";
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
                        "utf8=1" "tz=UTC" ## Will not be used by Windows, so we might as well make it maximally Linux-friendly.
                        "sync" "flush" ## FAT has no journalling, so all writes should be done synchronously to help ensure data integrity.  Write issues here can prevent booting!
                        "lazytime" "noatime"
                        "dmask=0027" "fmask=0137"
                        "nosuid" "nodev" "noexec"
                    ];
                };
            };
        };

        ################################################################################
        ## ZFS DEFINITIONS                                                            ##
        ################################################################################

        zpool = {
            "sys-pool" = {
                type = "zpool";
                mode = "mirror";
                mountOptions = [ "lazytime" ];
                options = {
                    ashift = "12"; ## ashift=12 is 4096, appropriate for Advanced Format drives, which is basically everything these days.

                    # autoexpand = "on";  ## Automatically expands the pool to use available space.
                    # autoreplace = "on"; ## Automatically replaces failed drives with newly inserted ones.
                };
                mountpoint = null;
                rootFsOptions = {
                    mountpoint = "none";
                    autotrim = "off";

                    atime = "off"; ## `atime` causes data duplication on read after snapshots.
                    compression = "zstd-fast-1";  ## Recommended on; effectively no performance hit for free space savings.  Default value is LZ4.
                    recordsize = "64K";
                    logbias = "latency"; ## Correct setting for PCs; set to "throughput" if server.

                    acltype = "posixacl";       ## Required for `journald`.
                    aclinherit = "passthrough"; ## Doesn't affect POSIX ACLs, but can be needed for non-POSIX ones to work as intended.
                    aclmode = "passthrough";    ## Setting is supposedly ignored by ZoL.

                    normalization = "none"; ## When not `none`, forcibly requires UTF-8; this can cause problems for a root FS.
                    casesensitivity = "sensitive";

                    xattr = "sa";       ## Helps performance.
                    dnodesize = "auto"; ## Helpful when using xattr=sa

                    redundant_metadata = "most"; ## This reduces metadata redundancy, which is appropriate when mirroring.

                    checksum = "fletcher4"; ## This is the default, and is so fast as to be free. Cryptographic hashes like BLAKE3 are ridiculously slower, and provide no benefit if you are not using deduplication or `zfs send | recv`ing from untrusted devices or renting out entire datasets to users with root-level access to those datasets. `cat /proc/sys/kstat/fletcher_4_bench /proc/sys/kstat/chksum_bench` for details.
                    encryption = "aes-128-gcm"; ## GCM is better performance than CCM. 128 is faster than 256 and I see no evidence that it will ever be possible for classical or quantum computing to be able to realistically or affordably ever break it in my lifetime.
                    pbkdf2iters = "999999"; ## Run `cryptsetup benchmark` and divide PBKDF2-sha256 by 10 or less to get this number. This makes it take 125ms to unlock this pool on your current computer, and annoys the heck out of attackers.
                    keyformat = "passphrase";
                    keylocation = "prompt";

                    "com.sun:auto-snapshot" = "false";
                };
                postCreateHook = "zfs snapshot sys-pool@blank";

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
                            poolSize="$(zpool list -Hp -o size sys-pool)"
                            zfs set reservation="$((poolSize / 10))" sys-pool/reservation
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
                        postCreateHook = "zfs snapshot sys-pool/system@blank";
                    };
                    #NOTE: ZFSBootMenu apparently needs `/boot` to live in the `/` dataset.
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
                        postCreateHook = "zfs snapshot sys-pool/nix@blank";
                    };
                    "data" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/.data";
                        options = {
                            mountpoint = "/.data";
                            "org.openzfs.systemd:ignore" = "on"; ## Is `neededForBoot`.
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot sys-pool/data@blank";
                    };
                    "data/srv" = {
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
                        postCreateHook = "zfs snapshot sys-pool/data/srv@blank";
                    };
                    "data/home" = {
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
                        postCreateHook = "zfs snapshot sys-pool/data/home@blank";
                    };
                    "data/home/root" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/root";
                        options = {
                            mountpoint = "/root";
                            "org.openzfs.systemd:ignore" = "on"; ## Is `neededForBoot`.
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot sys-pool/data/home/root@blank";
                    };
                    "data/home/mail" = {
                        type = "zfs_fs";
                        mountOptions = [
                            "lazytime"
                        ];
                        mountpoint = "/var/mail";
                        options = {
                            mountpoint = "/var/mail";
                            "org.openzfs.systemd:ignore" = "off";
                            "com.sun:auto-snapshot" = "true";
                        };
                        postCreateHook = "zfs snapshot sys-pool/data/home/mail@blank";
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
