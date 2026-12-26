# t1omarchy

[docs/proposal.md](docs/proposal.md) says what this project is, what it takes from t3os and Omarchy, and the order of the work.

- Build on the stock Omarchy. Use its own command (`omarchy commands` lists them) before writing a new one, and never edit files that its packages own.
- `src/headless.ts` lists what the headless profile promises. A new promise starts there, with its check. A check only reads the machine.
- Code or settings copied from t3os keep its MIT notice.
- Files that hold a disk password or a key never enter this repository, a log or the output of a command.
- `bun run verify` must pass. Try commands that change a system in a virtual machine, not on the computer that you work on.
- Dependency ranges are carets with zeros after the first number, such as `^1.0.0` or `^0.84.0`.
- Branches: `release/0.Y.Z/version` first, then `release/0.Y.Z/<type>/<change>`. Pull requests go to `dev` and merge by squash. Titles are Conventional Commits.
