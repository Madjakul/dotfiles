// agents/openrouter/plugins/searxng.ts: OpenCode web search through your own SearXNG.
// Installed in ~/.config/opencode/plugins/ by scripts/setup-openrouter.sh; chosen by
// "websearch": { "provider": "searxng" } in agents/opencode.jsonc.
//
// The address is read at run time from ~/.config/homelab/env (HOMELAB_DOMAIN), so it
// is in no file of this repository and never in a message the model sees.
import { readFileSync } from "node:fs"
import { homedir } from "node:os"
import { join } from "node:path"
import { Plugin } from "@opencode/plugin"

const GAP_MS = 1500
const TIMEOUT_MS = 20_000
const MAX_RESULTS = 10

function baseURL(): string {
  let text = ""
  try {
    text = readFileSync(join(homedir(), ".config/homelab/env"), "utf8")
  } catch {
    throw new Error("SearXNG: ~/.config/homelab/env is missing")
  }
  const domain = text.match(/^HOMELAB_DOMAIN=["']?([A-Za-z0-9.-]+)["']?\s*$/m)?.[1]
  if (!domain) throw new Error("SearXNG: HOMELAB_DOMAIN is not set")
  return `https://search.${domain}`
}

// One search at a time, spaced out: several agents share my home address, and
// search engines block an address that asks too fast.
let last: Promise<unknown> = Promise.resolve()
function queued<T>(job: () => Promise<T>): Promise<T> {
  const run = last.then(job, job)
  last = run.then(
    () => new Promise((r) => setTimeout(r, GAP_MS)),
    () => new Promise((r) => setTimeout(r, GAP_MS)),
  )
  return run
}

// Error messages reach the model, so they never contain the address.
export async function search(query: string, signal: AbortSignal, base = baseURL()) {
  const params = new URLSearchParams({ q: query, format: "json" })
  let response: Response
  try {
    response = await fetch(`${base}/search?${params}`, {
      redirect: "manual",
      signal: AbortSignal.any([signal, AbortSignal.timeout(TIMEOUT_MS)]),
    })
  } catch {
    throw new Error("SearXNG: no answer (home network or Tailscale on?)")
  }
  if (response.status === 403) throw new Error("SearXNG: 403 (JSON format off, or address not allowed)")
  if (!response.ok) throw new Error(`SearXNG: HTTP ${response.status}`)
  const data = (await response.json().catch(() => undefined)) as any
  if (!Array.isArray(data?.results)) throw new Error("SearXNG: the answer is not JSON results")
  if (data.results.length === 0 && data.unresponsive_engines?.length)
    throw new Error("SearXNG: no result, and some engines did not answer")
  return data.results
    .filter((r: any) => typeof r.url === "string" && /^https?:\/\//.test(r.url))
    .slice(0, MAX_RESULTS)
    .map((r: any) => {
      const published = r.publishedDate ? Date.parse(r.publishedDate) : NaN
      return {
        url: r.url,
        title: typeof r.title === "string" ? r.title : r.url,
        content: typeof r.content === "string" ? r.content : "",
        time: Number.isFinite(published) ? { published } : {},
      }
    })
}

export default Plugin.define({
  id: "searxng",
  setup: async (ctx) => {
    await ctx.websearch.transform((editor) => {
      editor.add({
        id: "searxng",
        name: "SearXNG (home)",
        execute: (input, { signal }) => queued(() => search(input.query, signal)),
      })
    })
  },
})
