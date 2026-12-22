# Agent configuration

This flake exports a Home Manager module that links the repository to
`~/.agents` and a `flat-skills` package that builds a flat skills directory.

## Home Manager integration

Add the repository as a flake input:

```nix
inputs.agents.url = "github:rhermens/.agents";
```

Then import its module in your Home Manager configuration:

```nix
{ inputs, ... }:
{
  imports = [ inputs.agents.homeManagerModules.default ];
}
```

This works for standalone Home Manager or Home Manager imported through NixOS.

The module links the entire flake source to `~/.agents`, so the skills are
available at `~/.agents/skills`. Move or back up any existing `~/.agents`
directory before activating this module; Home Manager needs to replace that
path with its managed symlink.

## Flat skills

Build the directory with `nix build .#flat-skills`. The result contains one
link per skill, so each manifest is at `result/<skill>/SKILL.md`.

Use the directory path for Home Manager options that accept a skills directory:

```nix
programs.antigravity-cli.skills =
  inputs.agents.packages.${pkgs.stdenv.hostPlatform.system}.flat-skills.outPath;
```

If your flake already uses `nixpkgs`, set
`inputs.agents.inputs.nixpkgs.follows = "nixpkgs";` to reuse it.
