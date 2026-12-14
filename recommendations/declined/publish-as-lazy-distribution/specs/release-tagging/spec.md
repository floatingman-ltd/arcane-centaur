## ADDED Requirements

### Requirement: Every merge to main produces a release tag
A GitHub Actions workflow running release-please SHALL, for each merge to `main` whose squash commit subject is a conventional commit, produce a semver tag on `floatingman-ltd/arcane-centaur` and a matching `CHANGELOG.md` entry, without a manual step.

#### Scenario: Feature merge is tagged
- **WHEN** a PR titled `feat: <summary>` is squash-merged to `main`
- **THEN** a new minor-version tag SHALL exist on `main` once the workflow finishes
- **THEN** `CHANGELOG.md` SHALL contain an entry for `<summary>` under that version

#### Scenario: Fix merge is tagged
- **WHEN** a PR titled `fix: <summary>` is squash-merged to `main`
- **THEN** a new patch-version tag SHALL exist on `main` once the workflow finishes

### Requirement: Installed copies update only on tags
Machines using the starter SHALL receive a new distribution version from `:Lazy sync` only when a new release tag exists; commits on `main` without a tag SHALL NOT change the installed version.

#### Scenario: Untagged commit is not installed
- **WHEN** a commit lands on `main` and no release tag has been created for it
- **THEN** `:Lazy sync` in the release starter SHALL leave `arcane-centaur` at the previous tag
