use clap::Parser;
use niri_monitors::config::{default_config_path, load_config_or_empty, migrate_legacy_config};
use niri_monitors::control::{
    ControlRequest, ControlResponse, default_control_socket_path, start_control_socket, status_data,
};
use niri_monitors::daemon::{DaemonState, LastApply, Mode, reconcile_once, run_loop};
use niri_monitors::niri::ipc::{NiriClient, SocketNiriClient};
use niri_monitors::trial::{TrialStorage, check_trial};
use std::fs::{DirBuilder, OpenOptions};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::fs::{DirBuilderExt, OpenOptionsExt};
use std::os::unix::net::UnixStream;
use std::path::PathBuf;
use std::process::Command;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

#[derive(Debug, Parser)]
#[command(
    name = "qshell-monitorsd",
    about = "Automatically apply niri monitor profiles"
)]
struct Args {
    #[arg(long)]
    config: Option<PathBuf>,
    #[arg(long)]
    dry_run: bool,
    #[arg(long)]
    once: bool,
    /// Read live outputs and list matching profiles without applying them.
    #[arg(long, conflicts_with = "once")]
    status: bool,
    /// Read status from the running service.
    #[arg(long, conflicts_with_all = ["once", "status"])]
    service_status: bool,
    /// Send a JSON request to the monitor service.
    #[arg(long, conflicts_with_all = ["once", "status", "service_status", "manual_service", "migrate_config"])]
    request: Option<String>,
    /// Start a temporary manual service if the control socket is unavailable.
    #[arg(long, requires = "request")]
    manual: bool,
    /// Serve an explicit trial and exit after the display has settled.
    #[arg(long, conflicts_with_all = ["once", "status", "service_status", "dry_run", "no_control_socket", "migrate_config"])]
    manual_service: bool,
    /// Migrate an explicit legacy profile file without changing the display.
    #[arg(long, requires = "migration_archive", conflicts_with_all = ["once", "status", "service_status"])]
    migrate_config: Option<PathBuf>,
    /// Directory for the original profile file and backup.
    #[arg(long, requires = "migrate_config")]
    migration_archive: Option<PathBuf>,
    /// error, warn, info, debug, or trace
    #[arg(long, default_value = "info")]
    log_level: tracing::Level,
    #[arg(long)]
    no_control_socket: bool,
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args = Args::parse();
    tracing_subscriber::fmt()
        .with_writer(std::io::stderr)
        .with_max_level(args.log_level)
        .init();

    if args.service_status || args.request.is_some() {
        let request = args
            .request
            .as_deref()
            .map(serde_json::from_str)
            .transpose()?
            .unwrap_or(ControlRequest::Status);
        let path = default_control_socket_path()?;
        let stream = match UnixStream::connect(&path) {
            Ok(stream) => stream,
            Err(error)
                if args.manual
                    && matches!(
                        error.kind(),
                        std::io::ErrorKind::NotFound | std::io::ErrorKind::ConnectionRefused
                    ) =>
            {
                let config_path = args.config.clone().map_or_else(default_config_path, Ok)?;
                start_manual_service(&config_path)?;
                let mut stream = None;
                for _ in 0..30 {
                    if let Ok(connected) = UnixStream::connect(&path) {
                        stream = Some(connected);
                        break;
                    }
                    std::thread::sleep(Duration::from_millis(100));
                }
                stream.ok_or("temporary monitor service did not start")?
            }
            Err(error) => return Err(error.into()),
        };
        return send_request(stream, &request);
    }

    let config_path = args.config.map_or_else(default_config_path, Ok)?;
    if let (Some(source), Some(archive)) = (args.migrate_config, args.migration_archive) {
        DirBuilder::new()
            .recursive(true)
            .mode(0o700)
            .create(&archive)?;
        let auto_apply = migrate_legacy_config(&source, &config_path, &archive)?;
        println!("{}", serde_json::json!({ "legacy_auto_apply": auto_apply }));
        return Ok(());
    }
    let config = load_config_or_empty(&config_path)?;
    let mut client = SocketNiriClient::from_env()?;
    let mut state = DaemonState::new(config);
    if args.status {
        if let Ok(path) = default_control_socket_path()
            && let Ok(stream) = UnixStream::connect(path)
        {
            return send_request(stream, &ControlRequest::Status);
        }
        state.mode = Mode::Paused;
        state.outputs = client.outputs()?;
        serde_json::to_writer(std::io::stdout().lock(), &status_data(&state))?;
        println!();
        return Ok(());
    }
    let state = Arc::new(Mutex::new(state));

    let ownership = if args.once && args.dry_run {
        None
    } else {
        let socket = default_control_socket_path()?;
        let runtime_dir = socket.parent().expect("control socket has a parent");
        DirBuilder::new()
            .recursive(true)
            .mode(0o700)
            .create(runtime_dir)?;
        let lock = OpenOptions::new()
            .read(true)
            .write(true)
            .create(true)
            .truncate(false)
            .mode(0o600)
            .open(runtime_dir.join("outputs.lock"))?;
        lock.try_lock().map_err(|error| {
            std::io::Error::other(format!("cannot claim monitor control: {error}"))
        })?;
        Some((lock, socket))
    };

    if args.once {
        let mut state = state.lock().map_err(|_| "daemon state lock poisoned")?;
        let outcome = reconcile_once(&mut client, &mut state, args.dry_run)?;
        if let Some(dry_run_output) = outcome.dry_run_output {
            println!("{dry_run_output}");
        }
        return Ok(());
    }

    if !args.no_control_socket && !args.dry_run {
        let (_, socket_path) = ownership.as_ref().expect("daemon holds the output lock");
        let storage = TrialStorage {
            path: socket_path.with_file_name("pending-trial.json"),
            compositor: std::env::var_os("NIRI_SOCKET")
                .expect("niri client has a socket")
                .into(),
        };
        let recovered_mode = storage.recover(&mut client)?;
        {
            let mut state = state.lock().map_err(|_| "daemon state lock poisoned")?;
            state.trial_storage = Some(storage);
            if args.manual_service {
                state.manual_only = true;
                state.mode = Mode::Paused;
                state.outputs = client.outputs()?;
            } else if let Some(mode) = recovered_mode.filter(|mode| *mode != Mode::Paused) {
                state.mode = mode;
            }
        }
        let _control_thread =
            start_control_socket(socket_path.clone(), state.clone(), config_path)?;
        if args.manual_service {
            watch_trials(&state, &mut client, true);
            std::fs::remove_file(socket_path)?;
            return Ok(());
        }
        let trial_state = state.clone();
        let mut trial_client = client.clone();
        std::thread::spawn(move || watch_trials(&trial_state, &mut trial_client, false));
    } else {
        tracing::debug!("control socket disabled");
    }

    run_loop(&mut client, &state, args.dry_run)?;
    Ok(())
}

fn send_request(
    mut stream: UnixStream,
    request: &ControlRequest,
) -> Result<(), Box<dyn std::error::Error>> {
    stream.set_read_timeout(Some(Duration::from_secs(20)))?;
    stream.set_write_timeout(Some(Duration::from_secs(2)))?;
    serde_json::to_writer(&mut stream, request)?;
    stream.write_all(b"\n")?;
    let mut reply = String::new();
    BufReader::new(stream).read_line(&mut reply)?;
    let response: ControlResponse = serde_json::from_str(&reply)?;
    if let Some(data) = response.data.filter(|_| response.ok) {
        println!("{data}");
        return Ok(());
    }
    Err(response.error.map_or_else(
        || "monitor service returned no data".into(),
        |error| error.message.into(),
    ))
}

fn start_manual_service(config: &std::path::Path) -> Result<(), Box<dyn std::error::Error>> {
    let socket = std::env::var("NIRI_SOCKET")?;
    let output = Command::new("systemd-run")
        .args([
            "--user",
            "--collect",
            "--unit=qshell-monitors-manual.service",
            "--property=PartOf=graphical-session.target",
            "--property=Restart=on-failure",
            &format!("--setenv=NIRI_SOCKET={socket}"),
            "--",
        ])
        .arg(std::env::current_exe()?)
        .arg("--manual-service")
        .arg("--config")
        .arg(config)
        .output()?;
    if !output.status.success() {
        return Err(String::from_utf8_lossy(&output.stderr)
            .trim()
            .to_owned()
            .into());
    }
    Ok(())
}

fn watch_trials(state: &Mutex<DaemonState>, client: &mut impl NiriClient, manual: bool) {
    let mut last_busy = Instant::now();
    loop {
        std::thread::sleep(Duration::from_millis(250));
        let Ok(mut state) = state.lock() else { return };
        if state.trial.is_some() {
            last_busy = Instant::now();
            if let Err(error) = check_trial(&mut state, client) {
                tracing::error!(%error, "monitor trial recovery failed");
                state.last_apply = Some(LastApply::failed(
                    "Restore previous layout".into(),
                    Vec::new(),
                    error,
                ));
            }
        } else if manual && last_busy.elapsed() >= Duration::from_secs(5) {
            return;
        }
    }
}
