## ADDED Requirements

### Requirement: Getting-started documents checking for and applying updates
The getting-started guide SHALL document `make outdated` and `make update`: that `outdated` changes nothing, that `update` writes the repository pin files and `lazy-lock.json` for review, that a bump crossing a version line needs `TOOL=`, that a bumped pin takes effect only when its install target runs, and that the docs lines `make update` lists are corrected in the same commit as the pin.

#### Scenario: A reader wants newer tools
- **WHEN** a reader looks for how to update the pinned tools
- **THEN** getting-started gives the order: `make outdated`, `make update`, review the diff and the listed docs lines, run the install target, commit
