# web

Reusable server-side web building blocks in pure Blood: page shells now; session/auth state
helpers next. Built on the official `pkg/html` and `pkg/http`; no second router, cookie jar,
SSE writer or escaper.

```blood
http.Response.html(200, web.render_page("Notes", web.text(user_input)))
```

```sh
blood pkg add github:mgschiebel/web@v0.1.0
```

- `web.text`, `web.render_page` — escaped text and a complete document.
- `web.form` — `required`/`max_chars`/`one_of` checks over `http.Form.parse` fields, `Errors`
  collector, and a `422` JSON response.
- `web.session` — `Session` records with expiry, cookie config over `http.Cookie`, a caller-provided
  `Store` service, and an in-memory `MemStore` for tests.
- `web.auth` — `Challenge` bookkeeping (single use, purpose, expiry) over a caller-provided
  `ChallengeStore`, `token_eq` (delegates to `std.crypto.ct_eq`), and `Signer`/`Verifier`
  interfaces; `web` holds no keys and implements no crypto.

Scope, boundary against `pkg/html`/`pkg/http`, and the planned session/auth surface are in
[`docs/contract.md`](docs/contract.md). Local checks: `scripts/check.sh` (Blood `0.0.25`).

Status: pre-alpha scaffold, part of the pure-Blood Skaldsaga ecosystem.

License: MIT (see LICENSE).
