/** What a finished command printed and how it ended. */
export interface CommandResult {
  readonly exitCode: number
  readonly stdout: string
}

/** The machine a check looks at. Tests pass a made-up one. */
export interface System {
  /** The trimmed text of a file, or null when it cannot be read. */
  readonly read: (path: string) => Promise<string | null>
  /** Runs a command without a terminal, or returns null when the command does not exist. */
  readonly run: (command: readonly string[]) => Promise<CommandResult | null>
}

/** The machine this process runs on. */
export const localSystem: System = {
  read: async (path) => {
    try {
      return (await Bun.file(path).text()).trim()
    } catch {
      return null
    }
  },
  run: async (command) => {
    const [name, ...args] = command
    const program = name === undefined ? null : Bun.which(name)
    if (program === null) return null
    const child = Bun.spawn([program, ...args], {
      stdin: "ignore",
      stdout: "pipe",
      stderr: "ignore",
    })
    const stdout = await new Response(child.stdout).text()
    return { exitCode: await child.exited, stdout: stdout.trim() }
  },
}
