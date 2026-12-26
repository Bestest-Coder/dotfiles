{nixpkgs}: {
  callPackagesCrossAarch64 = fn: let
    p = import nixpkgs {localSystem = "x86_64-linux"; crossSystem = "aarch64-linux"; config.allowUnfree = true;};
    #cross = p.pkgsCross.aarch64-multiplatform;
    #callPackage = cross.lib.callPackageWith (cross // {inherit callPackage;});
  in
    #cross.callPackage fn;
    p.callPackage fn;
}
