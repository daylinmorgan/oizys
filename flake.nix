{
  description = "nix begat oizys";

  outputs = inputs: (import ./lib inputs).oizysFlake;

  inputs = {
    nixpkgs-nixos-unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    nixpkgs-crystal-1_22.url = "github:Fijxu/nixpkgs/feat/crystal_1_22";
    # nixos-unstable-small.url = "https://channels.nixos.org/nixos-unstable-small/nixexprs.tar.zst";
    # nixpkgs-nixos-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
    # nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    # nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";
    # nixpkgs-master.url = "github:nixos/nixpkgs/master";
    # my-nixpkgs.url = "github:daylinmorgan/nixpkgs/nixos-unstable";

    nixpkgs.follows = "nixpkgs-nixos-unstable";

    # to switch to lix stable from nixpkgs set lib/data.lixModule to false;
    lix.url = "https://git.lix.systems/lix-project/lix/archive/main.tar.gz";
    lix.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    nixos-wsl.url = "github:nix-community/NixOS-WSL";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    NixVirt.url = "github:AshleyYakeley/NixVirt/v0.6.0";
    NixVirt.inputs.nixpkgs.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    vpn-confinement.url = "github:Maroka-chan/VPN-Confinement";

    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";

    celler.url = "github:blitz/celler/02a61c88c89080a43ad8f186711a548fe394c4c2";
    celler.inputs.crane.follows = "crane";
    celler.inputs.nixpkgs.follows = "nixpkgs";
    celler.inputs.flake-parts.follows = "flake-parts";

    copyparty.url = "github:9001/copyparty";
    copyparty.inputs.nixpkgs.follows = "nixpkgs";
    copyparty.inputs.flake-utils.follows = "flake-utils";

    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    # noctalia.inputs.nixpkgs.follows = "nixpkgs";

    firefox-nightly.url = "github:nix-community/flake-firefox-nightly";
    firefox-nightly.inputs = {
      nixpkgs.follows = "nixpkgs";
      flake-compat.follows = "";
      lib-aggregate.follows = "lib-aggregate";
    };

    llm-nix.url = "github:daylinmorgan/llm-nix";
    llm-nix.inputs.nixpkgs.follows = "nixpkgs";

    daylin-website.url = "https://git.dayl.in/daylin/dayl.in/archive/main.tar.gz";
    daylin-website.inputs.nixpkgs.follows = "nixpkgs";

    # multiviewer.url = "github:daylinmorgan/multiviewer-flake";
    # multiviewer.inputs.nixpkgs.follows = "nixpkgs";

    nnl.url = "github:daylinmorgan/nnl";
    nnl.inputs.nixpkgs.follows = "nixpkgs";

    nim2nix.url = "github:daylinmorgan/nim2nix";
    nim2nix.inputs.nixpkgs.follows = "nixpkgs";

    pi.url = "git+https://git.dayl.in/daylin/pi.git";
    pi.inputs.nixpkgs.follows = "nixpkgs";

    niriman.url = "git+https://git.dayl.in/daylin/niriman.git";
    niriman.inputs.nixpkgs.follows = "nixpkgs";
    niriman.inputs.nim2nix.follows = "nim2nix";

    tsm.url = "github:daylinmorgan/tsm?dir=nix";
    tsm.inputs.nixpkgs.follows = "nixpkgs";
    tsm.inputs.nim2nix.follows = "nim2nix";

    utils.url = "git+https://git.dayl.in/daylin/utils.git";
    utils.inputs.nixpkgs.follows = "nixpkgs";
    utils.inputs.nim2nix.follows = "nim2nix";

    crane.url = "github:ipetkov/crane";

    # indirect deps
    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs-lib";
    flake-utils.url = "github:numtide/flake-utils";
    flake-utils.inputs.systems.follows = "systems";
    lib-aggregate.url = "github:nix-community/lib-aggregate";
    lib-aggregate.inputs.flake-utils.follows = "flake-utils";
    lib-aggregate.inputs.nixpkgs-lib.follows = "nixpkgs-lib";
    nixpkgs-lib.url = "github:nix-community/nixpkgs.lib";
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
    systems.url = "github:nix-systems/x86_64-linux";

    ## nil inputs, I don't want *ALL* your flake inputs...
    nixos-wsl.inputs.flake-compat.follows = "";
    celler.inputs.flake-compat.follows = "";
    lix.inputs.flake-compat.follows = "";
  };
}
