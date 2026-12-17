// agents/openrouter/plugins/tiny.ts: two tools that run on the Tiny, never on this computer.
// Installed in ~/.config/opencode/plugins/ by scripts/setup-openrouter.sh.
//
//   doc_read     a public PDF, Office file, web page or image -> Markdown. The Tiny downloads
//                it itself (refusing local addresses, redirects included), converts it in a
//                container with no network, and deletes it.
//   python_run   a Python script, run in a container with no network and no files of yours.
//
// Both go through one SSH host, `agents-tiny`, whose key can run nothing else (its
// authorized_keys line forces the command). The host is written into ~/.ssh/config.d/homelab
// by scripts/setup-homelab.sh; the key is made by scripts/new-device-keys.sh.
// Which agent may use which tool is set in the agents' files (permissions doc_read and
// python_run). The Tiny's side, and why each limit: the homelab guide.
import { spawn } from "node:child_process"
import { Plugin } from "@opencode/plugin"

const HOST = "agents-tiny"
const MAX_CHARS = 200_000 // about 50k tokens; longer results are cut at a page boundary

function quote(arg: string): string {
  return `'${arg.replace(/'/g, `'\\''`)}'`
}

type Ctx = { signal?: AbortSignal; progress?: (p: { status: string }) => unknown }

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
    })
  },
})
