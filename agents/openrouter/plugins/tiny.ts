// agents/openrouter/plugins/tiny.ts: three tools that run on the Tiny, never on this computer.
// Installed in ~/.config/opencode/plugins/ by scripts/setup-openrouter.sh.
//
//   doc_read     a public PDF, Office file, web page or image -> Markdown. The Tiny downloads
//                it itself (refusing local addresses, redirects included), converts it in a
//                container with no network, and deletes it.
//   python_run   a Python script, run in a container with no network and no files of yours.
//   studio_run   a script that makes files (decks, spreadsheets, PDFs, web pages, 3D) from the
//                project files it is given. Runs ~/.local/bin/studio (scripts/studio.py), which
//                refuses private places. The files it may send are those the agent may `read`,
//                and the folder it writes to one the agent may `edit`.
//
// All go through one SSH host, `agents-tiny`, whose key can run nothing else (its
// authorized_keys line forces the command). The host is written into ~/.ssh/config.d/homelab
// by scripts/setup-homelab.sh; the key is made by scripts/new-device-keys.sh.
// Which agent may use which tool is set in the agents' files (permissions doc_read,
// python_run and studio_run). The Tiny's side, and why each limit: the homelab guide.
import { spawn } from "node:child_process"
import { readFileSync, realpathSync, rmSync, statSync } from "node:fs"
import { homedir } from "node:os"
import { basename, dirname, join, relative, resolve } from "node:path"
import { Plugin } from "@opencode/plugin"

const HOST = "agents-tiny"
const MAX_CHARS = 200_000 // about 50k tokens; longer results are cut at a page boundary

function quote(arg: string): string {
  return `'${arg.replace(/'/g, `'\\''`)}'`
}

type Ctx = { sessionID?: any; agent?: any; messageID?: any; id?: any; signal?: AbortSignal; progress?: (p: { status: string }) => unknown }

// Runs one command on the Tiny. stderr lines "progress: ..." are shown while it works.
function onTiny(args: string[], input: string | undefined, ctx: Ctx): Promise<string> {
  return new Promise((resolve, reject) => {
    const child = spawn(
      "ssh",
      ["-T", "-o", "BatchMode=yes", "-o", "ConnectTimeout=15", "-o", "ServerAliveInterval=30", HOST,
        args.map(quote).join(" ")],
      { stdio: ["pipe", "pipe", "pipe"], signal: ctx.signal },
    )
    const out: Buffer[] = []
    let err = ""
    let partial = ""
    child.stdout.on("data", (b: Buffer) => out.push(b))
    child.stderr.on("data", (b: Buffer) => {
      partial += b.toString()
      const lines = partial.split("\n")
      partial = lines.pop() ?? ""
      for (const line of lines) {
        if (line.startsWith("progress: ")) ctx.progress?.({ status: line.slice(10) })
        else if (line.startsWith("error: ")) err = line.slice(7)
      }
    })
    child.on("error", (e) => reject(new Error(ctx.signal?.aborted ? "stopped" : `ssh could not start: ${e.message}`)))
    child.on("close", (code) => {
      if (code === 0) return resolve(Buffer.concat(out).toString("utf8"))
      if (code === 255) return reject(new Error("the Tiny cannot be reached (home network or Tailscale on? `ssh agents-tiny help` to test)"))
      reject(new Error(err || `the Tiny's job failed (exit ${code})`))
    })
    child.stdin.end(input ?? "")
  })
}

// Runs the laptop's `studio` command: its report, and the pictures it brought back.
function studio(args: string[], script: string, cwd: string, ctx: Ctx): Promise<any[]> {
  return new Promise((done, reject) => {
    const child = spawn(join(homedir(), ".local/bin/studio"), args, { cwd, stdio: ["pipe", "pipe", "pipe"], signal: ctx.signal })
    let out = ""
    let err = ""
    let partial = ""
    child.stdout.on("data", (b: Buffer) => (out += b.toString()))
    child.stderr.on("data", (b: Buffer) => {
      partial += b.toString()
      const lines = partial.split("\n")
      partial = lines.pop() ?? ""
      for (const line of lines) {
        if (line.startsWith("progress: ")) ctx.progress?.({ status: line.slice(10) })
        else err += line + "\n"
      }
    })
    child.on("error", (e) =>
      reject(new Error(ctx.signal?.aborted ? "stopped" : `studio could not start (bash ~/dotfiles/scripts/setup-agents.sh links it): ${e.message}`)))
    child.on("close", (code) => {
      if (code !== 0 && code !== 1) return reject(new Error((err + partial).trim() || `studio failed (exit ${code})`))
      const paths = [...out.matchAll(/^preview: (.+)$/gm)].map((m) => m[1])
      const root = paths[0]?.match(/^.*\/studio-preview-[^/]+/)?.[0]
      const text = out.replace(/^preview: .*\n?/gm, "").trim()
      // The sheet shows every page: send it first, then single pages, 8 pictures and 8 MB at most.
      const pngs = paths.filter((p) => p.toLowerCase().endsWith(".png"))
      pngs.sort((a, b) => Number(b.endsWith("-sheet.png")) - Number(a.endsWith("-sheet.png")))
      const pictures: any[] = []
      let bytes = 0
      for (const p of pngs.slice(0, 8)) {
        const data = readFileSync(p)
        if ((bytes += data.length) > 8_000_000) break
        pictures.push({ type: "file", uri: `data:image/png;base64,${data.toString("base64")}`, mime: "image/png", name: basename(p) })
      }
      if (root) rmSync(root, { recursive: true, force: true })
      const note = paths.length ? `\n${pictures.length} of ${paths.length} preview picture(s) attached` : ""
      done([{ type: "text", text: text + note }, ...pictures])
    })
    child.stdin.on("error", () => {}) // studio refused before reading the script: its message says why
    child.stdin.end(script)
  })
}

// Keeps whole pages up to MAX_CHARS and says how to get the rest.
function cut(md: string): string {
  if (md.length <= MAX_CHARS) return md
  const marks = [...md.matchAll(/^<!-- page (\d+) -->$/gm)]
  const last = marks.filter((m) => (m.index ?? 0) < MAX_CHARS).pop()
  const total = marks.length ? marks[marks.length - 1][1] : "?"
  if (!last || last === marks[0]) return md.slice(0, MAX_CHARS) + "\n\n[cut: the document is longer than this tool returns at once]"
  const next = Number(last[1])
  return md.slice(0, last.index) + `\n\n[cut before page ${next} of ${total}: call doc_read again with pages "${next}-${total}"]`
}

export default Plugin.define({
  id: "tiny",
  setup: async (ctx) => {
    await ctx.tool.transform((editor) => {
      editor.add({
        name: "doc_read",
        description:
          "Read a public document (PDF, Word, PowerPoint, Excel, web page, image) into Markdown, on the home server. " +
          "Use it for PDFs and Office files, which webfetch cannot read. Each page starts with <!-- page N --> for citing. " +
          "Slow on purpose: a 60-page paper takes several minutes, equations about 25 s each, bad scans about 90 s a page. " +
          "Long results are cut at a page boundary; ask for the rest with pages.",
        input: {
          type: "object",
          properties: {
            url: { type: "string", description: "http(s) URL of the public document" },
            pages: { type: "string", description: "PDF pages to read, e.g. 1-20 (default: all)" },
            formulas: { type: "string", enum: ["on", "off"], description: "equations as LaTeX (default on; off is much faster)" },
            vlm: { type: "string", description: "vision model: auto (default: only for scans the OCR reads badly), off, or pages such as 3,7-9" },
          },
          required: ["url"],
          additionalProperties: false,
        },
        execute: async (input: any, context: Ctx) => {
          const args = ["read"]
          if (input.pages) args.push("--pages", String(input.pages))
          if (input.formulas) args.push("--formulas", String(input.formulas))
          if (input.vlm) args.push("--vlm", String(input.vlm))
          args.push(String(input.url))
          return { content: cut(await onTiny(args, undefined, context)) }
        },
      })
      editor.add({
        name: "python_run",
        description:
          "Run a Python script on the home server, in a sealed container: no network, no files, 1 CPU, 1 GB, 120 s. " +
          "numpy, pandas, scipy and matplotlib are installed. Put the data in the script. Returns stdout, stderr and the exit code.",
        input: {
          type: "object",
          properties: { code: { type: "string", description: "the whole Python script" } },
          required: ["code"],
          additionalProperties: false,
        },
        execute: async (input: any, context: Ctx) => ({ content: await onTiny(["python"], String(input.code), context) }),
      })
      editor.add({
        name: "studio_run",
        description:
          "Make or change files on the home server: PowerPoint, Excel, Word, PDF, charts, web pages and React apps, 3D, " +
          "conversions. Load the skill `studio` first: it lists the tools and the rules. The script runs in a sealed container " +
          "(no network, 15 min), finds the inputs in in/, writes results to out/ and pictures for you to check to out/preview/.",
        input: {
          type: "object",
          properties: {
            script: { type: "string", description: "the whole script" },
            lang: { type: "string", enum: ["py", "mjs", "sh"], description: "Python, Node (ES module) or bash" },
            inputs: { type: "array", items: { type: "string" }, description: "files or folders to send; each is in/<its name>" },
            output_dir: { type: "string", description: "folder for the results (default: outputs)" },
            replace: { type: "boolean", description: "replace files of the same name (default: save as NAME_v02)" },
          },
          required: ["script", "lang"],
          additionalProperties: false,
        },
        execute: async (input: any, context: Ctx) => {
          const base = realpathSync(ctx.location.directory)
          // The same questions OpenCode asks for its own read and edit tools, on real paths.
          const allow = async (action: string, path: string, suffix: string) => {
            const inside = path === base || path.startsWith(base + "/")
            const ask = (a: string, resource: string) =>
              ctx.permission.assert({
                sessionID: context.sessionID, agent: context.agent,
                source: { type: "tool", messageID: context.messageID, id: context.id },
                action: a, resources: [resource],
              })
            if (!inside) await ask("external_directory", (suffix ? path : dirname(path)) + "/*")
            await ask(action, (inside ? relative(base, path) || "." : path) + suffix)
          }
          const real = (p: string) => {
            try {
              return realpathSync(resolve(base, p.replace(/^~(?=\/|$)/, homedir())))
            } catch {
              throw new Error(`no such file or folder: ${p}`)
            }
          }
          const args = ["-", "--lang", String(input.lang)]
          for (const p of input.inputs ?? []) {
            const path = real(String(p))
            await allow("read", path, statSync(path).isDirectory() ? "/*" : "")
            args.push(`--input=${path}`)
          }
          const out = real(String(input.output_dir ?? "outputs"))
          await allow("edit", out, "/result")
          args.push(`--output=${out}`)
          if (input.replace) args.push("--force")
          return { content: await studio(args, String(input.script), base, context) }
        },
      })
    })
  },
})
