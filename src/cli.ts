#!/usr/bin/env bun
import { version } from "../package.json"
import { headless, type Requirement, type Status } from "./headless.ts"
import { localSystem } from "./system.ts"

const usage = `Usage: t1omarchy check [--json]

Checks whether this machine is ready for coding agents with nobody in front of it.
It only reads and changes nothing.

  --json         Print the result as JSON
  -h, --help     Show this help
  -v, --version  Show the version

Exit code: 0 when everything is ready, 1 when something is missing or could not be
checked, 2 when the command is wrong.`

const labels: Record<Status, string> = { ready: "ready", missing: "MISSING", unknown: "UNKNOWN" }

const describe = ({ title, why }: Requirement, status: Status): string => {
  const line = `${labels[status].padEnd(8)} ${title}`
  return status === "missing" ? `${line}\n${" ".repeat(9)}Without it: ${why}.` : line
}

const check = async (json: boolean): Promise<number> => {
  const results = await Promise.all(
    headless.map(async (requirement) => ({
      requirement,
      status: await requirement.check(localSystem),
    })),
  )
  const ready = results.filter(({ status }) => status === "ready").length
  if (json) {
    const requirements = results.map(({ requirement: { id, title, why }, status }) => ({
      id,
      title,
      why,
      status,
    }))
    console.log(JSON.stringify({ version, ready: ready === results.length, requirements }, null, 2))
  } else {
    for (const { requirement, status } of results) console.log(describe(requirement, status))
    console.log(`\n${ready} of ${results.length} ready.`)
  }
  return ready === results.length ? 0 : 1
}

const main = async (args: readonly string[]): Promise<number> => {
  const [command, ...rest] = args
  if (command === "-h" || command === "--help") {
    console.log(usage)
    return 0
  }
  if (command === "-v" || command === "--version") {
    console.log(version)
    return 0
  }
  if (command === "check" && rest.every((argument) => argument === "--json")) {
    return check(rest.length > 0)
  }
  console.error(usage)
  return 2
}

process.exitCode = await main(Bun.argv.slice(2))
