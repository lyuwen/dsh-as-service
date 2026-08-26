# AGENTS.md

## What this repo is

`dsh-as-service` is a one-shot installer for running the DeepSeek Harness Web UI
(`dsh web`) as a systemd **user** service. It is designed to be cloned and run
on any machine that has `dsh` installed. The canonical location is
`https://github.com/lyuwen/dsh-as-service`.

Files:

- `dsh-web.service` — generic unit template. `ExecStart=/path/to/dsh web` is a
  placeholder; **never** commit a machine-specific path into this file.
- `install.sh` — finds the real `dsh` binary, renders `dsh-web.service` with
  its path into `~/.config/systemd/user/`, and enables + starts the service.
  `./install.sh --uninstall` reverses it.
- `README.md` — user-facing install/usage docs.

## Task: install this repo

Trigger phrases from the user: "install github.com/lyuwen/dsh-as-service",
"install dsh-as-service", "install dsh web as a service", "set up the dsh web
service", or similar. Do the following:

1. **Obtain the repo.** If `dsh-as-service` is not already present, clone it:
   `git clone https://github.com/lyuwen/dsh-as-service` (into the current
   workspace unless the user says otherwise).
2. **Check prerequisites.** Run `command -v dsh`. If it is missing, install
   the CLI: `npm install -g @deepseek-ai/dsh`, then re-check.
3. **Install.** Run `./install.sh` from the repo root. This is the intended
   behavior of the task — it writes to the live user systemd config and starts
   the service; do not treat that as something to ask about. The script
   resolves the template path relative to itself, so it also works when run
   from another cwd.
4. **Decide on linger.** `loginctl enable-linger "$USER"` keeps the service
   running after logout / without a login session. If the user wants the Web
   UI available headless or after logout, run it; otherwise tell the user it
   is available.
5. **Verify.** All of:
   - `systemctl --user is-active dsh-web` prints `active`;
   - `systemctl --user status dsh-web --no-pager` shows the process running;
   - `journalctl --user -u dsh-web -n 50 --no-pager` shows no fatal errors;
   - `curl -fsS http://127.0.0.1:3080` responds (the web UI's default port;
     the user may have overridden it via `ctx.webStartup.port`).
6. **Report.** Give the user the UI URL, the fact that it auto-starts at login,
   and the management commands (`systemctl --user restart dsh-web`,
   `journalctl --user -u dsh-web -f`).

## Failure handling

- `install.sh` says `'dsh' not found` — `command -v dsh` is empty. This often
  happens in non-login/agent tool shells even though the user's login shell
  has `dsh` (npm's global bin is not on the tool shell's PATH). `install.sh`
  already falls back to common locations (`~/.npm-global/bin/dsh`, npm's
  global prefix, `~/.local/bin/dsh`, pnpm's bin, `/usr/local/bin/dsh`). If it
  still fails, locate the binary yourself (e.g. `ls ~/.npm-global/bin/dsh`)
  and either export its dir on PATH or install `@deepseek-ai/dsh`, then rerun.
- The service starts then immediately exits — read the journal
  (`journalctl --user -u dsh-web -n 100 --no-pager`). The usual cause is a
  wrong `ExecStart` path; re-run `install.sh` after fixing PATH.
- systemd user services are unavailable (no systemd, e.g. containers/WSL
  without systemd) — do not force it. Report that the target has no systemd
  user bus and offer to run `dsh web` directly instead.
- Port 3080 is already in use — note it and check what the web profile
  actually bound.

## Rules

- Never edit `dsh-web.service` in this repo with a machine-specific path —
  `install.sh` substitutes the path at install time on the target machine.
- Never run `install.sh` unless the user asked to install: it mutates live
  systemd state (writes a unit file, daemon-reload, enable --now).
- Uninstall: `./install.sh --uninstall` (stops, disables, removes the unit).
