# Proposal

Researched on 2026-12-26 with t3os 0.0.6 (`f4c1a64`), Omarchy 4.6.3 (branch `quattro`, `591cea1`) and omarchy-iso (`a02a3fa`).

## The idea

One command prepares a USB stick, the stick installs the stock Omarchy, and the machine ends up ready for coding agents with nobody in front of it. The same command also sets up an Omarchy that is already installed and in use, whatever its kernel or release channel.

There are two modes, and both start in the same release because they share most of their steps:

- **Headless** is for a machine that only agents use. It does for them on Omarchy what t3os does on Ubuntu, and asks nothing after the setup.
- **Interactive** is for a computer that a person uses while agents work on it too. It shows what it would change and lets the person choose.

## What makes t3os t3os

t3os is an ordinary Ubuntu changed so that agents find what they need and nothing waits for a person. [Its own explanation](https://github.com/pingdotgg/t3os/blob/main/docs/why.md) lists the failures that it removes. Headless t1omarchy has to remove the same ones, but only agents use `sudo` without a password, [as explained below](#sudo-keeps-its-password):

- **Nothing asks for permission.** The border is around the machine, not around each command, so `sudo` has no password and agents can run with full access: they run commands without asking and without a sandbox. t3os does not set this itself. T3 Code starts new threads in its Full access mode, and Claude Code or Codex opened over SSH still ask. This is safe only on a machine without private things.
- **Every agent has its own screen,** with its own mouse and keyboard, and tools to look, click and type. A person can watch and take over.
- **The tools are already there,** and a note tells the agents to install what is missing instead of working around it. Every shell is Bash and finds the same tools, over SSH too.
- **It keeps running.** It never sleeps, and it restarts after a crash or a hang and goes back to work without a login.
- **It arrives ready.** The setup gives the machine its own logins for Claude Code, Codex and GitHub, its Tailscale and its SSH keys. An agent on your computer can do the setup for you.
- **Many agents fit.** Temporary files are on the disk, the limits for watched and open files are high, and copies of a project share their space.

What Omarchy adds is what t3os does not have: snapshots to undo a bad change, disk encryption and an NVIDIA driver.

## What Omarchy already does

Read in the code of both projects. t1omarchy adds only what the last two tables name, and uses Omarchy's own command wherever there is one.

**Already there, nothing to do:**

| What t3os sets up                                    | In Omarchy                                                                                                        |
| ---------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Many watched files, many open files                  | Same limits for watched files, 524,288 open files at most                                                         |
| Browser sandboxes that work                          | Nothing blocks them                                                                                               |
| The same tools over SSH as in a terminal, in Bash    | Omarchy adds the tool folders to SSH commands; Bash is the shell                                                  |
| Firewall that refuses what comes in                  | ufw, on from the start                                                                                            |
| One program out of memory does not stop the machine  | systemd-oomd closes the app that causes it                                                                        |
| Basic tools                                          | git, base-devel, Node, Python, uv, Ruby, Docker, Podman, Chrome, playwright-cli, ffmpeg, ripgrep, fd, jq and tmux |
| Notes for agents                                     | Skills about Omarchy itself, and one `~/.agents/AGENTS.md` linked to every agent                                  |
| Undoing a bad change, disk encryption, NVIDIA driver | t3os has none of these                                                                                            |

**Omarchy has a command, and t1omarchy runs it:**

| Need                                           | Command                                                        |
| ---------------------------------------------- | -------------------------------------------------------------- |
| Go, Rust, Bun and other languages              | `omarchy install dev env`, which uses mise for most of them    |
| Claude Code and Codex, updated with the system | `omarchy install ai cli`                                       |
| SSH server with a key                          | `omarchy security sshd`                                        |
| Disk that unlocks by itself                    | `omarchy security passwordless login`                          |
| Tailscale                                      | the unattended install, or `omarchy install service tailscale` |
| Updates without a question                     | `omarchy update -y`                                            |

mise is installed, but Omarchy declares no tools in it. Languages come only when somebody asks for them.

**Missing in Omarchy, and what t1omarchy adds:**

| Need                                                                   | How                                                                          |
| ---------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| A screen for the agents, a workspace for each, without a monitor       | See [below](#a-screen-for-the-agents). Omarchy has one that all agents share |
| Any app of the person on that screen, with its sign-ins                | See [below](#a-screen-for-the-agents)                                        |
| T3 Code without a desktop                                              | T3 Code's own service. `omarchy install ai t3-code` installs the desktop app |
| Work that goes on after logout                                         | `loginctl enable-linger`                                                     |
| A restart after a kernel crash or a hang                               | t3os settings                                                                |
| A machine that never sleeps, lid and keys included                     | t3os settings, headless mode only                                            |
| Temporary files on the disk                                            | Turning off the `/tmp` that lives in memory                                  |
| Agents updated without a person                                        | A timer. Omarchy updates them only when somebody runs its update             |
| A few tools: GitHub CLI, git-lfs, wget, dig, bc, xvfb, hyperfine, pnpm | Arch packages or mise                                                        |
| Notes for agents on this machine                                       | A short text: no screen by default, install what is missing                  |
| The machine's own logins for Claude Code, Codex and GitHub             | t3os's setup steps, ported                                                   |

**Sharing the machine.** Agents that agree among themselves who runs heavy work, and when, belong to the agents and not to t1omarchy. t1omarchy only adds a limit for the case where one of them does not follow the agreement. How to set that limit still has to be tried.

## What each mode does

The difference is what the machine holds. A headless machine has nothing private, so the border is around the machine. A person's computer has their files and accounts, so it keeps its protections.

| Step                                              | Headless  | Interactive                                                |
| ------------------------------------------------- | --------- | ---------------------------------------------------------- |
| Snapshot before any change                        | Yes       | Yes                                                        |
| Temporary files on the disk                       | Yes       | Offered                                                    |
| Missing tools and notes for agents                | Yes       | Offered                                                    |
| Automatic updates of the agents                   | Yes       | Offered                                                    |
| A workspace for each agent, with a memory limit   | Yes       | Offered, beside the person's own                           |
| Watching an agent screen, or taking it over       | Yes       | Yes                                                        |
| The person's apps and sign-ins on an agent screen | No        | Offered                                                    |
| No sleep                                          | Always    | T3 Code already keeps the computer awake while agents work |
| Restart after a kernel crash or a hang            | Yes       | No                                                         |
| Work that goes on after logout                    | Yes       | Offered                                                    |
| Reaching the machine over SSH                     | Yes       | Offered                                                    |
| T3 Code as a service                              | Yes       | Offered, and its window connects to the service            |
| `sudo` without a password, only for agents        | Yes       | Offered                                                    |
| Agents with full access                           | If chosen | As the person already has it                               |
| Disk that unlocks by itself                       | Yes       | No                                                         |

A person with both kinds of machine runs the setup of the headless one from their own computer. The headless one gets its own logins, because t3os warns that a copied ChatGPT login breaks the machine it came from.

One cost of the headless mode: a machine that unlocks its disk by itself no longer protects its files from someone who takes it.

### sudo keeps its password

t3os gives everything on the machine `sudo` without a password. t1omarchy gives it only to agents, in the same way on both kinds of machine: `sudo` looks at the programs that started it, and goes on without a question when one of them is an agent. A person's own terminal still asks, and so does any other program. The one exception is a terminal in which an agent just used `sudo`: `sudo` remembers a terminal for a few minutes, as it does after a password.

- **The agent never holds a password.** The installer of Omarchy uses one password for the account, for root and for the disk, so an agent must never get it. A second password would be one more secret that can leak.
- **Nothing of Omarchy changes.** `sudo` has a setting for the PAM service of one user, so t1omarchy adds its own files and `undo` removes them.
- **There is a trace and a way back.** `sudo` writes each command to the journal of the system, and a snapshot comes before the setup.

This stops programs that only try whether `sudo` is open, and it keeps the password of the disk away from agents. It does not stop a program that pretends to be an agent or that starts one, because it runs as the same user. An agent that is tricked can change the whole system. On a computer with private things, an agent can already read the files of the person, and this adds the system to what it can change, so there it is a choice in the list.

## A screen for the agents

Agents get a virtual screen beside the person's own, and each agent that uses it gets a workspace there. An agent works in any app without the person being on the same workspace or window, and without moving their mouse, using their keyboard or taking their focus. This replaces the way Omarchy lets agents use the computer today.

**The person can look at any time.** The screen opens like another workspace. While an agent works in its workspace, the person only watches. When the agent stops, or pauses to ask for something, such as a sign-in, the person can use it. The notification of an agent that asks opens its workspace, with the focus in the window where it stopped. An agent counts as stopped 20 seconds after its last action. While the person types or clicks there, and for 10 seconds after, the agent is told to wait. The keys and the mouse of the person are held back inside the screen, so what agents type is not affected.

**A button in the bar leads there and back.** It stands right of the workspace numbers. While the person is in the screen, the numbers of the bar are its workspaces, and the button is filled and says how to leave. It turns to the color for warnings when an agent waits for the person. The person changes workspace with the shortcuts that they already have, whatever those are: a shortcut changes the workspace of the desktop under the screen, and the screen follows to the same number. Nothing here knows a key by name. When the person leaves, the desktop is again where it was. The button is an Omarchy plugin that takes the place of Omarchy's workspace numbers and shows them unchanged the rest of the time, and `undo` brings Omarchy's back.

It works with every app and every agent, through commands. t1omarchy brings no MCP server, and Omarchy has none for this either. The person installs no browser extension.

Neither project has all of it:

|                                      | Omarchy                            | t3os                                            |
| ------------------------------------ | ---------------------------------- | ----------------------------------------------- |
| Screens                              | One, shared by all agents          | One for each agent session                      |
| Reads and presses controls by name   | Yes                                | No, by pictures and coordinates                 |
| Sign-ins in the browser              | Kept, in a profile only for agents | Kept while the screen of the session stays open |
| Watching without control             | No, opening it gives control       | Yes, and F8 takes it over                       |
| Works without a monitor or a desktop | No, it runs in a person's session  | Yes                                             |

**What comes from Skydive and ZeroDive.** [Skydive](https://openai.com/index/meet-skydive/) is OpenAI's computer use for macOS and Windows, and only its description is public. [ZeroDive](https://github.com/Zerosgarden/zerodive/blob/main/docs/ARCHITECTURE.md) is an open one for macOS, under the MIT license. Both work on the screen of the person, one task at a time, so the separate screen and the workspaces are ours. These parts are worth taking:

- **By name first, by pointer last.** ZeroDive presses buttons and fills fields through accessibility, which needs no pointer, and uses a real one only for dragging, hovering and what has no name. Here that also lets several agents work at once.
- **See while acting.** Skydive sends live video to its model instead of asking for a picture after each step. Agents that take only text and pictures cannot use a video, so here one call carries several actions and answers with what changed.
- **The person goes first.** In both, the person's own input stops or pauses the agent.
- **The limits are outside the model.** Our commands hold the sites and apps that agents may use, and check the target again right before each action. Sending, deleting, signing in and paying wait for the person.

**One Hyprland for all agents.** The screen is one Hyprland in a window of the person's session. An agent can have several workspaces, and a workspace has only one agent at a time (see the next paragraph). Each agent's workspace is on an output of its own inside it, because a workspace that is not shown is not drawn: its pictures are old, and fields of a page take no text. When the person looks, the workspace moves to the window that they see. Agents work by name and send their keys to one window without its focus, so they go on side by side. Only what still needs the one pointer goes in short turns.

**A workspace belongs to the agent that claims it.** An agent claims a workspace before it goes there, and from then on every command of another agent on that workspace is refused, also while the first one is still on its way. Two claims at the same moment cannot both succeed. A window belongs to the agent whose workspace it is on, so an agent can move windows between its own workspaces, but cannot take one from another agent or put one on its workspace. To hand over a window, the agent gives up the whole workspace, and the other one claims it. A claim ends when the agent gives it up or its session ends, so an agent that crashed does not hold a workspace forever.

**No service of our own at first.** Something has to decide alone who holds a workspace, and the screen's Hyprland already is that: it is one program, it runs one command at a time, and it keeps values between commands. So the commands of agents talk to it, and nothing else has to run, be updated or be repaired. A service comes only if a trial shows that commands alone are too slow or learn of changes too late, and the commands stay the same then. Neither way stops an agent that means harm, because it runs as the same user and can talk to Hyprland itself.

**The apps of the person.** On a computer that a person uses, agents use the person's own browser with the person's own profile, not a copy, so its sign-ins and its password manager are there. A browser keeps all windows of a profile in one program, which belongs to the screen where it started. So `t1omarchy screen browser` gives an agent a new window of the browser that is already open, on a hidden workspace of the desktop. The window belongs to a workspace of the agent all the same, with the same claims, and comes up beside the screen when the person looks at that workspace. The agent works there by name and with keys, never with the pointer, which is the person's. A browser that is closed is started first as the person would start it, on an empty workspace, so that the windows of last time come back to the person and not to the agent. Other apps that are closed can start on the agents' screen with the same files and sign-ins.

Browsers based on Chromium publish their pages to these commands only when they start with `--force-renderer-accessibility`. In the trial below, turning accessibility on before the browser opened was not enough. `t1omarchy setup interactive --add own-browser` puts the option into the file that the command of the default browser reads its options from, so no list of browsers is kept here. Remote control of the browser is not the way: Chrome [does not allow it on the person's own profile](https://developer.chrome.com/blog/remote-debugging-port) through its start options since version 136, and it would help only with browsers.

An agent in these apps acts as the person. That is why it is offered and never turned on by itself.

**The same screen in both modes.** Only what is under it changes:

- **Interactive:** it runs inside the person's desktop, hidden until they open it.
- **Headless:** Omarchy signs in by itself after the disk unlocks and starts its desktop, so the screen runs inside that one, as in the interactive mode. The virtual machine of the tests confirms it with its monitor turned off, on both versions of Omarchy. The person watches from their own computer, over Tailscale or SSH, which is not built yet. There are no apps of a person there, because the machine has its own logins.

**It has to stay light.** The screen starts only when an agent first needs it, and stops after a while without use, but never while a person is watching it. It has no bar, wallpaper or animations. A workspace is only a group of windows, and the apps weigh much more than the screens, as the trial below shows.

**Drivers, screen sharing and sound:**

- The screens use the graphics driver that Omarchy already installed. Without a graphics card, Omarchy's agent desktop does not start today, and Omarchy Cloud draws with the processor, which is slower. NVIDIA has to be tried.
- Agents take pictures straight from their own Hyprland. That does not go through PipeWire, so nobody is asked which screen to share. An app that shares its screen in a call would still ask, on the agent's screen.
- Sound is not separate in Omarchy's agent desktop, so an app there can probably be heard on the person's speakers. The screen has a silent output of its own, which goes away with it. A window of the person's own browser still plays on their speakers.

**First trial, on 2026-12-27, with a Hyprland for each agent.** Up to four screens ran at once, hidden, on an Omarchy 4.6.0 computer that a person was using, with an AMD graphics card:

| Measured                                         | Result                                                     |
| ------------------------------------------------ | ---------------------------------------------------------- |
| Start of a screen                                | 1.5 seconds                                                |
| Memory of an empty screen                        | About 100 MB, and about 95 MB on the graphics card         |
| Processor and graphics card, idle                | No measurable difference with four screens                 |
| Memory with a browser and a terminal open        | About 480 MB, so the apps are most of it                   |
| Two agents' screens at once, two workspaces each | Both filled in a page and pressed its button, with accents |
| Focus of the person                              | Never moved                                                |

The commands were Omarchy's own, and the browser was one that Omarchy's agent browser does not support, with an empty profile. Each screen was in a systemd scope with a memory limit.

**Second trial, on 2026-12-28, with one Hyprland for all.** It ran in the virtual machine of the tests, with the development version of Omarchy, no real graphics card and two agents at the same time, while a script typed on the person's screen without a pause:

| Measured                                          | Result                                                                                        |
| ------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| Start of the screen                               | 2 to 3 seconds                                                                                |
| Two agents at once, each in a browser of its own  | Both finished every step, with accents, and nothing went into the workspace of the other one   |
| A page with every kind of control                 | Fields, lists, checkboxes, a rich text field, a dialog, a frame and a list that loads more     |
| Something to click that the page gives no name to | Not by name. It needs a picture and the pointer                                               |
| One action by name                                | About 1 second here, of which most is reading the window again                                |
| Pictures of a workspace that is not in front      | Current, with an output for each workspace. Old without it                                    |
| Watching                                          | A click of the person did nothing while the agent worked, and worked after the lock was lifted |
| Focus and pointer of the person                   | Never moved                                                                                   |
| What was typed on the person's screen             | Whole in three of four runs. In one it came out different, and the cause is not known yet      |

**The same trial on 2026-12-28 on a computer in use,** with an AMD graphics card and two agents, each in an empty profile of Helium:

| Measured                        | Result                                                                                            |
| ------------------------------- | ------------------------------------------------------------------------------------------------- |
| Start of the screen             | About 2 seconds                                                                                   |
| One action by name              | 0.1 to 0.3 seconds                                                                                |
| Focus of the person             | Never moved                                                                                       |
| Both agents use the keyboard    | Without turns, one lost a line and one a field, because filling a field also uses the keyboard    |
| A dialog, 0.1 s after it opened | The command said that it pressed OK, and the dialog stayed open. The rest of the page was not reached |

Each agent was in its own workspace and its own browser. What they share is the one keyboard of the screen, which went to the window in front.

**Keys can go to one window instead.** Hyprland can send a key to a window without giving it the focus (`send_key_state`). Two agents typed 121 keys each at the same time in two terminals, in under a second, and nothing was lost or moved. So this is how the screen types, and nobody waits for a turn. Still to be tried are fields of a page, accents and the pointer. Filling a field through accessibility, without any key, is not possible in Helium. A press also has to check that it worked and try again, and the names of the controls are in the language of the person, so nothing of ours may look for an English one.

**The person's own browser works.** On the same computer, Helium was opened again with `--force-renderer-accessibility`. A new window of it, with the person's profile, opened on a hidden workspace of their desktop, and its list and buttons were used by name there while the person stayed where they were. What failed is the search for the window: Omarchy's commands find it by its title, and lose it when the title changes and the browser has a second window.

`t1omarchy screen` does this now, tried on a desktop that nobody saw and with a test profile. A hidden window tells its new title late, so the commands wait for it. Four limits are known:

- The stable Omarchy 4.6 has no `omarchy agent computer` yet, so there an agent can type and press keys, but not use names or take pictures. The development version has it.
- Two windows of the browser with the same title cannot be told apart by name. The agent is told to go to another page.
- A window that a page opens by itself, as some sign-ins do, comes up on the person's workspace and not on the agent's.
- Each key that an agent sends to this window takes the focus from the person's window for an instant and gives it back. No key of the person gets lost, but an app that acts on losing the focus notices.

**Any letter, without the focus.** `wtype`, which Omarchy brings, makes a keyboard with exactly the letters of a text. It would type to the window in front, so here it only holds the keyboard while Hyprland sends its keys to the window of the agent. A sentence with accents, Japanese and an emoji arrived whole in a hidden window in 5 ms, and the keyboard layout of the person does not matter.

**Many commands from several agents at once.** On the same computer, three and then six programs played the agents on one screen for 25 seconds each, in two ways of typing. Without a pause, they typed lines with capitals, claimed and gave up workspaces that others wanted too, moved, opened and closed windows, and tried to enter workspaces of others. One was killed in each run. This is far more than real agents do, which think between commands.

| Tried                                   | Result                                                                  |
| --------------------------------------- | ----------------------------------------------------------------------- |
| 18,885 lines, about 770,000 keys        | None in a wrong window. Two last lines lost, see below                  |
| Workspaces with windows of two agents   | None in 2,032 looks                                                     |
| Entering a workspace of another agent   | 1,514 tries, all refused                                                |
| Moving a window                         | 1,841 moves, all to the right workspace                                 |
| An agent killed in the middle           | Its workspaces were free at once, in all four runs                      |
| A line of 40 letters                    | 1 ms when sent as one command, 5 to 7 ms with a command for each key    |
| The screen itself, with six agents      | About 200 MiB, and half a core with a line as one command               |
| Three windows of one browser, typing    | All text whole in the page's fields                                     |
| Letters with accents                    | Not on a US keyboard layout, which is solved since then, see above      |
| The window the person was in            | Never changed                                                           |

It showed two things that the screen has to do:

- **Know a window by its `stableId`, not by its address.** Hyprland gives the address of a closed window to the next one: 40 windows opened one after another had one address. An agent that remembers an address could type into the window of another one.
- **Check that the text arrived.** Both lost lines were typed about 20 ms before their window was closed. So `type` looks for the text in the window before it answers, and tells the agent when the window does not show it. Terminals tell accessibility nothing, but foot and Ghostty can write their text to a file, and the screen starts them so that they do. This takes about 0.04 seconds in a terminal and 0.07 in Helium. An app knows nothing of the agent and confirms nothing itself, so looking is enough and a further step would add nothing.

The claims were files that the system unlocks when their program ends. `t1omarchy screen` keeps them in Hyprland itself, and `tests/omarchy/screen.sh` tries them with four agents at once.

What the trials showed that has to be better: Omarchy's commands answer an action with the window that has the focus, which can be the one of the other agent. Ours have to answer only with the agent's own.

**The browser needs no tool of its own.** The same commands did the whole page above, so there is no second tool for the browser. It would come back only if the trial with the person's own browser, or the [benchmark](#how-well-agents-use-it), shows something that these commands cannot do.

**Omarchy's own tools for this are turned off,** so that an agent does not find two ways to do the same. Omarchy teaches them to agents through the skills `omarchy-computer` and `omarchy-browser`, which are links in the folder of each agent. The setup takes these links away, and `undo` puts them back.

### How well agents use it

Two benchmarks with the same tasks:

- **The real one** runs in CI, only when somebody starts it, with an API key and a limit on what it may spend. The agent is always [pi](https://pi.dev), which Omarchy already brings, with the same model and the same settings each time. It compares t1omarchy with the tools of the stock Omarchy.
- **The informal one** runs on a person's computer with the agents and settings that they really use. Its numbers say how it works for them and are not published as a comparison.

The tasks are ours: short ones in real apps and pages, where a script looks at the result and not at what the agent says. Each run writes down whether it worked, the time, the steps and the cost.

[OSWorld 2.0](https://github.com/xlang-ai/OSWorld-V2) is current and is a good source of ideas, but it does not fit here. Its 108 tasks run in its own Ubuntu images and need its websites, so it would measure Ubuntu and not Omarchy. A task takes a skilled person [about 1.6 hours and an agent over 300 steps](https://arxiv.org/abs/2606.29537), and the best agents finish about one in five, so small improvements of a tool would not show.

The speed of the code itself is measured where a person or an agent waits for it, which today is nowhere: the program starts other commands and ends. The screen changes that, so 0.3.0 brings a `blood bench` for the time of an action.

Not tried yet: a site with the person's sign-in, a page that keeps moving, a machine without a person, and an NVIDIA card.

## Why Omarchy

On 2026-11-07 Theo wrote that Omarchy "has almost all the agent capabilities" he was building into t3os ([post](https://x.com/theo/status/2119159746393731109)), and that its makers would ["immediately match t3os in agent capability the day it drops"](https://x.com/theo/status/2119160134035493156). The same day he said that Omarchy is still [not optimized for headless use](https://x.com/theo/status/2119173453907693819). That gap is what t1omarchy fills.

t3os came out on 2026-12-25. Theo [says](https://x.com/theo/status/2136532744041607632) that it has over 70% fewer tool call errors than macOS. He gives no such number against Omarchy.

Theo compared his t3os and Omarchy machines and showed the result on screen in [My New Favorite Skill Is Effortless](https://www.youtube.com/watch?v=oOSVfJ3PUIs&t=238s) (2026-12-17):

| Area                             | Better  | Reason he shows                                        |
| -------------------------------- | ------- | ------------------------------------------------------ |
| Everyday coding                  | Tie     | 96.7% against 95.3% of threads completed               |
| Headless browser testing         | Omarchy | t3os had a display problem                             |
| Work in graphical apps, isolated | t3os    | Each agent has a private desktop                       |
| Maintenance with nobody there    | t3os    | Automatic updates recovered from every failed download |
| Many agents at once              | Unclear | The Omarchy machine took far more load, with stalls    |
| A desktop that a person uses too | Omarchy | It is a usable desktop                                 |

The same screen says that the configuration seems to matter more than the distribution, and suggests two changes to Omarchy: temporary files on the disk and automatic updates of the agents. It also warns that the machines and the work were different, so this is not a controlled test. The display problem of t3os may be fixed by now.

One point against: in October Theo said that his agents were [not as good with Arch](https://www.youtube.com/watch?v=3OshsLm3_OQ&t=1702s) as with Ubuntu. That is why a step below measures t1omarchy instead of assuming that it is better.

## How it is built

**A layer on the stock ISO, not a fork of either project.** t3os is mostly Ubuntu: its installer, packages, kernel and storage do not carry over, so a GitHub fork would keep little and conflict with every update. Omarchy made four releases in December alone, and its own [server plan](https://github.com/omacom/omarchy/blob/quattro/plans/server.md) rejects a fork for the same reason. Parts of t3os that are copied keep its MIT notice.

**Written in Blood.** [Blood](https://blood-lang.org) builds to one native program, so a machine needs no Bun or Node before its first check, and its tests replace the files and the commands of the machine without touching the real one. It is early: every release can break the code, so mise pins the version. Its cryptography is not audited, so downloads and logins stay with the programs of the system. Its `tui` package is the candidate for the interactive screens. `bunx t1omarchy` can still deliver the program, because an npm package can carry a native one. The headless mode never asks a question.

**Every change can be undone.** A snapshot comes first, and running it twice changes nothing the second time.

## Two limits of the stock ISO

- **The first start needs a person once.** Even an unattended install is encrypted, and someone has to type the disk password until Omarchy's Passwordless Login is on. That can only be turned on after the first start. Removing this step needs an ISO of our own, which Omarchy's builder supports.
- **The install drive cannot run our code.** The installer copies a fixed list of files from the configuration drive. So `t1omarchy` finishes the setup over SSH after the first start, as t3os does for its screens.

The configuration drive holds the disk password and may hold a Tailscale key. Whoever has the stick can read them, so the command must say so and offer to erase them after the install.

A Ventoy stick needs a second partition named `cidata` for that configuration. The installer looks for it on any drive, but this was not tried with Ventoy.

## Omarchy is building a server edition

This is the main risk. Omarchy lists [Omarchy Server](https://omarchy.org/server) as coming in 2026, and two pull requests are open: a [server edition](https://github.com/omacom/omarchy/pull/11289) and its [slim installer plan](https://github.com/omacom/omarchy/pull/17279). A third, DHH's [Omarchy Cloud](https://github.com/omacom/omarchy/pull/23428), was merged on 2026-12-26 and is not in a release yet. It keeps one Hyprland running without a monitor or a login, on a virtual display and drawn by the processor, and is made for virtual machines and remote servers.

They cover the base and not the agents: none mentions a private screen for each agent. Omarchy today gives agents one desktop of their own, inside the session of a person and on a machine with a graphics card. So t1omarchy stays a thin layer, drops each part that Omarchy starts to ship, and moves to the server edition when it is out.

## Steps

Each step is a release that is useful by itself.

1. **0.1.0, check.** Say what a machine is missing. Done in this repository.
2. **0.2.0, setup in both modes.** Fix what the check finds, with a snapshot first and a way back. The check learns the two modes, so that it does not ask a person's computer to give up its protections. It runs Omarchy's commands where they exist and adds only what is [missing](#what-omarchy-already-does).
3. **0.3.0, agent screens.** [A screen for the agents](#a-screen-for-the-agents) with a workspace for each, any app and a memory limit, which a person can watch, and use when the agent stops or asks. In the interactive mode it opens beside the person's own screen, and can use the person's apps.
4. **0.3.1, install stick and Firefox.** `bunx t1omarchy` writes the choices and keys to the Ventoy stick. Agents can also use the person's own browser when it is Firefox or based on it, such as Zen, tested with Zen.

The proof is not a version, because it changes nothing in the program: the [same agent tasks](#how-well-agents-use-it) on t1omarchy, stock Omarchy and t3os, published with the numbers. It can run at any time after 0.3.0.

An ISO of our own comes only if typing the password once turns out to be a real problem.

## What Theo said

The transcripts of Theo's last 100 videos and of the last 29 Nerd Snipe episodes were searched, and the frames were looked at in the parts that matter most.

- [2026-09-30, Nerd Snipe, 1:53:40](https://www.youtube.com/watch?v=4zMgyhXeGig&t=6820s): announces it. A flash drive and two presses of Enter turn any old PC into a machine for agents.
- [2026-10-20, 27:10](https://www.youtube.com/watch?v=3OshsLm3_OQ&t=1630s): the design. Bash instead of Zsh, a graphical screen only when an agent needs one, and what agents need instead of what he likes.
- [2026-11-06, 11:54](https://www.youtube.com/watch?v=TFCDWrEBaFM&t=714s): each thread opens its own screen, records a video of the change and puts it in the pull request.
- [2026-12-17, 3:58](https://www.youtube.com/watch?v=oOSVfJ3PUIs&t=238s): the comparison above.
- [2026-12-20, 49:42](https://www.youtube.com/watch?v=8m89zd891xo&t=2982s): recommends an old computer with Ubuntu, Omarchy or, soon, t3os.
- [2026-12-23, Nerd Snipe, 22:12](https://www.youtube.com/watch?v=EQF75BPLQkA&t=1332s): in his computer use test, Omarchy and t3os are the only systems with good scores. In [October](https://x.com/theo/status/2116420857107218595) both passed 100% and macOS 27%.

The posts on X about Omarchy matching t3os are under [Why Omarchy](#why-omarchy). The same claim was not found in a video.
