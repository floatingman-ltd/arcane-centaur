## Purpose

Defines the per-language setup matrix page and the consistent Prerequisites sections in the
language guides that it links to.
## Requirements
### Requirement: Language Setup matrix page exists

A "Language Setup" page SHALL exist at `docs/modules/ROOT/pages/languages/setup.adoc` that lists, per language/family, the external prerequisites the config needs, with an install command (or link) for each and a link to that language's detailed guide.

Every language for which the config enables a language server SHALL appear on the page, including Markdown. Install commands SHALL be ones that actually work on the documented platform; a command naming a package that does not exist in the configured repositories SHALL NOT be published.

#### Scenario: A reader can find everything needed for one language
- **WHEN** a reader wants to work with a supported language (e.g. C#)
- **THEN** the page SHALL show that language's row/section with its LSP server, REPL/runtime, formatter, debugger, and treesitter parser, each with a one-line install command or link

#### Scenario: All supported languages are covered
- **WHEN** the page is read
- **THEN** it SHALL cover Lua, .NET (C# and F#), Haskell, Markdown, and the Lisp family (Common Lisp, Clojure, Scheme, Fennel, Janet)

#### Scenario: Each row links to the detailed guide
- **WHEN** a reader needs more than the one-liner
- **THEN** each language entry SHALL link (xref) to that language's guide Prerequisites section

#### Scenario: A published install command runs
- **WHEN** a reader copies an install command from the page
- **THEN** it SHALL be a command that exists on the documented platform, not one that fails with "unable to locate package"

### Requirement: Treesitter parser prerequisite is stated

The Language Setup page SHALL state that treesitter parsers are compiled from source and therefore require a C compiler (`cc`/`gcc`; `build-essential`), cross-referencing the base setup guide.

#### Scenario: Parser compilation prerequisite is discoverable
- **WHEN** a reader checks what a language needs for syntax highlighting
- **THEN** the page SHALL note the C-compiler requirement (or link to getting-started where it is stated)

### Requirement: Language guides keep a consistent Prerequisites section

Each language guide (dotnet, lisp, haskell, janet, lua) SHALL contain a Prerequisites section listing only that language's own tools; base/system tools SHALL NOT be duplicated there (they live in getting-started), and the setup matrix SHALL link to these sections.

#### Scenario: A language guide has its own Prerequisites
- **WHEN** a language guide is opened
- **THEN** it SHALL have a Prerequisites section covering its language-specific tools
- **THEN** it SHALL NOT duplicate base system tools (Docker/Node/build-essential) beyond a cross-reference

### Requirement: The Language Setup page is registered in the nav

The Language Setup page SHALL be listed in `docs/modules/ROOT/nav.adoc` under the Languages group.

#### Scenario: Page appears in the site nav
- **WHEN** the Antora site is built
- **THEN** the Language Setup page SHALL appear as an `xref` entry in the Languages section of the nav

### Requirement: The Language Setup matrix lists YAML
`docs/modules/ROOT/pages/languages/setup.adoc` SHALL carry a YAML row and section stating its language server (`yaml-language-server`), its formatter (`yamlfmt`), its treesitter parser (`yaml`), and the `make yaml` target with the versions pinned in `mise/yaml.toml`.

#### Scenario: Reader consults the setup matrix
- **WHEN** a reader looks up YAML in the Language Setup page
- **THEN** the row SHALL name `yaml-language-server`, `yamlfmt` and the `yaml` parser
- **AND** the section SHALL state the `make yaml` target and the pinned versions

#### Scenario: Guide and cheatsheet are registered in the nav
- **WHEN** a reader browses `nav.adoc`
- **THEN** `languages/yaml.adoc` and `languages/yaml-cheatsheet.adoc` SHALL both appear
- **AND** they SHALL follow the Guide-then-Cheatsheet pairing every other language uses

### Requirement: The Language Setup matrix lists Ansible
`docs/modules/ROOT/pages/languages/setup.adoc` SHALL carry an Ansible row and section stating its language server (`ansible-language-server`), that Ansible and `ansible-lint` run in the pinned `community-ansible-dev-tools` image, its formatter (`yamlfmt`, shared with YAML), its treesitter parser (`yaml`), and the `make ansible` target with the pinned server version and image tag.

#### Scenario: Reader consults the setup matrix
- **WHEN** a reader looks up Ansible in the Language Setup page
- **THEN** the row SHALL name `ansible-language-server`, the image, `yamlfmt` and the `yaml` parser
- **AND** the section SHALL state the `make ansible` target, the pinned server version and the image tag

#### Scenario: Guide and cheatsheet are registered in the nav
- **WHEN** a reader browses `nav.adoc`
- **THEN** `languages/ansible.adoc` and `languages/ansible-cheatsheet.adoc` SHALL both appear
- **AND** they SHALL follow the Guide-then-Cheatsheet pairing every other language uses

