# monitorix-dark

A dark theme and a period-shortcut bar for [Monitorix](https://www.monitorix.org/).
Nothing in Monitorix's own code is patched: it adds a few static files and one config snippet.

- `dark.html`: a page with a top iframe (buttons) and a main iframe (Monitorix CGI, dark theme)
- Buttons: **1h, 6h, 24h, 48h, 1 week, 1 month, 1 year**, plus a custom "N hour/day/week/month/year" box
- `dark.css`: dark restyling of the Monitorix page (cards, accent colors)
- `50-dark-theme.conf`: a `dark` entry in Monitorix's `<theme>` so the graph PNGs are dark too

## Requirements

- Monitorix 3.x with its built-in HTTP server (default `:8080`), or any web server serving Monitorix's `base_dir`
- `enable_hourly_view = y` in `monitorix.conf` (needed for the 1h button)
- `include_dir` set in `monitorix.conf` (Debian default: `/etc/monitorix/conf.d`)
- root access to install

## Install

```sh
git clone https://github.com/seefood/monitorix-dark.git
cd monitorix-dark
sudo ./install.sh --dry-run   # optional: show what would happen
sudo ./install.sh
```

The script reads `base_dir` and `include_dir` from `/etc/monitorix/monitorix.conf` (use `-c FILE` for another path),
copies the files, and restarts the `monitorix` systemd unit (the theme is only read at daemon start).
It is safe to re-run.

Then open `http://<host>:8080/monitorix/dark.html` (over an SSH tunnel: `ssh -L 8080:localhost:8080 host`).

## nginx (serve it at `/monitorix`)

If Monitorix sits behind nginx, make the bare `https://example.com/monitorix` open the dark page
(the old `/monitorix-cgi/monitorix.cgi?...` URLs keep working). Add to your `server { }` block,
beside the usual `location /monitorix { proxy_pass http://127.0.0.1:8080/monitorix; ... }`:

```nginx
location = /monitorix {
    return 302 /monitorix/;
}
location = /monitorix/ {
    include proxy_params;
    proxy_pass http://127.0.0.1:8080/monitorix/dark.html;
}
```

Then `sudo nginx -t && sudo systemctl reload nginx`. The same snippet is in `nginx/monitorix-dark.conf`.

Notes:
- The redirect to `/monitorix/` (trailing slash) is needed so the page's relative `dark-bar.html` iframe resolves.
- The existing `location /monitorix` block also matches `/monitorix-cgi/...` (nginx prefix match), which the main iframe uses.
  If your setup routes the CGI differently, edit the URL in `www/dark-bar.html`.
- **TLS terminated upstream?** Monitorix then builds `http://` URLs for the CSS and PNGs, and the browser blocks
  them as mixed content (unstyled white page). Install `conf.d/51-https-url.conf.example` as
  `51-https-url.conf` in `include_dir` (sets `https_url = y`) and restart Monitorix.
- Apply the same authentication/IP restrictions as the stock page; the data is identical.
- Without nginx, just use `http://<host>:8080/monitorix/dark.html`.

## Uninstall

```sh
sudo ./install.sh --uninstall
```

`theme_color` is never changed, so the stock page keeps working throughout.

## Customize

- **Buttons**: edit the `PRESETS` list in `www/dark-bar.html`, then re-run `install.sh`.
  Values are `<N><hour|day|week|month|year>`.
- **One graph only**: `dark.html?graph=_system1` (default `all`).
- **Link to a period**: `dark.html#6hour`.
- **Colors**: `www/css/dark.css` (page) and `conf.d/50-dark-theme.conf` (graph PNGs).

## Limitations

- Monitorix only supports "the last N units". A window like "48 to 24 hours ago" is not possible without patching its modules.
- The page assumes the CGI is at `/monitorix-cgi/monitorix.cgi` and `mode=localhost`.
- The files live in Monitorix's `base_dir`; package upgrades normally leave unowned files alone,
  but if `dark.html` or `dark.css` goes missing after an upgrade, re-run `install.sh`.

## License

[CC0 1.0 Universal](LICENSE): public domain dedication, do whatever you like. Monitorix itself is GPL-2.0-or-later.
