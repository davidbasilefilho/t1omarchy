<div align="center">

# t1omarchy

Your Omarchy, ready for coding agents.

[Install](#-how-do-i-install-it) · [Proposal](docs/proposal.md)

</div>

t1omarchy prepares an [Omarchy](https://omarchy.org) for agents: on a machine that only they use, or on the computer that you use too. It takes what [t3os](https://github.com/pingdotgg/t3os) gets right for them on Ubuntu and keeps what Omarchy already does well.

It checks a machine, sets it up with a way back, and gives the agents [a screen of their own](#-a-screen-for-the-agents). It is early, so expect rough edges.

## 📦 How do I install it?

It goes on top of the Omarchy that you already have, so nothing is installed again. Paste this into your agent, on the machine that you want to prepare:

```text
Install and set up t1omarchy on this machine. It builds on an existing
Omarchy installation, so confirm Omarchy is installed first and stop
if it is not.

Download t1omarchy-linux-x86_64.tar.gz and SHA256SUMS from the newest
stable release of https://github.com/davidbasilefilho/t1omarchy (or
the newest pre-release if there is no stable release yet). Verify the
archive with SHA256SUMS and install the t1omarchy binary into
~/.local/bin.

Ask me which mode to use, because only I know:
- headless: a machine that only agents use
- interactive: a computer that I use too

Run `t1omarchy check <mode> --json` (read-only) and summarize what is
ready, missing, and optional. In interactive mode, let me choose which
optional items to include; pass my choices with comma-separated ids
using `--add <ids>`.

When presenting the items, explain `agent-sudo`: it lets agents run
sudo without a password, is always part of headless mode, and is
optional in interactive mode. It does not stop another program running
as the same user from pretending to be an agent or starting one, and
a tricked agent can change the whole system.

Run `t1omarchy setup <mode> --dry-run` (with any chosen `--add <ids>`)
to show what would run, and wait for me to say yes before running
setup without `--dry-run`. Setup takes a snapshot before changing the
system, and `t1omarchy undo` takes back only what setup added.

Never ask for a password in chat. Setup prompts for the sudo password
in the terminal; if you cannot pass a terminal prompt through, give me
the exact `t1omarchy setup` command to run in my terminal. Remind me
to restart the machine to finish a headless setup.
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

T3 Code runs as a service on a headless machine, and on your computer if you choose it, and listens only on the machine itself. On your computer the threads then go on when its window is closed: close T3 Code before the setup, and afterwards its window connects to the service, as the setup explains. Add the machine over SSH in the T3 Code of your computer, or run `t3 up` there to choose who else may reach it.

## 🖥️ A screen for the agents

Agents use apps and websites on a screen that you do not see, each on workspaces of its own. They never move your mouse, take your keyboard or change the window that you are in, and you hear nothing of it. Only a window in your own browser is different: you may hear the first moment of a sound there, a window that a page opens by itself comes up in front of you, and each key that the agent presses takes the focus from your window for an instant. It also works while the computer is locked, and on a machine without a monitor.

`t1omarchy setup interactive` offers three things for it:

- `screen-skill` teaches your agents to use it, in place of Omarchy's own skills for the desktop and the browser. `undo` brings those back.
- `own-browser` lets them use your own browser, where you are signed in. They act as you there, so choose it only if you want that. It also turns off the browser that T3 Code gives its agents.
- `bar-button` puts a button beside the workspace numbers of the bar. It stands out while an agent uses the screen, takes you there and back, and turns to the color for warnings when an agent waits for you. On the screen it is red and leads back. While nobody is there, it only says so.

It uses apps and websites alike, so turn off the other skills and MCP servers that give your agents a desktop or a browser, such as Claude in Chrome or a Playwright server. With two ways to do the same, an agent may take the other one, and then it works in front of you or in a browser without your sign-ins. `screen-skill` turns off only the ones of Omarchy. The rest is in the settings of each agent, so ask the agent which ones it has. Keep one that does something else, such as the tests of a website that you build.

On the screen you change workspace with your own shortcuts. A number without an agent takes you back to your own workspace, and so does the end of the last window there. You watch while an agent works, and you can type and click when it stops or asks for you. For a key instead of the button, let one of your shortcuts run `t1omarchy screen toggle`.

Agents do what you asked for without a second question on your desktop, also when a button buys, sends or deletes. They are told to ask you in the conversation before such a step that you did not ask for. Nothing else holds them back, so say what they must not do.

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
