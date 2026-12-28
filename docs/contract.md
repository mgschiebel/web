# `web` contract

Reusable server-side web building blocks in pure Blood. MIT. Consumed as
`blood pkg add github:mgschiebel/web@vX.Y.Z`.

## Boundary: what `web` is not

The official Blood packages already own the protocol layer, and `web` does not duplicate them:

| Concern | Owner | `web`'s role |
| --- | --- | --- |
| Escaping, sealed `Html`/`Url`/`Css`, attributes | `pkg/html` | uses them; never escapes by hand |
| HTTP/1.1+2, routing, `App` service, `Response`, form decoding, cookies (incl. signed), SSE frames, static files | `pkg/http` | uses them; no second router, cookie jar or SSE writer |
| Constant-time compare | `std.crypto.ct_eq` | `web.auth.token_eq` delegates to it |
| Signatures, keys, WebAuthn verification, TLS | official Blood packages, behind caller-supplied `Signer`/`Verifier` | interfaces only; no keys, no crypto of its own |
| Session/challenge persistence | the consumer's `Store`/`ChallengeStore` implementation | interfaces only; in-memory fixtures for tests |
| Application/story logic | consumers (`skaldsaga.*`) | none |

So `web` is the thin *application-composition* layer above them: page shells, form validation
shaping, session and auth **state** helpers.

## v0.1.0 — pages (`namespace web`)

```blood
pub fn text(s: str) -> html.Html                       // html.escape_text into trusted markup
pub fn render_page(title: str, move body: html.Html,
                   lang: str = "en", head: html.Html = html.Html.empty()) -> html.Html
```

`title`/`lang` are escaped; `head`/`body` are trusted `Html` (viewport, description, links,
JSON-LD go in `head`). Serving stays in `pkg/http`:

```blood
http.Response.html(200, web.render_page(title, move body))
// test-side, no socket:
provide { MyApp, http.Call.Loopback } { http.call(.Get, "/") }
```

## v0.2.0 — forms (`namespace web.form`)

```blood
@derive(std.Json, Eq, Show)
pub struct FieldError { pub field: str, pub code: str, pub message: str }
pub struct Errors { /* items */ }
pub fn Errors.new() -> Errors
pub fn Errors.add(mut e: Errors, move maybe: Option<FieldError>)   // no-op when passing
pub fn Errors.is_empty(e: Errors) -> bool
pub fn Errors.len(e: Errors) -> u64
pub fn Errors.items(e: Errors) -> [FieldError]                     // for rendering a page
pub fn Errors.response(move e: Errors) -> http.Response            // 422 JSON {"errors":[...]}

// checks over http.Form.parse output; `code` is stable, `message` is the caller's UI text
pub fn required(pairs: [(str, str)], field: str, message: str) -> Option<FieldError>   // "required"
pub fn max_chars(pairs: [(str, str)], field: str, max: u64, message: str) -> Option<FieldError> // "too_long", Unicode scalars
pub fn one_of(pairs: [(str, str)], field: str, allowed: [str], message: str) -> Option<FieldError> // "not_allowed"
```

Parsing/decoding stay in `http.Form`; `web.form` only validates decoded values. Messages are
caller-supplied so UI text (and i18n) lives in the consumer.

## v0.2.0 — sessions (`namespace web.session`)

```blood
@derive(Eq, Show)
pub struct Session { pub id: str, pub data: str, pub expires_at: u64 }
pub fn Session.new(move id: str, move data: str, now: u64, ttl: u64) -> Session  // saturates
pub fn Session.expired(s: Session, now: u64) -> bool

pub service Store {                       // the caller's storage
    fn load(id: view str, now: u64) -> Option<Session>
    fn save(session: Session)
    fn delete(id: view str)
}

pub struct CookieConfig {                 // name/path/secure/http_only/same_site
    pub name: str = "sid", pub path: str = "/", pub secure: bool = true,
    pub http_only: bool = true, pub same_site: http.SameSite = http.SameSite.Lax
}
pub fn CookieConfig.read(c: CookieConfig, header: view str) -> Option<str>
pub fn CookieConfig.set_cookie(c: CookieConfig, id: view str, max_age: Option<u64>) -> Option<str>
pub fn CookieConfig.clear_cookie(c: CookieConfig) -> Option<str>

pub layer MemStore: Store                 // tests/fixtures only: in-memory, expiry on load
```

Clock is caller-supplied epoch seconds; there is no `std.sys.Clock` use. Cookie formatting,
validation and signing stay in `http.Cookie` (`sign`/`verify` for opaque ids if the consumer
wants them). `data` is opaque: encrypt or serialize it in the consumer.

## v0.2.0 — auth state (`namespace web.auth`)

```blood
@derive(Eq, Show)
pub struct Challenge { pub id: str, pub purpose: str, pub data: str, pub expires_at: u64 }
pub fn Challenge.new(move id: str, move purpose: str, move data: str, now: u64, ttl: u64) -> Challenge
pub fn Challenge.expired(c: Challenge, now: u64) -> bool

pub service ChallengeStore { fn take(id: view str) -> Option<Challenge>; fn put(challenge: Challenge) }
pub fn take_challenge(id: view str, purpose: str, now: u64) -> Option<Challenge> needs { ChallengeStore }

pub service Signer   { fn sign(payload: view str) -> str }
pub service Verifier { fn verify(payload: view str, signature: view str) -> bool }

pub fn token_eq(a: view str, b: view str) -> bool      // std.crypto.ct_eq

pub layer MemChallenges: ChallengeStore   // tests/fixtures only; `take` removes
```

Usage: the consumer's official crypto generates challenge/id entropy and implements
`Signer`/`Verifier`; `web` records the pending challenge (`purpose` scopes one ceremony, e.g.
`"webauthn.register"`, `"webauthn.authenticate"`, `"magic-link"`), and `take_challenge` enforces
single use, purpose and expiry. Magic links use the same lifecycle: `Challenge.data` carries the
claims, the token is the caller's signed payload.

## Integration (`integration_tests.blood`)

One `http.App` layer driven by `http.call` with no socket, composing all three modules:

- `GET /login` saves a visitor session, sets its cookie and stores a `"magic-link"` challenge.
- A failing form answers `422` JSON from `web.form` and consumes nothing; the challenge still works.
- The same challenge then signs in once (`302` + `Location`/refreshed `Set-Cookie`), and the
  session payload changes in the provided `Store`.
- A replay answers `422` with `"code":"challenge"` (single use), and a live challenge without a
  session cookie answers `422` with `"code":"session"`.

## Verified consumption

`v0.2.0` was fetched as `.Git { url: ..., tag: "v0.2.0" }` from a separate package (not a workspace
member), with grants rooted at `web` as printed by `blood pkg add`; a consumer `http.App` using
`render_page`, `session.Store` and `MemStore` passed `blood check` and `blood test`. See
[`consumers.md`](consumers.md) for the manifest shape that works — `via` starts at `web`, not
`http`.

## Not planned

Second router, second SSE writer, own cookie jar, template language, own HTML escaping, key
storage, signature implementation, storage backends. Add one only with a written reason and a
test that shows `pkg/http`/`pkg/html` cannot do it.

## Rules for this repo

- Deliverable is Blood only: `.blood` sources plus `package.blood`/`package.lock`. Test/docs/CI
  scripts are outside the purity rule.
- Dependencies only official Blood packages or `github.com/mgschiebel` pure-Blood repos, added
  with `blood pkg add`. Toolchain pinned to `0.0.25`.
- `caps`/`grants` mirror `http`'s declared capabilities (required to grant to it); `web`'s own
  functions need no host access and take no storage or secrets.
- Every change: `blood check`, `blood test`, `blood lint` (see `scripts/check.sh`).
- `purity.config.blood` declares `ignore: ["scripts/"]` (build scripts are not deliverable);
  `purity .` passes all four rules and must keep passing.
