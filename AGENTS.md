# t1omarchy

[docs/proposal.md](docs/proposal.md) says what this project is, what it takes from t3os and Omarchy, and the order of the work.

- The whole project is written in Blood, an early language that changes with every release, so open the `blood` skill before you write code. mise pins the version; `mise run skill` copies the skill of a new one.
- Write Blood as its standard library does, not as a translation of JavaScript or TypeScript, because the compiler accepts both and only the first lets it find mistakes. A fixed set of values is an enum matched by name, and it becomes text only at the edge, as with `@std.Json(rename_all: ..)`. A failure or an absence is in the type (`fails`, `Option`), and a name of the prelude is never reused. `blood guide style` and `blood guide naming` have the rest; compare a change with them before you commit it, since `blood lint` does not see all of this.
- Build on the stock Omarchy. Use its own command (`omarchy commands` lists them) before writing a new one, and never edit files that its packages own.
- The repository is one Blood workspace: programs are in `apps/`, and each part that they share or that can stand alone is a package in `pkg/`.
- `pkg/requirements` lists what each mode promises. A new promise starts there, with its check. A check only reads the machine.
- Code or settings copied from t3os keep its MIT notice.
- Files that hold a disk password or a key never enter this repository, a log or the output of a command.
- `mise run verify` must pass. Commands that change a system run in the virtual machine of `tests/omarchy`, a real Omarchy that the workflows boot, and never on the computer that you work on.
- The version is in `package.json` and in `apps/t1omarchy/main.blood`, and a test keeps them equal.
- Branches: `release/0.Y.Z/version` first, then `release/0.Y.Z/<type>/<change>`. Pull requests go to `dev` and merge by squash. Titles read `<emoji> <type>(<scope>): <summary>`, as in `:wrench: fix: keep the password`: `:tada:` for feat, perf and release, `:wrench:` for fix, `:blue_book:` for docs and `:broom:` for the rest. The description of the pull request becomes the text of the commit.
