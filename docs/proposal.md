# Proposal

Researched on 2026-12-26 with t3os 0.0.6 (`808d723`), Omarchy 4.6.3 (branch `quattro`, `591cea1`) and omarchy-iso (`a02a3fa`).

## The idea

One command prepares a USB stick, the stick installs the stock Omarchy, and the machine ends up ready for coding agents with nobody in front of it. The same command also sets up an Omarchy that is already installed.

There are two profiles. **Headless** is for a machine that only agents use. **Default** is for an Omarchy that a person uses too, and asks what to turn on.

## Why Omarchy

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

One point against: in October Theo said that his agents were [not as good with Arch](https://www.youtube.com/watch?v=3OshsLm3_OQ&t=1702s) as with Ubuntu. That is why the last step below measures t1omarchy instead of assuming that it is better.

## What comes from each

| Need                                                             | Where it comes from                                                             |
| ---------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| Install, disk encryption, snapshots and rollback, system updates | Omarchy, unchanged                                                              |
| Installation without a keyboard, SSH keys, Tailscale             | Omarchy's [unattended install](https://omarchy.org/manual/unattended-installs/) |
| Unlocking the disk at boot, `sudo` without a password            | Omarchy's own commands, turned on by the headless profile                       |
| Installing Claude Code, Codex and T3 Code, and updating them     | Omarchy packages, with an automatic update added                                |
| Never sleeping, restarting after a crash, running after logout   | t3os settings, ported                                                           |
| Temporary files on the disk                                      | t3os setting, ported                                                            |
| A private screen for each agent, that a person can watch         | t3os, ported from Ubuntu to Arch packages                                       |
| Notes that tell agents how the machine works                     | Both, rewritten for this one                                                    |
| A check that says what is missing                                | t3os idea; the first version is in this repository                              |

t3os has no snapshots, no disk encryption and no NVIDIA driver, and its guide lists the first as unsolved. Omarchy has all three. One cost: a machine that unlocks its disk by itself no longer protects its files from someone who takes it.

## How it is built

**A layer on the stock ISO, not a fork of either project.** t3os is mostly Ubuntu: its installer, packages, kernel and storage do not carry over, so a GitHub fork would keep little and conflict with every update. Omarchy made four releases in December alone, and its own [server plan](https://github.com/omacom/omarchy/blob/quattro/plans/server.md) rejects a fork for the same reason. Parts of t3os that are copied keep its MIT notice.

**Same tools as HolyAgent:** Bun 1.5, and OpenTUI with Solid for the interactive screens. `bunx t1omarchy` runs it. The headless profile never asks a question.

**Every change can be undone.** A snapshot comes first, and running it twice changes nothing the second time.

## Two limits of the stock ISO

- **The first start needs a person once.** Even an unattended install is encrypted, and someone has to type the disk password until Omarchy's Passwordless Login is on. That can only be turned on after the first start. Removing this step needs an ISO of our own, which Omarchy's builder supports.
- **The install drive cannot run our code.** The installer copies a fixed list of files from the configuration drive. So `t1omarchy` finishes the setup over SSH after the first start, as t3os does for its screens.

The configuration drive holds the disk password and may hold a Tailscale key. Whoever has the stick can read them, so the command must say so and offer to erase them after the install.

A Ventoy stick needs a second partition named `cidata` for that configuration. The installer looks for it on any drive, but this was not tried with Ventoy.

## Omarchy is building a server edition

This is the main risk. Omarchy lists [Omarchy Server](https://omarchy.org/server) as coming in 2026, and three pull requests are open: a [server edition](https://github.com/omacom/omarchy/pull/11289), its [slim installer plan](https://github.com/omacom/omarchy/pull/17279) and DHH's [Omarchy Cloud](https://github.com/omacom/omarchy/pull/23428), a headless desktop for virtual machines. None is merged.

Going by their descriptions, they cover the base and not the agents: none mentions a private screen for each agent. Omarchy today gives agents one desktop of their own, inside the session of a person and on a machine with a graphics card. So t1omarchy stays a thin layer, drops each part that Omarchy starts to ship, and moves to the server edition when it is out.

## Steps

Each step is a release that is useful by itself.

1. **0.1.0, check.** Say what a machine is missing. Done in this repository.
2. **0.2.0, headless setup.** Fix what the check finds, with a snapshot first and a way back.
3. **0.3.0, agent screens.** A private screen for each agent, and a way to watch it.
4. **0.4.0, install stick.** `bunx t1omarchy` writes the choices and keys to the Ventoy stick.
5. **0.5.0, default profile.** The interactive setup for a machine that a person uses too.
6. **0.6.0, proof.** The same agent tasks on t1omarchy, stock Omarchy and t3os, published with the numbers.

An ISO of our own comes only if typing the password once turns out to be a real problem.

## What Theo said

The transcripts of Theo's last 100 videos and of the last 29 Nerd Snipe episodes were searched, and the frames were looked at in the parts that matter most.

- [2026-09-30, Nerd Snipe, 1:53:40](https://www.youtube.com/watch?v=4zMgyhXeGig&t=6820s): announces it. A flash drive and two presses of Enter turn any old PC into a machine for agents.
- [2026-10-20, 27:10](https://www.youtube.com/watch?v=3OshsLm3_OQ&t=1630s): the design. Bash instead of Zsh, a graphical screen only when an agent needs one, and what agents need instead of what he likes.
- [2026-11-06, 11:54](https://www.youtube.com/watch?v=TFCDWrEBaFM&t=714s): each thread opens its own screen, records a video of the change and puts it in the pull request.
- [2026-12-17, 3:58](https://www.youtube.com/watch?v=oOSVfJ3PUIs&t=238s): the comparison above.
- [2026-12-20, 49:42](https://www.youtube.com/watch?v=8m89zd891xo&t=2982s): recommends an old computer with Ubuntu, Omarchy or, soon, t3os.
- [2026-12-23, Nerd Snipe, 22:12](https://www.youtube.com/watch?v=EQF75BPLQkA&t=1332s): in his computer use test, Omarchy and t3os are the only systems with good scores. In [October](https://x.com/theo/status/2116420857107218595) both passed 100% and macOS 27%.

Not found: Theo saying that Omarchy would soon reach or pass t3os for headless agents.
