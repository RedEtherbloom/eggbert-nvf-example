{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nvf.url = "github:notashelf/nvf/v0.8";
  };

  outputs =
    {
      nixpkgs,
      ...
    }@inputs:
    let
      forEachSystem = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "x86_64-darwin"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in
    {
      # Packages to be exposed under packages.<system>. Those can accessed
      # directly from package outputs in other flakes if this flake is added
      # as an input. You may run those packages with 'nix run .#<package>'
      packages = forEachSystem (
        system:
        let
          pkgs = inputs.nixpkgs.legacyPackages.${system};

          # A module to be evaluated via lib.evalModules inside nvf's module system.
          # All options supported by nvf will go under config.vim to create the final
          # wrapped package. You may also add some new *options* under options.* to
          # expand the module system.
          configOverride = {
            # Currently broken as of 29.11.2025 due to a deprecation. Can be updated to it's fork.
            config.vim.utility.motion.hop.enable = pkgs.lib.mkForce false;
          };

          # Evaluate any and all modules to create the wrapped Neovim package.
          mkNvfNeovim =
            isMaximal:
            (inputs.nvf.lib.neovimConfiguration {
              inherit pkgs;

              # Configuration module to be imported. You may define multiple modules
              # or even import them from other files (e.g., ./modules/lsp.nix) to
              # better modularize your configuration.
              modules = [
                configOverride
                # Default maximal configuration, which requires the above fix
                (import "${inputs.nvf}/configuration.nix" isMaximal)
              ];
            }).neovim;
        in
        rec {
          default = maximal;
          maximal = mkNvfNeovim true;
          minimal = mkNvfNeovim false;
        }
      );
    };
}
