# `web` contract

Reusable server-side web building blocks in pure Blood. MIT. Consumed as
`blood pkg add github:mgschiebel/web@vX.Y.Z`.

## Boundary: what `web` is not

The official Blood packages already own the protocol layer, and `web` does not duplicate them:

| Concern | Owner | `web`'s role |
| --- | --- | --- |
| Escaping, sealed `Html`/`Url`/`Css`, attributes | `pkg/html` | uses them; never escapes by hand |
| HTTP/1.1+2, routing, `App` service, `Response`, forms decoding, cookies (incl. signed), SSE frames, static files | `pkg/http` | uses them; no second router, cookie jar or SSE writer |
| Application/story logic | consumers (`skaldsaga.*`) | none |
| Crypto, secrets, TLS | official Blood packages behind caller-supplied interfaces | none |

So `web` is the thin *application-composition* layer above them: page shells, and (later)
session/auth state helpers that are storage-agnostic and crypto-free.

## Implemented (v0.1.0)

```blood
namespace web

/// Escapes `s` for HTML text into trusted markup (delegates to html.escape_text).
pub fn text(s: str) -> html.Html

/// A whole document. `title` and `lang` are escaped; `head` and `body` are trusted.
/// `head` carries extra head markup (viewport, description, links, JSON-LD).
pub fn render_page(
    title: str,
    move body: html.Html,
    lang: str = "en",
    head: html.Html = html.Html.empty(),
) -> html.Html
```

Serving is the consumer's job and stays in `pkg/http`:

```blood
http.Response.html(200, web.render_page(title, move body))
// test-side, no socket:
provide { MyApp, http.Call.Loopback } { http.call(.Get, "/") }
```

## Planned (agree signatures before implementing)

- `web.session`: `SessionStore` as a `service` the caller provides (`load(id) -> Option<Session>`,
  `save(session, ttl)`, `delete(id)`), plus cookie-name/attribute config. Only an in-memory
  store ships, for tests/fixtures. No storage backend, no crypto.
- `web.auth`: passkey/WebAuthn and magic-link *state* helpers (challenge bookkeeping, one-time
  token lifecycle, constant-time compare hooks) that call caller-supplied `Signer`/`Verifier`
  services. No key storage, no signatures implemented here.
- `web.form`: validation and error-shaping over `pkg/http`'s decoded form fields; no parser.
- Rejected until proven needed: a second SSE writer, own cookie jar, own router, templating
  language, or any HTML escaping implementation.

## Rules for this repo

- Deliverable is Blood only: `.blood` sources plus `package.blood`/`package.lock`. Test/docs/CI
  scripts are outside the purity rule.
- Dependencies only official Blood packages or `github.com/mgschiebel` pure-Blood repos, added
  with `blood pkg add`. Toolchain pinned to `0.0.25`.
- `caps`/`grants` mirror `http`'s declared capabilities (required to grant to it); `web`'s own
  functions need no host access and take no storage or secrets.
- Every change: `blood check`, `blood test`, `blood lint` (see `scripts/check.sh`).
