#!/usr/bin/env bun
import { version } from "../package.json"
import { type Mode, type Requirement, requirements, type Status } from "./requirements.ts"
import { localSystem } from "./system.ts"

const usage = `Usage: t1omarchy check <headless|interactive> [--json]

Checks whether this machine is ready for coding agents. It only reads and changes nothing.

  headless       A machine that only agents use, with nobody in front of it
  interactive    A computer that you use too. It keeps its passwords and its sleep, and
                 what is only useful to have is listed as optional

  --json         Print the result as JSON
  -h, --help     Show this help
  -v, --version  Show the version

Exit code: 0 when everything needed is ready, 1 when something needed is missing or could
not be checked, 2 when the command is wrong.`

interface Result {
  readonly requirement: Requirement
  readonly optional: boolean
  readonly status: Status
}

const label = ({ optional, status }: Result): string => {
  if (status === "ready") return "ready"
  if (status === "unknown") return "UNKNOWN"
  return optional ? "optional" : "MISSING"
}

const describe = (result: Result): string => {
  const { title, why } = result.requirement
  const line = `${label(result).padEnd(8)} ${title}`
  return result.status === "missing" ? `${line}\n${" ".repeat(9)}Without it: ${why}.` : line
}

const check = async (mode: Mode, json: boolean): Promise<number> => {
  const results = await Promise.all(
    requirements
      .filter(({ interactive }) => mode === "headless" || interactive !== "untouched")
      .map(async (requirement): Promise<Result> => ({
        requirement,
        optional: mode === "interactive" && requirement.interactive === "optional",
        status: await requirement.check(localSystem),
      })),
  )
  const needed = results.filter(({ optional }) => !optional)
  const readyCount = needed.filter(({ status }) => status === "ready").length
  const ready = readyCount === needed.length
  if (json) {
    const listed = results.map(({ requirement: { id, title, why }, optional, status }) => ({
      id,
      title,
      why,
      optional,
      status,
    }))
    console.log(JSON.stringify({ version, mode, ready, requirements: listed }, null, 2))
  } else {
    for (const result of results) console.log(describe(result))
    console.log(`\n${readyCount} of ${needed.length} needed are ready.`)
  }
  return ready ? 0 : 1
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
  const [mode, ...options] = rest
  if (
    command === "check" &&
    (mode === "headless" || mode === "interactive") &&
    options.every((option) => option === "--json")
  ) {
    return check(mode, options.length > 0)
  }
  console.error(usage)
  return 2
}

process.exitCode = await main(Bun.argv.slice(2))
