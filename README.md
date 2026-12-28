# web

Reusable server-side web building blocks in pure Blood: pages, form validation, sessions and auth
state. Built on the official `pkg/html` and `pkg/http`; no second router, cookie jar, SSE writer or
escaper.

```blood
http.Response.html(200, web.render_page("Notes", web.text(user_input)))
```

```blood
// package.blood — `blood pkg add github:mgschiebel/web@v0.2.0` prints this shape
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
```

- `web.text`, `web.render_page` — escaped text and a complete document.
- `web.form` — `required`/`max_chars`/`one_of` over `http.Form.parse` fields, `Errors` collector,
  `422` JSON response.
- `web.session` — `Session` expiry, cookie config over `http.Cookie`, caller-provided `Store`,
  `MemStore` fixture.
- `web.auth` — single-use, purpose-bound `Challenge` over a caller-provided `ChallengeStore`,
  `token_eq` (`std.crypto.ct_eq`), and `Signer`/`Verifier` interfaces; no keys, no crypto in `web`.

Consuming it: [`docs/consumers.md`](docs/consumers.md). Boundary against `pkg/html`/`pkg/http` and
the full surface: [`docs/contract.md`](docs/contract.md). Local checks: `scripts/check.sh` (Blood
`0.0.25`).

Status: pre-alpha, part of the pure-Blood Skaldsaga ecosystem. Tag `v0.2.0` is verified from an
external consumer package.

License: MIT (see LICENSE).
