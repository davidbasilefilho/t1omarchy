<div align="center">

# t1omarchy

Your Omarchy, ready for coding agents.

[Install](#-how-do-i-install-it) · [Proposal](docs/proposal.md)

</div>

t1omarchy prepares an [Omarchy](https://omarchy.org) for agents: on a machine that only they use, or on the computer that you use too. It takes what [t3os](https://github.com/pingdotgg/t3os) gets right for them on Ubuntu and keeps what Omarchy already does well.

It is early: it checks a machine and sets it up, and the screen for the agents comes next.

## 📦 How do I install it?

It goes on top of the Omarchy that you already have, so nothing is installed again. Paste this into your agent, on the machine that you want to prepare:

```text
Set up t1omarchy on this machine:
https://github.com/davidbasilefilho/t1omarchy

Download t1omarchy-linux-x86_64.tar.gz and SHA256SUMS from the newest
release, a pre-release if there is no stable one, check the file
against SHA256SUMS and put the program in ~/.local/bin.

Ask me which one this machine is: headless, if only agents use it, or
interactive, if I use it too. Then run t1omarchy check with that mode
and --json, and show me in plain words what is missing.

Show me what t1omarchy setup would change, with --dry-run. On a
computer that I use too, ask me what to add and pass the ids to --add.
Run the setup only after my yes. It asks for my password: let me type
it myself, and never ask me to paste it in the chat.

Report what you verified and what is left for me to do.
```

Or do it yourself:

```sh
tar -xzf t1omarchy-linux-x86_64.tar.gz
./t1omarchy check interactive   # only reads, and says what is missing
./t1omarchy setup interactive   # choose what to add from a list
./t1omarchy undo                # take away what the setup added
```

On a machine that only agents use, write `headless` in place of `interactive`, and it sets up everything. Restart the machine at the end.

## 💡 Why t1omarchy?

- **Your Omarchy stays yours.** It adds to the installer, the updates and the tools of Omarchy with Omarchy's own commands, and edits no file of its packages.

- **There is a way back.** A snapshot comes before any change, and `undo` takes away only what t1omarchy added.

- **You choose on your own computer.** It keeps your protections and offers the rest in a list. A machine that only agents use gets everything without a question.

- **Made for agents too.** `--json`, `--dry-run` and `--add` do without a list or a prompt, and each check says what goes wrong for an agent without it.

- **Tested on the real thing.** Every change is set up, restarted and taken back on the stable and the development Omarchy before it merges.

With `agent-sudo`, agents use `sudo` without the password and never learn it, while your own terminal still asks. A program that pretends to be an agent passes too, so on your own computer it is a choice. A headless machine unlocks its disk by itself, so whoever takes it can read its files. Omarchy asks for the password of the disk to turn that on.

T3 Code runs as a service on a headless machine and listens only on the machine itself. Add the machine over SSH in the T3 Code of your computer, or run `t3 up` there to choose who else may reach it.

## 🔧 Development

The contributing rules are in [AGENTS.md](AGENTS.md), and what comes next and why is in [the proposal](docs/proposal.md). It is written in [Blood](https://blood-lang.org), and building it needs Clang 16 or newer.

```sh
mise trust && mise install
mise run prepare
mise run verify
```

Pull requests go to `dev`, where each one that merges becomes a pre-release. A merge into `main` publishes the version.

## ❤️ Special thanks

- [t3os](https://github.com/pingdotgg/t3os), for finding out what agents need from a machine.
- [Omarchy](https://omarchy.org), the system it builds on.
- [Blood](https://blood-lang.org), [mise](https://mise.jdx.dev), [hk](https://hk.jdx.dev), [arbitre](https://github.com/jdx/arbitre) and [Worker App](https://github.com/davidbasilefilho/worker-app), the software it is built with.

## 📄 License

t1omarchy is licensed under the Apache License 2.0. See [LICENSE](LICENSE).
