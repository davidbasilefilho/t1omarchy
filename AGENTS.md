# t1omarchy

[docs/proposal.md](docs/proposal.md) explains the project, the decisions behind it, and the order of work.

Everything is in Blood, a young language that changes each release. Always work on the newest release: when `gh release list -R anomalyco/blood -L 1` is newer than the one in `mise.toml`, upgrade first, migrate by `blood guide upgrading`, use what is new where it makes the code simpler or faster, and run `mise run skill`. Read the `blood` skill in `.agents/skills` for `.blood` files. Write Blood, not translated TypeScript (`blood guide style` and `blood guide naming` cover what the linter misses).

A change serves someone: UX is the person who uses the machine, AX the agent that uses it, and DX is HDX and ADX together, the human and the agent who develop the project. Say so when it helps one and costs another.

Solve a problem at its root inside t1omarchy, in a way that serves every user and every program an agent may use, in any language and toolkit. A shortcut for some programs comes only in addition to the root, and only when it is general too.

`pkg/requirements` lists each mode's promises with a read-only check. t1omarchy layers on stock Omarchy: prefer Omarchy's commands (`omarchy commands`), never edit files its packages own, and keep MIT notices on parts from t3os. No disk password or key enters the repository, logs, or command output.

The skill that agents read is written from a brief, as [docs/skill](docs/skill/README.md) explains. A change to what a command does changes the brief, and the text is written again from it.

`mise run verify` is the gate. Test system changes in the `tests/omarchy` VM workflows run, never on the developer's computer. For a real desktop, start a hidden one and end it only by closing its window or stopping its unit. Never send `exit` to Hyprland: if the hidden one did not come up, it reaches the developer's own and closes everything open.

A test compares `package.json` and `apps/t1omarchy/main.blood` versions. Start a version on `release/0.Y.Z/version`, branch changes as `release/0.Y.Z/<type>/<change>`, and squash PRs to `dev` (descriptions become commit messages). A check enforces PR titles `<emoji> <type>(<scope>): <summary>` (scope optional): `:tada:` `feat`, `perf`, `release`; `:wrench:` `fix`; `:blue_book:` `docs`; `:broom:` `chore`, `refactor`, `test`, `ci`, `build`, `style`, `revert`.
