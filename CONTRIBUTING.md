# Contributing to zenith-shell

Thanks for helping. Small, focused pull requests are easiest to review and merge.

## Before you start

- Search existing [issues](https://github.com/zaeemali272/zenith-shell/issues) and
  [pull requests](https://github.com/zaeemali272/zenith-shell/pulls) first.
- For anything larger than a small fix, open an issue first so we can agree on
  the approach before you spend time on it.
- Look for issues labelled `good first issue` if you are new here.

## Development setup

You need Hyprland and Quickshell (Qt6/QML); see the dependency table in
`README.md`. Clone into your Quickshell config directory and restart the shell
after changes:

```bash
git clone https://github.com/zaeemali272/zenith-shell.git ~/.config/quickshell
~/.config/quickshell/launch.sh restart
```

## Making a change

1. Fork the repo and create a branch from `main`
   (for example `fix/wallpaper-picker` or `feat/new-widget`).
2. Keep the change scoped to one thing. Match the existing style of the files
   you touch; do not reformat unrelated code.
3. Do not commit personal machine details (hostnames, usernames, tokens,
   absolute home paths) or generated files.
4. Run the checks below and note the result in your pull request.
5. Open a pull request against `main` and fill in the template. Screenshots or
   a short recording help a lot for visual changes.

## Checks

```bash
tests/run.sh          # static checks + unit tests, runs anywhere
tests/run.sh --all    # plus headless smoke test; run before menu changes
```

See `tests/README.md` for what each check catches.

CI runs on every pull request. If CI fails for a reason unrelated to your
change, say so in the PR instead of force-pushing repeatedly.

## Repository layout

- `shell.qml`, `Theme.qml`, `Colors.qml` — entry point and design system
- `bar/`, `windows/`, `Settings/` — UI surfaces
- `services/` — system state and IPC singletons
- `scripts/` — helper scripts called by the shell
- `themes/`, `assets/` — presets and images
- `tests/` — checks described above

## Reporting bugs

Use the bug report template and include your distro, versions, steps to
reproduce, and relevant logs. The more exact the reproduction, the faster the fix.

By contributing, you agree that your contributions are licensed under the
same license as this repository (see `LICENSE`).
