import { expect, test } from "bun:test"

import { requirements } from "../src/requirements.ts"
import type { CommandResult, System } from "../src/system.ts"

const ok = (stdout = ""): CommandResult => ({ exitCode: 0, stdout })
const failed = (stdout = ""): CommandResult => ({ exitCode: 1, stdout })

const machine = (
  commands: Record<string, CommandResult>,
  files: Record<string, string> = {},
): System => ({
  read: async (path) => files[path] ?? null,
  run: async (command) => commands[command.join(" ")] ?? null,
})

const statusOf = (id: string, system: System) => {
  const requirement = requirements.find((candidate) => candidate.id === id)
  if (requirement === undefined) throw new Error(`No requirement called ${id}`)
  return requirement.check(system)
}

test("an encrypted disk needs passwordless login, and a plain one does not", async () => {
  const root = { "findmnt -vno SOURCE /": ok("/dev/mapper/root") }
  const layers = "lsblk -nsro FSTYPE /dev/mapper/root"
  const login = "omarchy-security-passwordless-login --active"
  const encrypted = { ...root, [layers]: ok("btrfs\ncrypto_LUKS") }

  expect(await statusOf("disk-unlock", machine({ ...root, [layers]: ok("btrfs") }))).toBe("ready")
  expect(await statusOf("disk-unlock", machine({ ...encrypted, [login]: ok() }))).toBe("ready")
  expect(await statusOf("disk-unlock", machine({ ...encrypted, [login]: failed() }))).toBe(
    "missing",
  )
  expect(await statusOf("disk-unlock", machine(encrypted))).toBe("unknown")
  expect(await statusOf("disk-unlock", machine({}))).toBe("unknown")
})

test("sleep counts as off only when it is masked", async () => {
  const command = "systemctl is-enabled sleep.target"
  // systemctl exits with 1 for a masked unit and with 0 for a static one.
  expect(await statusOf("awake", machine({ [command]: failed("masked") }))).toBe("ready")
  expect(await statusOf("awake", machine({ [command]: ok("static") }))).toBe("missing")
})

test("a kernel setting is compared as a number, and one that cannot be read is unknown", async () => {
  const path = "/proc/sys/fs/inotify/max_user_watches"
  expect(await statusOf("file-watchers", machine({}, { [path]: "1048576" }))).toBe("ready")
  expect(await statusOf("file-watchers", machine({}, { [path]: "65536" }))).toBe("missing")
  expect(await statusOf("file-watchers", machine({}))).toBe("unknown")
})

test("the check asks for a mode, and a person's computer keeps its protections", async () => {
  const run = async (...args: string[]) => {
    const child = Bun.spawn(["bun", "src/cli.ts", "check", ...args], { stderr: "ignore" })
    return { text: await new Response(child.stdout).text(), exitCode: await child.exited }
  }
  expect((await run()).exitCode).toBe(2)

  const { text, exitCode } = await run("interactive", "--json")
  const result: {
    ready: boolean
    requirements: { id: string; optional: boolean; status: string }[]
  } = JSON.parse(text)
  const ids = result.requirements.map(({ id }) => id)
  for (const id of ["sudo", "disk-unlock", "awake"]) expect(ids).not.toContain(id)
  // What is optional never makes the computer count as not ready.
  const needed = result.requirements.filter(({ optional }) => !optional)
  expect(result.ready).toBe(needed.every(({ status }) => status === "ready"))
  expect(exitCode).toBe(result.ready ? 0 : 1)
})
