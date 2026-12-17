// agents/openrouter/plugins/guard.ts: refuses web fetches to local addresses.
// Installed in ~/.config/opencode/plugins/ by scripts/setup-openrouter.sh.
//
// The webfetch denials in agents/opencode.jsonc and in the agents match the start of the
// URL. They cannot anchor on the end of a host name (".local") and miss odd spellings
// (http://user@10.0.0.1/, IPv6 forms). This hook parses the URL and denies those too.
// OpenCode calls it after the configured rules, for every "allow" or "ask"; a configured
// "deny" is final and never reaches it, so the hook can only add denials.
//
// Not covered, here or in the config: a public name that resolves to a local address, and
// a public page that redirects to one.
import { Plugin } from "@opencode/plugin"

const LOCAL_SUFFIXES = [".localhost", ".local", ".lan", ".internal", ".home.arpa", ".ts.net"]

function ipv4Local(host: string): boolean {
  const m = host.match(/^(\d+)\.(\d+)\.(\d+)\.(\d+)$/)
  if (!m) return false
  const [a, b] = [Number(m[1]), Number(m[2])]
  return (
    a === 0 ||
    a === 10 ||
    a === 127 ||
    (a === 169 && b === 254) ||
    (a === 172 && b >= 16 && b <= 31) ||
    (a === 192 && b === 168) ||
    (a === 100 && b >= 64 && b <= 127)
  )
}

function ipv6Local(host: string): boolean {
  if (!host.includes(":")) return false
  if (host === "::" || host === "::1") return true
  if (/^f[cd]/.test(host) || /^fe[89ab]/.test(host)) return true // unique local, link-local
  // An IPv4 address written as IPv6 (::ffff:a.b.c.d, which URL turns into ::ffff:xxxx:yyyy).
  const mapped = host.match(/^::ffff:([0-9a-f]{1,4}):([0-9a-f]{1,4})$/)
  if (mapped) {
    const hi = parseInt(mapped[1], 16)
    const lo = parseInt(mapped[2], 16)
    return ipv4Local(`${hi >> 8}.${hi & 255}.${lo >> 8}.${lo & 255}`)
  }
  return false
}

// True for a URL whose host is local, and for anything that is not a plain http(s) URL.
export function isLocal(raw: string): boolean {
  let url: URL
  try {
    url = new URL(raw)
  } catch {
    return true
  }
  if (url.protocol !== "http:" && url.protocol !== "https:") return true
  // URL lowercases the host and turns 2130706433, 0x7f.1 and the like into 127.0.0.1.
  const host = url.hostname.replace(/^\[|\]$/g, "").replace(/\.$/, "")
  if (host === "localhost" || (!host.includes(".") && !host.includes(":"))) return true
  if (LOCAL_SUFFIXES.some((s) => host.endsWith(s))) return true
  return ipv4Local(host) || ipv6Local(host)
}

export default Plugin.define({
  id: "guard",
  setup: async (ctx) => {
    await ctx.permission.hook("evaluate", (event) => {
      if (event.action !== "webfetch") return
      if (event.resources.some(isLocal)) {
        event.effect = "deny"
        event.message = "Local and private addresses may not be fetched."
      }
    })
  },
})
