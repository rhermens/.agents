{
  description = "Agent skills and configuration";

  outputs =
    { self }:
    let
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

      homeManagerModules.default = {
        home.file.".agents".source = self.outPath;
      };
    };
}
