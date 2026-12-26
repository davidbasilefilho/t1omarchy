import { expect, test } from "bun:test"

import manifest from "../package.json"

const zeroVer = /^0\.\d+\.\d+$/

const succeeds = async (command: readonly string[]) => {
  const child = Bun.spawn([...command], { stdout: "pipe", stderr: "ignore" })
  const text = await new Response(child.stdout).text()
  return (await child.exited) === 0 ? text.trim() : null
}

test("the version is 0.Y.Z", () => {
  expect(manifest.version).toMatch(zeroVer)
})

test("the version is higher than the one on main", async () => {
  // On main itself the versions are equal by definition.
  if (process.env["GITHUB_EVENT_NAME"] === "push" && process.env["GITHUB_REF_NAME"] === "main")
    return
  const main = await succeeds(["git", "rev-parse", "--verify", "origin/main"])
  expect(main, "origin/main is not fetched").not.toBeNull()
  // The merge that brings a release from main back into dev carries main's version.
  if ((await succeeds(["git", "rev-parse", "--verify", "HEAD^2"])) === main) return
  // Before the first release, main has no package.json.
  const released = await succeeds(["git", "show", "origin/main:package.json"])
  if (released === null) return
  expect(Bun.semver.order(manifest.version, JSON.parse(released).version)).toBe(1)
})

test("every dependency range is a caret with zeros after its first number", () => {
  const zeroed = /^\^(?:[1-9]\d*\.0\.0|0\.[1-9]\d*\.0|0\.0\.\d+)$/
  const wrong = Object.entries(manifest.devDependencies).filter(([, range]) => !zeroed.test(range))
  expect(wrong).toEqual([])
})
