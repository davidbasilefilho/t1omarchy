import type { System } from "./system.ts"

/** `unknown` means the check could not find out, which is neither a pass nor a failure. */
export type Status = "ready" | "missing" | "unknown"

/** `headless` is a machine that only agents use, `interactive` a computer that a person uses too. */
export type Mode = "headless" | "interactive"

/** One thing that helps agents work on a machine. The headless mode promises all of them. */
export interface Requirement {
  readonly id: string
  readonly title: string
  /** What goes wrong for an agent without it. */
  readonly why: string
  /** On a person's computer: needed, a choice of the person, or left as the person has it. */
  readonly interactive: "needed" | "optional" | "untouched"
  readonly check: (system: System) => Promise<Status>
}

const readyWhen = (condition: boolean): Status => (condition ? "ready" : "missing")

const exitsWithZero = async (system: System, command: readonly string[]): Promise<Status> => {
  const result = await system.run(command)
  return result === null ? "unknown" : readyWhen(result.exitCode === 0)
}

const atLeast = async (system: System, path: string, minimum: number): Promise<Status> => {
  const text = await system.read(path)
  if (text === null || !/^\d+$/.test(text)) return "unknown"
  return readyWhen(Number(text) >= minimum)
}

const installed = async (system: System, command: string): Promise<Status> =>
  readyWhen((await system.run([command, "--version"])) !== null)

const unlocksItsDisk = async (system: System): Promise<Status> => {
  const root = await system.run(["findmnt", "-vno", "SOURCE", "/"])
  if (root === null || root.exitCode !== 0) return "unknown"
  const layers = await system.run(["lsblk", "-nsro", "FSTYPE", root.stdout])
  if (layers === null || layers.exitCode !== 0) return "unknown"
  if (!layers.stdout.split("\n").includes("crypto_LUKS")) return "ready"
  return exitsWithZero(system, ["omarchy-security-passwordless-login", "--active"])
}

const staysAwake = async (system: System): Promise<Status> => {
  const result = await system.run(["systemctl", "is-enabled", "sleep.target"])
  return result === null ? "unknown" : readyWhen(result.stdout === "masked")
}

const keepsTemporaryFilesOnDisk = async (system: System): Promise<Status> => {
  const result = await system.run(["findmnt", "-no", "FSTYPE", "--target", "/tmp"])
  if (result === null || result.exitCode !== 0) return "unknown"
  return readyWhen(result.stdout !== "tmpfs")
}

const runsAfterLogout = async (system: System): Promise<Status> => {
  const user = await system.run(["id", "-un"])
  if (user === null) return "unknown"
  const result = await system.run([
    "loginctl",
    "show-user",
    user.stdout,
    "--property=Linger",
    "--value",
  ])
  if (result === null || result.exitCode !== 0) return "unknown"
  return readyWhen(result.stdout === "yes")
}

/** What t1omarchy promises, in the order a machine needs it. */
export const requirements: readonly Requirement[] = [
  {
    id: "omarchy",
    title: "Omarchy is installed",
    why: "t1omarchy adds to Omarchy and does not replace it",
    interactive: "needed",
    check: (system) => exitsWithZero(system, ["omarchy", "version"]),
  },
  {
    id: "disk-unlock",
    title: "The disk unlocks by itself at boot",
    why: "after a restart the machine waits for a password that nobody types",
    interactive: "untouched",
    check: unlocksItsDisk,
  },
  {
    id: "awake",
    title: "The machine never sleeps",
    why: "the work stops when the machine suspends",
    interactive: "untouched",
    check: staysAwake,
  },
  {
    id: "crash-restart",
    title: "The machine restarts after a kernel crash",
    why: "a crash at night waits for a person",
    interactive: "untouched",
    check: (system) => atLeast(system, "/proc/sys/kernel/panic", 1),
  },
  {
    id: "ssh",
    title: "SSH starts at boot",
    why: "nobody can reach a machine without a screen",
    interactive: "optional",
    check: (system) => exitsWithZero(system, ["systemctl", "is-enabled", "sshd.service"]),
  },
  {
    id: "linger",
    title: "Agents keep running after logout",
    why: "the user's services stop with the last session",
    interactive: "optional",
    check: runsAfterLogout,
  },
  {
    id: "sudo",
    title: "sudo asks for no password",
    why: "the agent gives up at the prompt",
    interactive: "untouched",
    // -k ignores a password typed a moment ago, which would hide the prompt.
    check: (system) => exitsWithZero(system, ["sudo", "-k", "-n", "true"]),
  },
  {
    id: "temporary-files",
    title: "/tmp is on the disk",
    why: "large builds fill the memory",
    interactive: "optional",
    check: keepsTemporaryFilesOnDisk,
  },
  {
    id: "file-watchers",
    title: "Dev servers can watch enough files",
    why: "several dev servers at once run out of file watchers",
    interactive: "needed",
    check: (system) => atLeast(system, "/proc/sys/fs/inotify/max_user_watches", 524_288),
  },
  {
    id: "browser-sandbox",
    title: "Browser sandboxes work",
    why: "Chrome, Electron and Playwright do not start",
    interactive: "needed",
    check: (system) => exitsWithZero(system, ["unshare", "-Ur", "true"]),
  },
  {
    id: "claude-code",
    title: "Claude Code is installed",
    why: "there is no agent to give work to",
    interactive: "optional",
    check: (system) => installed(system, "claude"),
  },
  {
    id: "codex",
    title: "Codex is installed",
    why: "there is no agent to give work to",
    interactive: "optional",
    check: (system) => installed(system, "codex"),
  },
  {
    id: "agent-screens",
    title: "Agents can open a screen without a monitor",
    why: "agents change apps that they never see",
    interactive: "optional",
    check: (system) => installed(system, "Xvnc"),
  },
]
