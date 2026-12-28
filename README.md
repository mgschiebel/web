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

- `web.text(str) -> html.Html` — escapes user data for HTML text.
- `web.render_page(title, move body, lang, head) -> html.Html` — complete document; `title` and
  `lang` escaped, `head`/`body` trusted.

Scope, boundary against `pkg/html`/`pkg/http`, and the planned session/auth surface are in
[`docs/contract.md`](docs/contract.md). Local checks: `scripts/check.sh` (Blood `0.0.25`).

Status: pre-alpha scaffold, part of the pure-Blood Skaldsaga ecosystem.

License: MIT (see LICENSE).
