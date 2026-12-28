# Consuming `web`

Verified against toolshed `blood 0.0.25` from a separate package (not a workspace member), fetching
the tag over HTTPS.

## 1. Manifest

`web` is a library: it needs no host access itself, but it re-exports a dependency on `pkg/http`,
whose capabilities must fit your package's `caps` ceiling. Declare `web` and the grants rooted at
it (`blood pkg add github:mgschiebel/web@v0.2.0` prints exactly these lines):

```blood
Package {
    name: "app"
    version: "0.1.0"
    deps: [
        Dep { name: "web", source: .Git { url: "https://github.com/mgschiebel/web.git", tag: "v0.2.0" },
              caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
    ]
    grants: [
        Grant { via: ["web", "http"], caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Grant { via: ["web", "http", "schedule"], caps: [.Clock] }
        Grant { via: ["web", "http", "tls"], caps: [.Fs] }
        Grant { via: ["web", "http", "tls.io"], caps: [.Fs, .Net] }
    ]
}
```

```sh
blood pkg add github:mgschiebel/web@v0.2.0   # writes the same lines above
blood pkg lock
```

Grant `via` starts at `web`, not `http`. A consumer that also adds `http` directly needs its own
`Grant { via: ["http", "schedule"] ... }` set as well — but `web` already covers the `http` types
you need (`http.App`, `http.Response`, `http.Form`, `http.Cookie`), so add `web` alone.

## 2. Effects

`web`'s own functions are pure. The store interfaces are services you provide:

```blood
layer App: http.App needs { web.session.Store, web.auth.ChallengeStore } {
    fn routes(mut b: http.RouterBuilder) fails { http.RouteConflict } {
        b.add(.Get, "/login", 0)?
        b.add(.Post, "/login", 1)?
    }

    fn handle(mut req: http.Request) -> http.Response { /* see below */ }
}
```

- Free functions such as `web.auth.take_challenge(...)` declare `needs { web.auth.ChallengeStore }`.
- A layer declares every effect once on its header; layer ops cannot each write `needs`.
- Tests and `main` provide the real backend; `web.session.MemStore` / `web.auth.MemChallenges` are
  single-process fixtures, and `http.Call.Loopback` drives an `http.App` without a socket.

```blood
test "route answers" {
    provide { App, web.session.MemStore, web.auth.MemChallenges, http.Call.Loopback } {
        let resp = http.call(.Get, "/login")
        assert resp.status == 200
    }
}
```

## 3. Handler skeleton

```blood
// GET /login: issue a challenge, set the session cookie, render the form
let config = web.session.CookieConfig {}
web.session.Store.save(web.session.Session.new(sid, "guest", now, 600))
web.auth.ChallengeStore.put(web.auth.Challenge.new(challenge, "magic-link", claims, now, 300))
let answer = http.Response.html(200, web.render_page("Sign in", move page))
answer.with_header("Set-Cookie", config.set_cookie(sid, Option.Some(600)) ?? "")

// POST /login: validate, then consume the challenge once
let pairs = http.Form.parse(std.text.from_utf8_slice(http.Request.body_bytes(req)) ?? "")
let errors = web.form.Errors.new()
errors.add(web.form.required(pairs, "email", "Email is required"))
if !errors.is_empty() { return errors.response() }        // 422 {"errors":[...]}
if web.auth.take_challenge(id, "magic-link", now) is .None { /* 422, code "challenge" */ }
```

Rules the contracts rely on:

- `Store.load` must answer `None` for unknown/expired ids; `ChallengeStore.take` must remove.
- Clock is caller-supplied epoch seconds; `web` never reads a clock.
- `Session.data` is opaque — serialize/encrypt in the consumer; `http.Cookie.sign`/`verify` sign ids
  if you want them tamper-evident.
- `web.render_page`'s `head`/`body` are trusted `Html`; route untrusted data through `web.text`.
- `web.auth` holds no keys: implement `web.auth.Signer`/`Verifier` with official Blood crypto.

## 4. Checks

`scripts/check.sh` in the `web` repo runs `blood check`, `blood test`, `blood lint`, and fails on
non-Blood deliverable sources or `std.crypto` use outside `token_eq`. Consumers only need their own
`blood check && blood test`.
