import { expect, test } from "bun:test"

import manifest from "../package.json"

test("every dependency range is a caret with zeros after its first number", () => {
  const zeroed = /^\^(?:[1-9]\d*\.0\.0|0\.[1-9]\d*\.0|0\.0\.\d+)$/
  const wrong = Object.entries(manifest.devDependencies).filter(([, range]) => !zeroed.test(range))
  expect(wrong).toEqual([])
})
