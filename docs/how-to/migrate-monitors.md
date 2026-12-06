# Move monitor profiles into QShell

QShell ships the Rust monitor service and the **Monitors** settings page. The
page can apply layouts manually with the automatic service stopped.

## Install

For a source install, build and install the daemon beside QShell.

```sh
make build-monitors
make install-monitors
```

The Arch package includes the binary and user unit. A fresh install starts in
manual mode. Enable **Apply profiles automatically** in **Settings → Monitors**
to apply the best matching profile at login and when monitors change.

## Replace a standalone installation

1. Inspect the old service with `systemctl --user cat niri-monitorsd.service`.
   Record its enablement with `systemctl --user is-enabled niri-monitorsd.service`.
   Find the TOML named by its `--config` argument, or use
   `${XDG_CONFIG_HOME:-$HOME/.config}/niri-monitors/config.toml`. Record the
   executable location and save the old unit and any drop-ins for rollback.
2. Close the standalone GUI. Stop and disable the old service with
   `systemctl --user disable --now niri-monitorsd.service`. Verify it is
   inactive and that any daemon started outside systemd has exited.
3. If there is a legacy profile file, import it. Set `legacy_config` to the
   path found above. Use the QShell daemon from the build directory or from
   your package or local binary directory.

   ```sh
   migration_archive="${XDG_STATE_HOME:-$HOME/.local/state}/qshell/monitors-migration"
   qshell-monitorsd --migrate-config "$legacy_config" --migration-archive "$migration_archive"
   ```

   The command validates the TOML and archives its original bytes and
   existing backup. It writes the active file to
   `${XDG_CONFIG_HOME:-$HOME/.config}/qshell/monitors.toml`. It reports
   `legacy_auto_apply` and refuses to replace a different destination.
4. Open **Monitors** and check the listed profiles. Turn on automatic
   application if the old unit was enabled and the import reports
   `legacy_auto_apply: true`. Test **Apply** and **Revert** in manual mode,
   test the automatic toggle, and restore the intended preference.
5. Once verified, remove the old managed unit, drop-ins and enablement links,
   binaries, desktop entry and icon, stale control socket, legacy config and
   backup, and old GUI settings. Use the original installation method
   to remove its files. Review any custom profile path before removing it.
   Keep the archive and remove empty legacy directories.

To reverse the handover, stop and disable `qshell-monitorsd.service` and wait
for any manual trial to finish. Restore the original installation and profile
file from the archive, reload the user manager, and restore the old unit's
recorded enablement.
