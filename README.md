# t1omarchy

Omarchy ready for coding agents, on a machine that only they use or on the computer that you use too.

It takes what [t3os](https://github.com/pingdotgg/t3os) gets right for agents and puts it on top of the stock [Omarchy](https://omarchy.org) ISO. t3os does this on Ubuntu; t1omarchy does it on Omarchy, so you keep its installer, snapshots, updates and agent tools.

Early days: today it can only check a machine. It does not set one up yet. [The proposal](docs/proposal.md) says what comes next and why.

## Check a machine

You need Omarchy, [mise](https://mise.jdx.dev), and Clang 16 or newer to build the program.

```sh
git clone https://github.com/davidbasilefilho/t1omarchy
cd t1omarchy
mise trust && mise install
mise run build
dist/t1omarchy check headless
```

It lists what is missing before agents can work there with nobody in front of the machine. For a computer that you use too, run `dist/t1omarchy check interactive`: it leaves out what should stay as it is, such as the `sudo` password, and lists the rest of what helps agents as optional. It only reads and changes nothing. Add `--json` for agents and scripts.

## Work on it

t1omarchy is written in [Blood](https://blood-lang.org) and builds to one program that needs nothing else installed. mise installs Blood and the other tools.

```sh
mise run prepare
mise run verify
```

`prepare` installs the Git hooks. `verify` checks the types, the lint and the workflows, runs the tests and builds the program. Pull requests go to `dev`.
