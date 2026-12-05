# Build an Arch package

On Arch Linux, install `base-devel`, `git`, `cmake`, and `rust`.
Run the following from the QShell checkout as an unprivileged user. The
recipe builds the checked-out Git revision and both native QML backends.
Cargo fetches the dependencies pinned in `Cargo.lock` during preparation.

```sh
repo=$PWD
build_dir=$(mktemp -d)
cp contrib/arch/PKGBUILD "$build_dir/"
cd "$build_dir"
QSHELL_REPO="$repo" makepkg --syncdeps --install
systemctl --user enable qshell.service qshell-idle.service
```

To build on one Arch machine and install on another, omit `--install`.
Copy the resulting `qshell-*.pkg.tar.zst` to the target, install the runtime
dependencies from the recipe with pacman, and install the archive with
`sudo pacman -U <archive>`. Enable the user units on the target.

The package installs the named Quickshell configuration in
`/etc/xdg/quickshell/qshell`, so `qs -c qshell` and the niri IPC bindings
work without a home-directory symlink. Start the session with `niri-session`.
To preview the bar before enabling user services, use
[`make run` from the checkout](../../README.md#install).
When the full shell starts it generates the swayidle configuration and
starts the idle service. The package also installs the power helper and
its polkit rule, which lets active local members of `wheel` run that
helper without a password.

For a migration from `make install`, move the old user configuration symlink
and old user unit files out of the way before enabling the packaged units.
User QShell preferences live in `~/.config/qshell`.

When upgrading a running packaged session, run
`systemctl --user restart qshell.service` after installing the new archive.
