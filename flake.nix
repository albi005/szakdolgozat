{
  description = "Szakdolgozat review sync";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            git
            gyre-fonts
            liberation_ttf
            opencode
            pandoc
            python3
            rclone
            typst
            uv
          ];
          shellHook = ''
            export TYPST_FONT_PATHS="${pkgs.gyre-fonts}/share/fonts:${pkgs.liberation_ttf}/share/fonts''${TYPST_FONT_PATHS:+:$TYPST_FONT_PATHS}"
            export PS1="\[\e[1;34m\][dev-shell]\[\e[0m\] $PS1"
          '';
        };
      });
    };
}
