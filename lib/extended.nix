inputs: final: prev:
let
  inherit (builtins)
    listToAttrs
    attrValues
    substring
    replaceStrings
    filter
    attrNames
    readDir
    readFile
    pathExists
    length
    mapAttrs
    foldl'
    head
    elem
    ;
  inherit (final)
    concatStringsSep
    hasSuffix
    hasInfix
    mkEnableOption
    mkIf
    mkOption
    types
    hasPrefix
    splitString
    removePrefix
    mapAttrsToList
    trim
    nameValuePair
    ;
  inherit (final.filesystem) listFilesRecursive;
  inherit (import ./find-modules.nix final) findModulesList;
in
let
  data = (import ./data.nix);


  hostnames  =
    ../hosts
    |> readDir
    |> attrNames;



  # shared by the flake's own pkgs (lib/default.nix) and host builds (modules/nix.nix)
  allowUnfreePredicate = pkg: elem (final.getName pkg) (data.unfree-packages or [ ]);

  enabled = {
    enable = true;
  };
  disabled = {
    enable = false;
  };

  # split a string on newlines and pipes to generate list
  # "opt1|opt2" |> listify -> ["opt1" "opt2"]
  # ''
  # opt1
  # opt2|opt3
  # '' |> listify ["opt1" "opt2" "opt3"]
  listify =
    s:
    s
    |> replaceStrings [ "\n" ] [ "|" ]
    |> splitString "|"
    |> filter (s': s' != "")
    |> map (s': trim s');

  mapToAttrs = f: l: l |> map (x: f x) |> listToAttrs;
  mapToNamedAttrs = f: l: l |> mapToAttrs (x: nameValuePair x (f x));
  listifyMapToAttrs = f: s: s |> listify |> mapToAttrs f;
  listifyMapToNamedAttrs = f: s: s |> listify |> mapToNamedAttrs f;

  # ["a" "b"] -> {a.enable = true; b.enable = true;}
  enableAttrs = attrs: attrs |> mapToNamedAttrs (_: enabled);

  # ["a" "b"] -> {a.enable = false; b.enable = false;}
  disableAttrs = attrs: attrs |> mapToNamedAttrs (_: disabled);

  mkIfIn = name: list: prev.mkIf (builtins.elem name list);

  mkOizysModule = config: attr: content: {
    options.oizys.${attr}.enable = mkEnableOption "enable ${attr} support";
    config = mkIf config.oizys.${attr}.enable content;
  };

  mkDefaultOizysModule = config: attr: content: {
    options.oizys.${attr}.enable = mkOption {
      default = true;
      description = "enable ${attr} support";
      type = types.bool;
    };
    config = mkIf config.oizys.${attr}.enable content;
  };

  # generate date string with '-' from long date
  mkDate =
    longDate:
    (concatStringsSep "-" [
      (substring 0 4 longDate)
      (substring 4 2 longDate)
      (substring 6 2 longDate)
    ]);

  flakeVer =
    flake: "${flake.shortRev or flake.dirtyShortRev}-${mkDate (toString flake.lastModifiedDate)}";

  isNixFile = p: p |> hasSuffix ".nix";
  isDefaultNixFile = p: p |> hasSuffix "default.nix";
  # filterNotDefaultNixFile = paths: filter (p: !(isDefaultNixFile p) && (isNixFile p)) paths;
  filterNotDefaultNixFile = paths: paths |> filter (p: !(isDefaultNixFile p) && (isNixFile p));
  # listNixFilesRecursive = dir: filterNotDefaultNixFile (listFilesRecursive dir);
  listNixFilesRecursive = dir: dir |> listFilesRecursive |> filterNotDefaultNixFile;

  ## convert a list of flakes to { name = packageAttr; }
  flakesToPackagesAttrs = system: flakes: flakes |> mapToNamedAttrs (name: pkgFromSystem system name);
  pkgsFromSystem = system: flake: inputs."${flake}".packages."${system}";
  pkgFromSystem = system: flake: (pkgsFromSystem system flake).default;
  overlayFrom = flake: inputs."${flake}".overlays.default;
  nixosModuleFrom = flake: inputs."${flake}".nixosModules.default;
  nixosModulesFrom = flake: inputs."${flake}".nixosModules;
  flakeFromSystem = system: {
    overlay = overlayFrom;
    module = nixosModuleFrom;
    modules = nixosModulesFrom;
    pkgs = pkgsFromSystem system;
    pkg = pkgFromSystem system;
    toPackageAttrs = flakesToPackagesAttrs system;
  };

  loadOverlays =
    inputs: dir:
    readDir dir
    |> attrNames
    |> filter (f: f != "default.nix" && !(hasPrefix "_" f))
    |> map (
      f:
      import (../overlays + "/${f}") {
        inherit inputs;
        lib = final;
      }
    );

  selfPkgOverlaysWithArgs =
    { final, packages }:
    packages
    |> mapToNamedAttrs (name: inputs.self.packages.${final.stdenv.hostPlatform.system}.${name});

  selfPkgOverlays =
    final:
    selfPkgOverlaysWithArgs {
      inherit final;
      packages = data.self-overlays or [ ];
    };

  loadNixpkgOverlay = final: name: {
    inherit name;
    value = importNixpkgsInput final name;
  };

  # instantiate one of the nixpkgs inputs with the same config/system as `final`
  importNixpkgsInput =
    final: nixpkgsInput:
    import inputs.${nixpkgsInput} {
      inherit (final) config;
      localSystem = final.stdenv.hostPlatform.system;
    };

  # warn when a package pulled from a PR input is the same version as the one
  # already in nixpkgs (i.e. the PR has landed and the override can be dropped)
  checkVersionPR =
    base: name: pr: p:
    let
      baseVer = base.${name}.version or "0";
      eqVer = (p ? version) && final.versionAtLeast baseVer p.version;
    in
    final.warnIf eqVer
      "nixpkgs-overlays: nixpkgs already has ${name} ${baseVer} (>= ${p.version or "?"} from PR #${toString pr}) -- drop the override"
      p;

  loadNixpkgOverlays =
    final:
    inputs
    |> attrNames
    |> filter (name: (hasInfix "nixpkgs" name) && (name != "nixpkgs"))
    |> map (loadNixpkgOverlay final)
    |> listToAttrs;

  # overlay packages from a separate nixpkgs input then the default one
  overlayPkgsFromNixpkgsInput =
    final: nixpkgsInput: packageNames:
    let
      nixpkgs = importNixpkgsInput final nixpkgsInput;
      base = importNixpkgsInput final "nixpkgs";
    in
    packageNames |> mapAttrs (name: pr: nixpkgs.${name} |> checkVersionPR base name pr);

  pkgsFromNixpkgsWithArgs =
    {
      final,
      nixpkgs-overlays,
    }:
    foldl' (acc: x: acc // x) { } (
      nixpkgs-overlays |> mapAttrsToList (overlayPkgsFromNixpkgsInput final)
    );

  pkgsFromNixpkgs =
    final:
    pkgsFromNixpkgsWithArgs {
      inherit final;
      nixpkgs-overlays = data.nixpkgs-overlays or { };
    };

  readLinesNoComment =
    f:
    f
    |> readFile
    |> splitString "\n"
    |> map (
      line:
      (
        line
        |> splitString "#"
        |> head
        |> trim
      )
    )
    |> filter (line: line != "");

  pathFromHostName = host: ../. + "/hosts/${host}";
  hostFiles =
    host:
    host
    |> pathFromHostName
    |> findModulesList
    |> listToAttrs
    |> attrValues;
  hostSystem =
    host:
    let
      f = (host |> pathFromHostName) + "/settings/system";
    in
    if pathExists f then readLinesNoComment f else "x86_64-linux";

  # if the specified path doesn't exist returns an empty array
  tryReadLinesNoComment = f: if pathExists f then (readLinesNoComment f) else [ ];

  tryreadEnabledAttrsOrEmpty =
    p: p |> tryReadLinesNoComment |> (lines: if (length lines) > 0 then lines |> enableAttrs else { });

  oizysSettings =
    hostName:
    hostName
    |> pathFromHostName
    |> (
      p:
      {
        languages = tryReadLinesNoComment "${p}/settings/languages";
      }
      // (tryreadEnabledAttrsOrEmpty "${p}/settings/modules")
    );

  # convert the following:
  # ```txt
  # flake:utils
  # self:firefox
  # sops
  # graphviz
  # ```
  # to
  # ```nix
  # [
  #   (flake.pkg "utils")
  #   (flake.pkgs "self").firefox
  #   pkgs.sops
  #   pkgs.graphviz
  # ]
  # ```
  tryPkgsFromFile =
    {
      hostName,
      pkgs,
      flake ? flakeFromSystem pkgs.stdenv.hostPlatform.system,
    }:
    hostName
    |> pathFromHostName
    |> (p: "${p}/settings/pkgs")
    |> tryReadLinesNoComment
    |> map (
      line:
      if hasPrefix "flake:" line then
        (line |> removePrefix "flake:" |> flake.pkg)
      else if hasPrefix "self:" line then
        (line |> removePrefix "self:" |> (n: (flake.pkgs "self").${n}))
      else
        pkgs.${line}
    );
in
{
  inherit
    enabled
    disabled
    enableAttrs
    disableAttrs
    mkOizysModule
    mkDefaultOizysModule
    mkDate
    mkIfIn
    isNixFile
    listNixFilesRecursive
    flakeVer
    pkgsFromSystem
    pkgFromSystem
    pkgsFromNixpkgs
    overlayFrom
    selfPkgOverlays
    flakeFromSystem
    mapToAttrs
    mapToNamedAttrs
    listify
    listifyMapToAttrs
    listifyMapToNamedAttrs
    loadOverlays
    loadNixpkgOverlays
    hostFiles
    hostSystem
    oizysSettings
    tryPkgsFromFile
    data
    findModulesList
    allowUnfreePredicate
    hostnames
    ;
}
