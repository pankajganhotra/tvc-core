# tvc-site deploy from zenbook (Vercel CLI)

Fallback for `redeploy-site.yml` when GitHub Actions can't run. `tvc-site-deploy` deploys a clean clone of
tvc-site `main` to production when the last tvc-core commit touching `apps/` or `shared/` (or tvc-site `main`)
changes, then checks that `app-ads.txt` returns 200. Use `--force` to deploy anyway. Paths are pinned to `/home/user`,
so Paperclip agents with a different `HOME` can run it.

Install: copy `tvc-site-deploy` to `~/.local/bin/`, the units to `~/.config/systemd/user/`, then
`systemctl --user enable --now tvc-site-deploy.timer` (checks every 10 min).
