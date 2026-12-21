# Dotfiles

Two profiles share one repo:

- **`arch/`** — the Hyprland desktop. Install with `./install.sh --profile arch`
  (always explicit, so it can never run by accident).
- **`headless/`** — Coder workspaces. Installed automatically by
  `coder dotfiles`, which runs `install.sh` on every workspace start.
- **`shared/`** — Neovim, zsh functions and options, the p10k prompt, and the
  git identity/aliases used by both.

## Coder setup

One-time, per workspace:

```
coder update <workspace> --parameter dotfiles_uri=https://github.com/rgarber11/dotfiles
```

`dotup` inside the workspace re-resolves the latest Neovim, difftastic,
fastfetch, and chafa releases, pulls the zsh plugins, and runs `herdr update`.
Every start otherwise touches the network only for apt to top up whatever
`/usr` lost on restart.

The Coder template owns CLIProxyAPI and the `gpt_code` launcher. Run
`ai-auth cli-proxy login` once per user to configure it; use
`ai-auth cli-proxy status` for diagnostics. This repo deliberately does not
install, configure, or supervise a second proxy in headless workspaces.

`headless/setup/47-acli.sh` installs the Atlassian CLI (`acli`) into
`~/.local/bin` from upstream's `latest` binary, with no sudo or apt repo, and
`dotup` re-downloads it. Each start then runs `acli jira auth login` from
`ATLASSIAN_CLI_SITE`, `ATLASSIAN_CLI_EMAIL` and `ATLASSIAN_CLI_API_TOKEN`,
piping the token on stdin, and skips the login when any of the three is unset.

T3 Code starts with the workspace: `headless/setup/60-t3code.sh` installs the
nightly `t3` (`t3@nightly`) into `~/.local` with npm, replacing a stable build
already there. Each start asks npm for the newest nightly and reinstalls when it
differs from the installed one, so a restart always serves the latest build; if
npm can't be reached, the installed build keeps running. It then runs
`t3 serve --host 0.0.0.0 --port 3773` detached, logging to
`~/.local/state/t3code/serve.log`. It does not use Tailscale or T3 Connect. Reach it through Coder: open port 3773 from the workspace's port list
in the dashboard, or run `coder port-forward <workspace> --tcp 3773:3773` and
use `http://localhost:3773`. Pair each browser once. Run `t3 pair` in the
workspace, then open `<that URL>/pair#token=<token>`, because the URL `t3 pair`
prints points at the pod IP. `dotup` upgrades `t3` to the newest nightly but
leaves a running server alone, so the new build takes over on the next
workspace start.

T3's preview browser runs without Chrome's sandbox in a workspace
(`T3CODE_SERVER_BROWSER_SANDBOX=0`, set in `60-t3code.sh` and `headless/zshenv`),
because the Talos nodes disable the user namespaces it needs. `t3 browser setup`
can't fix that: it only handles AppArmor, which the nodes don't run. A page that
exploits Chrome can reach whatever the workspace user can, so avoid pointing the
preview at untrusted sites. To turn the sandbox back on once the nodes allow user
namespaces, remove both settings and restart the T3 server.

Before the server starts, `headless/setup/55-t3code-providers.sh` adds a T3
Claude provider instance for each non-default profile that
`ai-auth claude list` shows as logged in, pointed at `~/.claude-<name>`. It
only adds missing instances, so renames and disables made in the T3 UI stick. A
deleted instance comes back on the next start, so disable it instead.

`headless/setup/65-t3code-projects.sh` adds every checkout in `~/workspace`
whose origin is a `PhoeniciaLabsOrg` repo as a T3 project: dsp-base, plus the
siblings when `clone_org_repos` is on. A detached waiter holds off until the
template's own setup is done (dsp-base checked out and
`~/.config/dsp/setup-running` gone), then adds them, logging to
`~/.local/state/t3code/projects.log`. A project removed in the T3 UI comes back
on the next start.

`monet` is a thin `claude-monet` wrapper with JetBrains Darcula pane colors.
The headless profile installs `monet` and its `claude` resume dispatcher into
`~/.local/bin`; `claude --resume <id>` checks the template-managed GPT store
and the Monet store before falling back to the default Claude store.

The `dsp-base` image ships a zsh setup of its own — powerlevel10k, the same five
plugins, and copies of `shared/zsh/{options,functions}.zsh` — sourced from
`/etc/zsh/zshrc`, so before `~/.zshrc`. `headless/setup/05-system-zsh.sh` drops
`~/.config/zsh/no-system-rc`, which makes it stand down and leaves this profile
in sole charge; without it every plugin would load twice. The profile stays
self-sufficient rather than layering onto the image's config, so `install.sh`
still produces a working shell on a plain Ubuntu box — the steps the image has
made redundant (terminfo, chafa, fastfetch, most of the apt packages, `chsh`)
all guard on the tool being absent and simply go quiet there.

## Testing

`./tests/run.sh` runs `install.sh` in a podman container that mimics the
`dsp-base` image *before* the shell config was baked into it, using a named
volume for `/home/coder` so the persistent-`$HOME`/ephemeral-`/usr` split is
reproduced faithfully. That the opt-out marker actually suppresses the image's
config is verified against the real image, which the harness does not pull.

See `docs/specs/2026-08-13-coder-dotfiles-design.md` for the full design.

All of my dotfiles

1. **Neovim**: My config is based on an old version of [Kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim). However, it has been thoroughly changed, and now doesn't really resemble its ancestor. Quite maximalist, so is very batteries included.
2. **Hyprland**: My current WM. Relies on [Hyprnvidia](https://github.com/rgarber11/small_scripts/tree/master/hyprnvidia) for Optimus, and calls into scripts in the [nwg_panel folder](nwg-panel/executors/keyboard_layout.py). Also uses `nwg-panel`, `nwg-dock-hyprland`, `anyrun`, `hypridle`, `hyprlock`, etc. Beyond that, I think these are some pretty sane defaults.
3. **Nwg-Panel**: Custom executors for switching Hyprland Keyboard Layouts, night-light and icons for numlock and capslock. Solarized Tray menu, but not the panel itself, since it looks wrong then to me. Requires [`hyprsunset`](https://github.com/hyprwm/hyprsunset) for night color.  
   _Note:_ I have an executor for when CapsLock is _on_, and one for when Numlock is _off_. Sue me.
4. **NWG-Dock-Hyprland**, **Anyrun**: Mostly cosmetic changes to make them _solarized_
5. **Kitty** is my current terminal. I have not changed much, aside from using a solarized theme.
6. **Alacritty** is my backup terminal. All I've done is changed themes.
7. **Zsh**: Shared options and functions (including the cowsay fortune greeting, with a proper split on English and Russian fortunes — note: the in-built `fortune -n 30% a -n 70% b` did not work for me) live in `shared/zsh/` and get sourced by both profiles. `arch/zshrc` is still oh-my-zsh-based, plugins and all. `headless/zshrc` is oh-my-zsh-free: it git-clones five plain plugins (powerlevel10k, zsh-autosuggestions, zsh-syntax-highlighting, zsh-history-substring-search, zsh-completions) straight from upstream instead.
8. **Komorebi**: ~~My preferred tiling window manager for Windows. My dislike for gaps is on display here as well. The rest is mostly default config (I might want to change the shortcuts to match Hyprland at some point). `applications.yaml` contains my attempt at managing Mullvad VPN, which at this point is a failure (so not upstream).~~ (Deprecated due to license change: Currently switched to [Whim](https://github.com/dalyIsaac/Whim))
9. **SwayNC**: Simple Notification Center and Daemon. I did my best to solarize it.
