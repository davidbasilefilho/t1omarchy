# t1omarchy

[docs/proposal.md](docs/proposal.md) describes what this project is, its design decisions, and the order of work.

## Blood and layout

Everything is written in Blood, a young language that changes with each release. `mise.toml` pins the version, and the `blood` skill in `.agents/skills` teaches that pinned version—read it when working on `.blood` files, and run `mise run skill` after an upgrade.

Write idiomatic Blood instead of translating JavaScript or TypeScript. Follow `blood guide style` and `blood guide naming`; `blood lint` does not catch states kept as text instead of enums, a type named `Result` that hides the standard library's `Result`, or manual loops where `any`, `count`, `filter`, and comprehensions belong.

This repository is one Blood workspace: programs live in `apps/`, and shared or independent parts live in `pkg/`. `pkg/requirements` lists what each mode promises, with a check for each; a check only reads the machine.

## Omarchy, attribution, and secrets

t1omarchy layers on stock Omarchy: prefer Omarchy's own commands (`omarchy commands` lists them) over new ones, and never edit files owned by its packages. Keep the MIT notice on parts taken from t3os.

No disk password or key may enter the repository, a log, or command output.

## Verification and versions

`mise run verify` is the gate. Try anything that changes a system in the `tests/omarchy` virtual machine, which the workflows run—never on the developer's computer. If a look at a real desktop cannot be avoided, start a hidden one as a systemd unit and end it only by stopping that unit. Never send `exit` to a Hyprland: when the hidden one did not come up, the command reaches the person's own and closes everything they have open.

The version lives in `package.json` and `apps/t1omarchy/main.blood`, and a test checks that they match.

## Branches and pull requests

Start each version on `release/0.Y.Z/version`, then branch changes as `release/0.Y.Z/<type>/<change>`. Pull requests go to `dev` and are squashed, with the pull request description becoming the commit message.

A check enforces the title format `<emoji> <type>(<scope>): <summary>` (scope optional):

- `:tada:` `feat`, `perf`, `release`
- `:wrench:` `fix`
- `:blue_book:` `docs`
- `:broom:` `chore`, `refactor`, `test`, `ci`, `build`, `style`, `revert`
