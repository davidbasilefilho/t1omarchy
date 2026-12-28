# t1omarchy

Omarchy ready for coding agents, on a machine that only they use or on the computer that you use too.

It takes what [t3os](https://github.com/pingdotgg/t3os) gets right for agents and puts it on top of the stock [Omarchy](https://omarchy.org) ISO. t3os does this on Ubuntu; t1omarchy does it on Omarchy, so you keep its installer, snapshots, updates and agent tools.

Early days: it checks a machine and sets it up, and the screens for agents come next. [The proposal](docs/proposal.md) says what comes next and why.

## Check a machine

You need Omarchy. Download the program from the newest [release](https://github.com/davidbasilefilho/t1omarchy/releases); until the first stable one, they are pre-releases, one for every change.

```sh
tar -xzf t1omarchy-linux-x86_64.tar.gz
./t1omarchy check headless
```

It lists what is missing before agents can work there with nobody in front of the machine. For a computer that you use too, run `./t1omarchy check interactive`: it leaves out what should stay as it is, such as the password of the disk, and lists the rest of what helps agents as optional. It only reads and changes nothing. Add `--json` for agents and scripts.

## Set it up

It goes on top of the Omarchy that is already there, so nothing is reinstalled. Run it as the user that the agents use:

```sh
./t1omarchy setup headless      # a machine that only agents use
./t1omarchy setup interactive   # a computer that you use too: choose what to add from a list
```

It takes a snapshot first and then sets up only what is missing, with Omarchy's own commands where there is one, so you can run it again at any time. `--dry-run` prints the commands and changes nothing. `--add linger,codex` chooses without the list, by the ids of `check --json`. Restart the machine at the end.

`sudo` keeps its password in both modes. A headless machine unlocks its disk by itself, so whoever takes it can read its files. Omarchy asks for the password of the disk to turn that on.

T3 Code runs as a service on a headless machine and listens only on the machine itself. Add it over SSH in the T3 Code of your computer, or run `t3 up` there to choose who else may reach it.

`./t1omarchy undo` takes away what the setup added, and leaves what was there before.

## Work on it

t1omarchy is written in [Blood](https://blood-lang.org) and builds to one program that needs nothing else installed. [mise](https://mise.jdx.dev) installs Blood and the other tools, and building needs Clang 16 or newer.

```sh
mise trust && mise install
mise run prepare
mise run verify
```

`prepare` installs the Git hooks. `verify` checks the types, the lint and the workflows, runs the tests and builds the program into `dist`. Pull requests go to `dev`, where each one that merges becomes a pre-release. A merge into `main` publishes the version.
