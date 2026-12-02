{
    hostname = "ultima";
    username = "miles";

    imports = [
        "../subsystems/audio/service.nix"
        "../subsystems/audio/midi.nix"
        "../subsystems/audio/playback.nix"
        "../subsystems/printing.nix"
        "../subsystems/desktop.nix"
        "../subsystems/packages.nix"
    ];
}
