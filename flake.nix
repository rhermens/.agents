{
  description = "Agent skills and configuration";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      skillsRoot = self.outPath + "/skills";
      directories =
        path:
        let
          entries = builtins.readDir path;
        in
        builtins.filter (name: entries.${name} == "directory") (builtins.attrNames entries);
      isSkill = path: builtins.pathExists (path + "/SKILL.md");
    in
    {
      flatSkills = builtins.foldl' (
        skills: name:
        let
          path = skillsRoot + "/${name}";
        in
        skills
        // (
          if isSkill path then
            { ${name} = path; }
          else
            builtins.listToAttrs (
              builtins.concatMap (
                skill:
                let
                  skillPath = path + "/${skill}";
                in
                if isSkill skillPath then [ { name = skill; value = skillPath; } ] else [ ]
              ) (directories path)
            )
        )
      ) { } (directories skillsRoot);

      packages = lib.genAttrs lib.systems.flakeExposed (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          flat-skills = pkgs.runCommandLocal "flat-agent-skills" { } ''
            mkdir -p "$out"
            ${lib.concatStringsSep "\n" (
              lib.mapAttrsToList (name: path: ''
                ln -s -- ${lib.escapeShellArg path} "$out"/${lib.escapeShellArg name}
              '') self.flatSkills
            )}
          '';
        }
      );

      homeManagerModules.default = {
        home.file.".agents".source = self.outPath;
      };
    };
}
