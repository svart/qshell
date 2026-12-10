use crate::config::{ConfigError, load_config, load_config_or_empty, save_config_with_backup};
use crate::daemon::{
    DaemonError, DaemonState, LastApply, Mode, apply_manual_layout, apply_profile_draft,
    reconcile_once, reconcile_outputs_for_manual_apply,
};
use crate::matching::profile_matches_outputs;
use crate::model::{ManualOutputPlacement, Profile};
use crate::niri::apply::{
    ApplyPlanError, ManualLayoutError, PlannedOutputAction, build_apply_plan, format_dry_run,
};
use crate::niri::ipc::{NiriClient, NiriError, SocketNiriClient};
use crate::niri::output::NiriOutput;
use crate::trial::{TrialStatus, TrialTarget, begin_trial, finish_trial, plan_trial};
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};
use std::env;
use std::fs;
use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::thread::{self, JoinHandle};
use thiserror::Error;
use tracing::{error, info};

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum ControlRequest {
    Status,
    BeginTrial {
        target: TrialTarget,
    },
    PreviewTrial {
        target: TrialTarget,
    },
    FinishTrial {
        id: String,
        keep: bool,
    },
    SaveProfile {
        previous: Option<Profile>,
        replacement: Option<Profile>,
    },
    ReloadConfig,
    SetAutoMode {
        enabled: bool,
    },
    ActivateProfile {
        profile: String,
    },
    ApplyManualLayout {
        placements: Vec<ManualOutputPlacement>,
    },
    /// Applies a profile sent in the request, such as an unsaved GUI draft.
    ApplyProfileDraft {
        profile: Profile,
    },
    ClearManualProfile,
    PreviewProfile {
        profile: String,
    },
    DryRunProfile {
        profile: String,
    },
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ControlResponse {
    pub ok: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub data: Option<Value>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub error: Option<ControlError>,
}

impl ControlResponse {
    pub fn ok(data: impl Serialize) -> Self {
        Self {
            ok: true,
            data: Some(serde_json::to_value(data).unwrap_or_else(|error| {
                json!({
                    "serialization_error": error.to_string(),
                })
            })),
            error: None,
        }
    }

    pub fn error(code: ErrorCode, message: impl Into<String>) -> Self {
        Self {
            ok: false,
            data: None,
            error: Some(ControlError {
                code,
                message: message.into(),
            }),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ControlError {
    pub code: ErrorCode,
    pub message: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "SCREAMING_SNAKE_CASE")]
pub enum ErrorCode {
    BadRequest,
    ProfileNotFound,
    ProfileNotMatching,
    ConfigReloadFailed,
    PlanFailed,
    LayoutOverlaps,
    ApplyFailed,
    NiriError,
    StateLock,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct StatusData {
    pub auto_apply: bool,
    pub selected_profile: Option<String>,
    pub manual_profile: Option<String>,
    pub manual_layout: bool,
    pub manual_worker: bool,
    pub outputs: Vec<NiriOutput>,
    pub profiles: Vec<ProfileSummary>,
    pub trial: Option<TrialStatus>,
    pub last_apply: Option<LastApply>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ProfileSummary {
    pub name: String,
    pub enabled: bool,
    pub matches: bool,
    pub profile: Profile,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PreviewData {
    pub profile: String,
    pub actions: Vec<PlannedOutputAction>,
    pub warnings: Vec<String>,
    pub dry_run_output: String,
}

#[derive(Debug, Error)]
pub enum ControlServerError {
    #[error("XDG_RUNTIME_DIR is not set")]
    MissingRuntimeDir,
    #[error("failed to create control socket {path}: {source}")]
    Bind {
        path: PathBuf,
        #[source]
        source: std::io::Error,
    },
    #[error("failed to remove stale control socket {path}: {source}")]
    RemoveStaleSocket {
        path: PathBuf,
        #[source]
        source: std::io::Error,
    },
}

pub fn default_control_socket_path() -> Result<PathBuf, ControlServerError> {
    env::var_os("XDG_RUNTIME_DIR")
        .filter(|value| !value.is_empty())
        .map(PathBuf::from)
        .map(|runtime_dir| runtime_dir.join("qshell-monitors/control.sock"))
        .ok_or(ControlServerError::MissingRuntimeDir)
}

pub fn start_control_socket(
    socket_path: PathBuf,
    state: Arc<Mutex<DaemonState>>,
    config_path: PathBuf,
) -> Result<JoinHandle<()>, ControlServerError> {
    if socket_path.exists() {
        fs::remove_file(&socket_path).map_err(|source| ControlServerError::RemoveStaleSocket {
            path: socket_path.clone(),
            source,
        })?;
    }

    let listener = UnixListener::bind(&socket_path).map_err(|source| ControlServerError::Bind {
        path: socket_path.clone(),
        source,
    })?;
    info!(path = %socket_path.display(), "started control socket");

    Ok(thread::spawn(move || {
        for stream in listener.incoming() {
            match stream {
                Ok(stream) => handle_control_stream(stream, &state, &config_path),
                Err(error) => error!(%error, "failed to accept control socket connection"),
            }
        }
    }))
}

pub fn handle_control_request(
    request: ControlRequest,
    state: &mut DaemonState,
    client: &mut impl NiriClient,
    config_path: &Path,
) -> ControlResponse {
    if state.trial.is_some()
        && !matches!(
            request,
            ControlRequest::Status | ControlRequest::FinishTrial { .. }
        )
    {
        return ControlResponse::error(
            ErrorCode::BadRequest,
            "a monitor change is awaiting confirmation",
        );
    }
    if state.manual_only
        && !matches!(
            request,
            ControlRequest::Status
                | ControlRequest::BeginTrial { .. }
                | ControlRequest::PreviewTrial { .. }
                | ControlRequest::FinishTrial { .. }
                | ControlRequest::SaveProfile { .. }
        )
    {
        return ControlResponse::error(
            ErrorCode::BadRequest,
            "request needs the automatic monitor service",
        );
    }
    match request {
        ControlRequest::Status => ControlResponse::ok(status_data(state)),
        ControlRequest::BeginTrial { target } => match begin_trial(state, client, target) {
            Ok(()) => ControlResponse::ok(status_data(state)),
            Err(error) => ControlResponse::error(ErrorCode::ApplyFailed, error.to_string()),
        },
        ControlRequest::PreviewTrial { target } => {
            let outputs = match client.outputs() {
                Ok(outputs) => outputs,
                Err(error) => return error_from_niri(error),
            };
            match plan_trial(state, target, &outputs) {
                Ok((plan, _)) => ControlResponse::ok(json!({ "preview": format_dry_run(&plan) })),
                Err(error) => ControlResponse::error(ErrorCode::PlanFailed, error.to_string()),
            }
        }
        ControlRequest::FinishTrial { id, keep } => match finish_trial(state, client, &id, keep) {
            Ok(()) => ControlResponse::ok(status_data(state)),
            Err(error) => ControlResponse::error(ErrorCode::ApplyFailed, error.to_string()),
        },
        ControlRequest::SaveProfile {
            previous,
            replacement,
        } => save_profile(state, config_path, previous, replacement),
        ControlRequest::ReloadConfig => reload_config(state, client, config_path),
        ControlRequest::SetAutoMode { enabled } => set_auto_mode(state, client, enabled),
        ControlRequest::ActivateProfile { profile } => activate_profile(state, client, profile),
        ControlRequest::ApplyManualLayout { placements } => {
            match apply_manual_layout(client, state, &placements) {
                Ok(()) => ControlResponse::ok(status_data(state)),
                Err(error) => error_from_daemon(error),
            }
        }
        ControlRequest::ApplyProfileDraft { profile } => {
            match apply_profile_draft(client, state, &profile) {
                Ok(()) => ControlResponse::ok(status_data(state)),
                Err(error) => error_from_daemon(error),
            }
        }
        ControlRequest::ClearManualProfile => clear_manual_profile(state, client),
        ControlRequest::PreviewProfile { profile } | ControlRequest::DryRunProfile { profile } => {
            preview_profile(state, client, &profile)
        }
    }
}

fn save_profile(
    state: &mut DaemonState,
    path: &Path,
    previous: Option<Profile>,
    replacement: Option<Profile>,
) -> ControlResponse {
    let mut config = match load_config_or_empty(path) {
        Ok(config) => config,
        Err(error) => return error_from_config(error),
    };
    if let Some(previous) = &previous {
        let Some(index) = config
            .profiles
            .iter()
            .position(|profile| profile == previous)
        else {
            return ControlResponse::error(
                ErrorCode::BadRequest,
                "the saved profile changed since editing started",
            );
        };
        if let Some(profile) = &replacement {
            config.profiles[index] = profile.clone();
        } else {
            config.profiles.remove(index);
        }
    } else if let Some(profile) = &replacement {
        config.profiles.push(profile.clone());
    } else {
        return ControlResponse::error(ErrorCode::BadRequest, "no profile changes supplied");
    }

    if let Err(error) = save_config_with_backup(path, &config) {
        return error_from_config(error);
    }
    state.config = config;
    if let Some(name) = state.mode.manual_profile().map(str::to_owned) {
        if previous
            .as_ref()
            .is_some_and(|profile| profile.name == name)
            && let Some(profile) = replacement.filter(|profile| profile.enabled)
        {
            state.selected_profile = Some(profile.name.clone());
            state.mode = Mode::ManualProfile(profile.name);
        } else if !state
            .config
            .profiles
            .iter()
            .any(|profile| profile.name == name && profile.enabled)
        {
            state.selected_profile = None;
            state.mode = if state.manual_only {
                Mode::Paused
            } else {
                Mode::Auto
            };
        }
    }
    ControlResponse::ok(status_data(state))
}

fn handle_control_stream(
    mut stream: UnixStream,
    state: &Arc<Mutex<DaemonState>>,
    config_path: &Path,
) {
    let timeout = Some(std::time::Duration::from_secs(2));
    if let Err(error) = stream
        .set_read_timeout(timeout)
        .and_then(|_| stream.set_write_timeout(timeout))
    {
        error!(%error, "failed to set monitor socket timeouts");
        return;
    }
    let response = read_control_request(&mut stream).map_or_else(
        |error| ControlResponse::error(ErrorCode::BadRequest, error),
        |request| {
            let mut state = match state.lock() {
                Ok(state) => state,
                Err(_) => {
                    return ControlResponse::error(
                        ErrorCode::StateLock,
                        "daemon state lock poisoned",
                    );
                }
            };
            let mut client = match SocketNiriClient::from_env() {
                Ok(client) => client,
                Err(error) => return error_from_niri(error),
            };
            handle_control_request(request, &mut state, &mut client, config_path)
        },
    );

    if let Err(error) = write_control_response(&mut stream, &response) {
        error!(%error, "failed to write control socket response");
    }
}

fn read_control_request(stream: &mut UnixStream) -> Result<ControlRequest, String> {
    let mut line = String::new();
    BufReader::new(stream)
        .read_line(&mut line)
        .map_err(|error| error.to_string())?;
    serde_json::from_str(&line).map_err(|error| error.to_string())
}

fn write_control_response(
    stream: &mut UnixStream,
    response: &ControlResponse,
) -> std::io::Result<()> {
    serde_json::to_writer(&mut *stream, response)?;
    stream.write_all(b"\n")
}

fn reload_config(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
    config_path: &Path,
) -> ControlResponse {
    match load_config(config_path) {
        Ok(config) => {
            state.reload(config);
            reconcile_to_status(state, client)
        }
        Err(error) => error_from_config(error),
    }
}

fn set_auto_mode(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
    enabled: bool,
) -> ControlResponse {
    if enabled {
        state.mode = Mode::Auto;
        reconcile_to_status(state, client)
    } else {
        state.pause();
        ControlResponse::ok(status_data(state))
    }
}

fn activate_profile(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
    name: String,
) -> ControlResponse {
    let Some(profile) = find_profile(state, &name).cloned() else {
        return ControlResponse::error(
            ErrorCode::ProfileNotFound,
            format!("profile not found: {name:?}"),
        );
    };

    let outputs = match client.outputs() {
        Ok(outputs) => outputs,
        Err(error) => return error_from_niri(error),
    };
    if !profile.enabled || !profile_matches_outputs(&profile, &outputs) {
        return ControlResponse::error(
            ErrorCode::ProfileNotMatching,
            format!("profile is disabled or does not match connected outputs: {name:?}"),
        );
    }

    let previous_mode = std::mem::replace(&mut state.mode, Mode::ManualProfile(name));
    let previous_profile = state.selected_profile.clone();
    match reconcile_outputs_for_manual_apply(client, state, outputs) {
        Ok(_) => ControlResponse::ok(status_data(state)),
        Err(error) => {
            state.mode = previous_mode;
            state.selected_profile = previous_profile;
            error_from_daemon(error)
        }
    }
}

fn clear_manual_profile(state: &mut DaemonState, client: &mut impl NiriClient) -> ControlResponse {
    state.mode = Mode::Auto;
    reconcile_to_status(state, client)
}

fn preview_profile(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
    name: &str,
) -> ControlResponse {
    let Some(profile) = find_profile(state, name) else {
        return ControlResponse::error(
            ErrorCode::ProfileNotFound,
            format!("profile not found: {name:?}"),
        );
    };

    let outputs = match client.outputs() {
        Ok(outputs) => outputs,
        Err(error) => return error_from_niri(error),
    };
    match build_apply_plan(&state.config, profile, &outputs) {
        Ok(plan) => ControlResponse::ok(PreviewData {
            profile: plan.profile.clone(),
            actions: plan.actions.clone(),
            warnings: plan.warnings.clone(),
            dry_run_output: format_dry_run(&plan),
        }),
        Err(error) => error_from_plan(error),
    }
}

fn reconcile_to_status(state: &mut DaemonState, client: &mut impl NiriClient) -> ControlResponse {
    match reconcile_once(client, state, false) {
        Ok(_) => ControlResponse::ok(status_data(state)),
        Err(error) => error_from_daemon(error),
    }
}

pub fn status_data(state: &DaemonState) -> StatusData {
    StatusData {
        auto_apply: state.mode == Mode::Auto,
        selected_profile: state.selected_profile.clone(),
        manual_profile: state.mode.manual_profile().map(str::to_owned),
        manual_layout: state.mode == Mode::ManualLayout,
        manual_worker: state.manual_only,
        outputs: state.outputs.clone(),
        profiles: state
            .config
            .profiles
            .iter()
            .map(|profile| ProfileSummary {
                name: profile.name.clone(),
                enabled: profile.enabled,
                matches: profile_matches_outputs(profile, &state.outputs),
                profile: profile.clone(),
            })
            .collect(),
        trial: state.trial.as_ref().map(|trial| trial.status()),
        last_apply: state.last_apply.clone(),
    }
}

fn find_profile<'a>(state: &'a DaemonState, name: &str) -> Option<&'a Profile> {
    state
        .config
        .profiles
        .iter()
        .find(|profile| profile.name == name)
}

fn error_from_config(error: ConfigError) -> ControlResponse {
    ControlResponse::error(ErrorCode::ConfigReloadFailed, error.to_string())
}

fn error_from_plan(error: ApplyPlanError) -> ControlResponse {
    let code = match &error {
        ApplyPlanError::OverlappingLayout { .. } => ErrorCode::LayoutOverlaps,
        _ => ErrorCode::PlanFailed,
    };
    ControlResponse::error(code, error.to_string())
}

fn error_from_niri(error: NiriError) -> ControlResponse {
    ControlResponse::error(ErrorCode::NiriError, error.to_string())
}

fn error_from_daemon(error: DaemonError) -> ControlResponse {
    match error {
        DaemonError::Niri(error) => error_from_niri(error),
        DaemonError::Plan(error) => error_from_plan(error),
        DaemonError::Apply(error) => {
            ControlResponse::error(ErrorCode::ApplyFailed, error.to_string())
        }
        DaemonError::ManualLayout(error) => {
            let code = match error {
                ManualLayoutError::Overlap(_) => ErrorCode::LayoutOverlaps,
                ManualLayoutError::Empty
                | ManualLayoutError::DuplicateOutput(_)
                | ManualLayoutError::NotConnected(_)
                | ManualLayoutError::Disabled(_)
                | ManualLayoutError::UnavailableMode { .. }
                | ManualLayoutError::InvalidScale { .. } => ErrorCode::BadRequest,
            };
            ControlResponse::error(code, error.to_string())
        }
        DaemonError::StateLock => ControlResponse::error(ErrorCode::StateLock, error.to_string()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::model::Transform;
    use crate::model::{
        Config, DaemonConfig, MonitorMatcher, Position, ProfileCondition, ProfileOutput,
    };
    use crate::niri::ipc::OutputAction;
    use crate::niri::output::{LogicalOutput, NiriMode};
    use std::fs;
    use std::time::{SystemTime, UNIX_EPOCH};

    #[test]
    fn disabled_output_settings_are_sent_only_when_a_trial_is_kept() {
        let mut state = DaemonState::new(config("home"));
        let main = output("DP-1");
        let mut off = output("DP-2");
        off.logical = None;
        off.current_mode = None;
        let before = vec![main, off];
        let mut client = FakeClient::new(before.clone());
        let mut profile = state.config.profiles[0].clone();
        profile.outputs[0].scale = None;
        profile.outputs[0].position = Some(Position { x: 100, y: 50 });
        profile.outputs.push(ProfileOutput {
            matcher: MonitorMatcher {
                connector: Some("DP-2".into()),
                ..MonitorMatcher::default()
            },
            enabled: Some(false),
            mode: Some("3440x1440@59.973".parse().unwrap()),
            scale: Some(1.25),
            transform: Some(Transform::Rotate90),
            position: Some(Position { x: 600, y: 100 }),
            vrr: Some(true),
        });
        let target = TrialTarget::Draft {
            profile,
            expected_outputs: Some(before.clone()),
        };

        for keep in [false, true] {
            begin_trial(&mut state, &mut client, target.clone()).unwrap();
            assert!(client.actions.is_empty());
            let id = state.trial.as_ref().unwrap().status().id;
            finish_trial(&mut state, &mut client, &id, keep).unwrap();
            assert_eq!(client.outputs, before);
            if !keep {
                assert!(client.actions.is_empty());
            }
        }

        assert_eq!(
            client.actions,
            [
                OutputAction::Mode {
                    width: 3440,
                    height: 1440,
                    refresh_millihz: Some(59973),
                },
                OutputAction::Scale(1.25),
                OutputAction::Transform(Transform::Rotate90),
                OutputAction::Vrr(true),
                OutputAction::Position(Position { x: 500, y: 50 }),
            ]
            .map(|action| ("DP-2".into(), action))
        );
    }

    #[test]
    fn trial_restores_successful_actions_after_partial_failure() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1")]);
        let before = client.outputs.clone();
        let mut profile = state.config.profiles[0].clone();
        profile.outputs[0].transform = Some(Transform::Flipped);
        client.fail_after = Some(1);

        let response = handle_control_request(
            ControlRequest::BeginTrial {
                target: TrialTarget::Draft {
                    profile,
                    expected_outputs: Some(before.clone()),
                },
            },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert_eq!(response.error.unwrap().code, ErrorCode::ApplyFailed);
        assert_eq!(client.outputs, before);
        assert!(state.trial.is_none());
        assert_eq!(state.mode, Mode::Auto);
    }

    #[test]
    fn hotplug_reverts_a_trial_and_stale_confirmation_keeps_it_pending() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1")]);
        let original = client.outputs[0].clone();
        let path = Path::new("unused.toml");
        let response = handle_control_request(
            ControlRequest::BeginTrial {
                target: TrialTarget::Saved {
                    name: "home".into(),
                },
            },
            &mut state,
            &mut client,
            path,
        );
        assert!(response.ok);
        assert_eq!(client.outputs[0].logical.as_ref().unwrap().scale, 1.5);
        let stale = handle_control_request(
            ControlRequest::FinishTrial {
                id: "another-trial".into(),
                keep: true,
            },
            &mut state,
            &mut client,
            path,
        );
        assert!(!stale.ok);
        assert!(state.trial.is_some());

        let mut added = output("DP-2");
        added.logical.as_mut().unwrap().x = 4000;
        client.outputs.push(added.clone());
        crate::trial::check_trial(&mut state, &mut client).unwrap();
        assert!(state.trial.is_none());
        assert_eq!(client.outputs, vec![original, added]);
    }

    #[test]
    fn saved_draft_can_be_previewed_after_its_disconnected_monitor_returns() {
        let state = DaemonState::new(config("home"));
        let laptop = output("DP-1");
        let mut external = output("DP-2");
        external.logical.as_mut().unwrap().x = 4000;
        let mut profile = state.config.profiles[0].clone();
        profile.outputs.push(ProfileOutput {
            matcher: MonitorMatcher {
                connector: Some("DP-2".into()),
                ..MonitorMatcher::default()
            },
            position: Some(Position { x: 4000, y: 120 }),
            ..profile.outputs[0].clone()
        });
        let draft = TrialTarget::Draft {
            profile,
            expected_outputs: None,
        };

        assert!(plan_trial(&state, draft.clone(), std::slice::from_ref(&laptop)).is_err());
        let (plan, _) = plan_trial(&state, draft, &[laptop, external]).unwrap();
        assert!(plan.actions.iter().any(|action| {
            action.output == "DP-2"
                && action.action == OutputAction::Position(Position { x: 4000, y: 120 })
        }));
    }

    #[test]
    fn profile_save_rejects_a_stale_editor_and_preserves_other_profiles() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("monitors.toml");
        let mut config = config("home");
        let mut second = config.profiles[0].clone();
        second.name = "office".into();
        config.profiles.push(second.clone());
        let mut state = DaemonState::new(config.clone());
        save_config_with_backup(&path, &config).unwrap();
        let old = config.profiles[0].clone();
        let mut renamed = old.clone();
        renamed.name = "desk".into();

        assert!(save_profile(&mut state, &path, Some(old.clone()), Some(renamed.clone())).ok);
        assert!(!save_profile(&mut state, &path, Some(old), None).ok);
        assert_eq!(load_config(&path).unwrap().profiles, vec![renamed, second]);
        assert!(path.with_file_name("monitors.toml.bak").exists());
    }

    #[test]
    fn deserializes_status_request() {
        let request: ControlRequest = serde_json::from_str(r#"{"type":"status"}"#).unwrap();

        assert_eq!(request, ControlRequest::Status);
    }

    #[test]
    fn profile_requests_name_the_profile() {
        let request: ControlRequest =
            serde_json::from_str(r#"{"type":"activate_profile","profile":"Work Desk"}"#).unwrap();

        assert_eq!(
            request,
            ControlRequest::ActivateProfile {
                profile: "Work Desk".to_string()
            }
        );
        assert!(
            serde_json::from_str::<ControlRequest>(
                r#"{"type":"preview_profile","profile_id":"x"}"#
            )
            .is_err()
        );
    }

    #[test]
    fn manual_layout_placement_settings_are_optional() {
        let request: ControlRequest = serde_json::from_str(
            r#"{"type":"apply_manual_layout","placements":[
                {"output":"DP-1","position":{"x":0,"y":0}},
                {"output":"DP-2","position":{"x":3440,"y":0},"mode":"2560x1440@59.951",
                 "scale":1.25,"transform":"90"}
            ]}"#,
        )
        .unwrap();

        let ControlRequest::ApplyManualLayout { placements } = request else {
            panic!("expected apply_manual_layout, got {request:?}");
        };
        assert_eq!(
            (
                placements[0].mode,
                placements[0].scale,
                placements[0].transform
            ),
            (None, None, None)
        );
        assert_eq!(
            (
                placements[1].mode,
                placements[1].scale,
                placements[1].transform
            ),
            (
                Some("2560x1440@59.951".parse().unwrap()),
                Some(1.25),
                Some(Transform::Rotate90)
            )
        );
    }

    #[test]
    fn returns_status_response() {
        let mut state = DaemonState::new(config("home"));
        state.selected_profile = Some("home".to_string());
        state.outputs = vec![output("DP-1")];
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response = handle_control_request(
            ControlRequest::Status,
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(response.ok);
        assert_eq!(response.data.unwrap()["selected_profile"], "home");
    }

    #[test]
    fn manual_activation_applies_profile() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response = handle_control_request(
            ControlRequest::ActivateProfile {
                profile: "home".to_string(),
            },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(response.ok);
        assert_eq!(state.mode, Mode::ManualProfile("home".to_string()));
        assert_eq!(
            client.actions,
            vec![("DP-1".to_string(), OutputAction::Scale(1.5))]
        );
    }

    #[test]
    fn manual_activation_applies_when_auto_apply_is_disabled() {
        let mut state = DaemonState::new(config("home"));
        state.mode = Mode::Paused;
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response = handle_control_request(
            ControlRequest::ActivateProfile {
                profile: "home".to_string(),
            },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(response.ok);
        assert_eq!(state.mode, Mode::ManualProfile("home".to_string()));
        assert_eq!(
            client.actions,
            vec![("DP-1".to_string(), OutputAction::Scale(1.5))]
        );
    }

    #[test]
    fn manual_activation_overrides_priority_until_profile_stops_matching() {
        let mut config = config("home");
        let mut laptop = config.profiles[0].clone();
        laptop.name = "laptop".into();
        laptop.priority = 0;
        laptop.condition = ProfileCondition::default();
        laptop.outputs[0].matcher.connector = Some("DP-2".into());
        laptop.outputs[0].position = None;
        config.profiles.push(laptop);
        let mut state = DaemonState::new(config);
        let mut client = FakeClient::new(vec![output("DP-1"), output("DP-2")]);

        let response = activate_profile(&mut state, &mut client, "home".into());
        assert!(response.ok);
        assert_eq!(state.selected_profile.as_deref(), Some("home"));
        assert_eq!(client.actions[0].0, "DP-1");

        client.outputs.push(output("DP-3"));
        reconcile_once(&mut client, &mut state, false).unwrap();
        assert_eq!(state.mode, Mode::ManualProfile("home".into()));
        assert_eq!(state.selected_profile.as_deref(), Some("home"));
        assert_eq!(client.actions.len(), 2);

        client.outputs = vec![output("DP-2")];
        reconcile_once(&mut client, &mut state, false).unwrap();
        assert_eq!(state.mode, Mode::Auto);
        assert_eq!(state.selected_profile.as_deref(), Some("laptop"));
        assert_eq!(client.actions[2].0, "DP-2");

        client.outputs = vec![output("DP-1"), output("DP-2")];
        reconcile_once(&mut client, &mut state, false).unwrap();
        assert_eq!(state.selected_profile.as_deref(), Some("laptop"));
    }

    #[test]
    fn manual_activation_rejects_disabled_and_nonmatching_profiles() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-2")]);
        let response = activate_profile(&mut state, &mut client, "home".into());
        assert_eq!(response.error.unwrap().code, ErrorCode::ProfileNotMatching);

        state.config.profiles[0].enabled = false;
        client.outputs = vec![output("DP-1")];
        let response = activate_profile(&mut state, &mut client, "home".into());
        assert_eq!(response.error.unwrap().code, ErrorCode::ProfileNotMatching);
        assert_eq!(state.mode, Mode::Auto);
        assert!(client.actions.is_empty());
    }

    #[test]
    fn manual_layout_moves_only_changed_outputs_and_enters_manual_layout_mode() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1"), output("DP-2")]);

        let response = handle_control_request(
            ControlRequest::ApplyManualLayout {
                placements: vec![ManualOutputPlacement {
                    output: "DP-2".to_string(),
                    position: Position { x: 3_440, y: 0 },
                    mode: None,
                    scale: None,
                    transform: None,
                }],
            },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(response.ok);
        assert_eq!(state.mode, Mode::ManualLayout);
        assert_eq!(state.selected_profile, None);
        assert_eq!(
            client.actions,
            vec![(
                "DP-2".to_string(),
                OutputAction::Position(Position { x: 3_440, y: 0 })
            )]
        );
        assert_eq!(state.outputs[1].logical.as_ref().unwrap().x, 3_440);
    }

    #[test]
    fn invalid_manual_layout_placements_are_bad_requests() {
        let placement = |output: &str| ManualOutputPlacement {
            output: output.to_string(),
            position: Position { x: 0, y: 0 },
            mode: None,
            scale: None,
            transform: None,
        };
        let mut disabled = output("DP-2");
        disabled.logical = None;
        let unavailable_mode = ManualOutputPlacement {
            mode: Some("640x480@60".parse().unwrap()),
            ..placement("DP-1")
        };
        let zero_scale = ManualOutputPlacement {
            scale: Some(0.0),
            ..placement("DP-1")
        };

        for placements in [
            Vec::new(),
            vec![placement("DP-1"), placement("DP-1")],
            vec![placement("HDMI-A-1")],
            vec![placement("DP-2")],
            vec![unavailable_mode],
            vec![zero_scale],
        ] {
            let mut state = DaemonState::new(config("home"));
            let mut client = FakeClient::new(vec![output("DP-1"), disabled.clone()]);

            let response = handle_control_request(
                ControlRequest::ApplyManualLayout { placements },
                &mut state,
                &mut client,
                Path::new("unused.toml"),
            );

            assert_eq!(response.error.unwrap().code, ErrorCode::BadRequest);
            assert!(client.actions.is_empty());
            assert_eq!(state.mode, Mode::Auto);
        }
    }

    #[test]
    fn overlapping_manual_layout_is_rejected_before_apply() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1"), output("DP-2")]);

        let response = handle_control_request(
            ControlRequest::ApplyManualLayout {
                placements: vec![ManualOutputPlacement {
                    output: "DP-2".to_string(),
                    position: Position { x: 10, y: 10 },
                    mode: None,
                    scale: None,
                    transform: None,
                }],
            },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(!response.ok);
        assert_eq!(response.error.unwrap().code, ErrorCode::LayoutOverlaps);
        assert!(client.actions.is_empty());
        assert_eq!(state.mode, Mode::Auto);
    }

    #[test]
    fn profile_draft_request_carries_the_profile() {
        let request: ControlRequest = serde_json::from_str(
            r#"{"type":"apply_profile_draft","profile":{"name":"home","outputs":[{"match":{"connector":"DP-1"},"scale":1.25}]}}"#,
        )
        .unwrap();

        let ControlRequest::ApplyProfileDraft { profile } = request else {
            panic!("expected apply_profile_draft");
        };
        assert_eq!(profile.name, "home");
        assert_eq!(profile.outputs[0].scale, Some(1.25));
    }

    #[test]
    fn profile_draft_is_applied_without_changing_the_config() {
        let config = config("home");
        let mut draft = config.profiles[0].clone();
        draft.outputs[0].scale = Some(1.25);
        let mut state = DaemonState::new(config.clone());
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response = handle_control_request(
            ControlRequest::ApplyProfileDraft { profile: draft },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(response.ok);
        assert_eq!(state.mode, Mode::ManualLayout);
        assert_eq!(state.config, config);
        assert_eq!(
            client.actions,
            vec![("DP-1".to_string(), OutputAction::Scale(1.25))]
        );
        assert_eq!(state.last_apply.unwrap().profile, "home");
    }

    #[test]
    fn profile_draft_that_cannot_be_planned_changes_nothing() {
        let mut draft = config("home").profiles[0].clone();
        draft.outputs[0].mode = Some("640x480@60".parse().unwrap());
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response = handle_control_request(
            ControlRequest::ApplyProfileDraft { profile: draft },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert_eq!(response.error.unwrap().code, ErrorCode::PlanFailed);
        assert!(client.actions.is_empty());
        assert_eq!(state.mode, Mode::Auto);
    }

    #[test]
    fn manual_layout_normalizes_positions_before_apply() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1"), output("DP-2")]);

        let response = handle_control_request(
            ControlRequest::ApplyManualLayout {
                placements: vec![
                    ManualOutputPlacement {
                        output: "DP-1".to_string(),
                        position: Position { x: -100, y: -50 },
                        mode: None,
                        scale: None,
                        transform: None,
                    },
                    ManualOutputPlacement {
                        output: "DP-2".to_string(),
                        position: Position { x: 3_340, y: -50 },
                        mode: None,
                        scale: None,
                        transform: None,
                    },
                ],
            },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(response.ok);
        assert_eq!(
            client.actions,
            vec![
                (
                    "DP-1".into(),
                    OutputAction::Position(Position { x: 0, y: 0 })
                ),
                (
                    "DP-2".into(),
                    OutputAction::Position(Position { x: 3_440, y: 0 })
                ),
            ]
        );
        assert_eq!(state.outputs[0].logical.as_ref().unwrap().x, 0);
        assert_eq!(state.outputs[1].logical.as_ref().unwrap().x, 3_440);
    }

    #[test]
    fn enabling_auto_apply_clears_manual_layout() {
        let mut state = DaemonState::new(config("home"));
        state.mode = Mode::ManualLayout;
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response = handle_control_request(
            ControlRequest::SetAutoMode { enabled: true },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(response.ok);
        assert_eq!(state.mode, Mode::Auto);
        assert_eq!(state.selected_profile.as_deref(), Some("home"));
    }

    #[test]
    fn missing_profile_uses_stable_error_code() {
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response = handle_control_request(
            ControlRequest::ActivateProfile {
                profile: "missing".to_string(),
            },
            &mut state,
            &mut client,
            Path::new("unused.toml"),
        );

        assert!(!response.ok);
        assert_eq!(response.error.unwrap().code, ErrorCode::ProfileNotFound);
    }

    #[test]
    fn reload_config_replaces_state_config() {
        let path = temp_config_path();
        fs::write(&path, config_toml("office")).unwrap();
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1")]);

        let response =
            handle_control_request(ControlRequest::ReloadConfig, &mut state, &mut client, &path);

        let _ = fs::remove_file(path);
        assert!(response.ok);
        assert_eq!(state.config.profiles[0].name, "office");
    }

    #[test]
    fn reload_config_ends_manual_layout_mode() {
        let path = temp_config_path();
        fs::write(&path, config_toml("home")).unwrap();
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1"), output("DP-2")]);
        let manual_layout = handle_control_request(
            ControlRequest::ApplyManualLayout {
                placements: vec![ManualOutputPlacement {
                    output: "DP-2".to_string(),
                    position: Position { x: 3_440, y: 0 },
                    mode: None,
                    scale: None,
                    transform: None,
                }],
            },
            &mut state,
            &mut client,
            &path,
        );

        let response =
            handle_control_request(ControlRequest::ReloadConfig, &mut state, &mut client, &path);

        let _ = fs::remove_file(path);
        assert!(manual_layout.ok);
        let status = response.data.unwrap();
        assert_eq!(status["auto_apply"], true);
        assert_eq!(status["manual_layout"], false);
        assert_eq!(status["selected_profile"], "home");
    }

    #[test]
    fn reload_config_drops_manual_profile() {
        let path = temp_config_path();
        fs::write(&path, config_toml("home")).unwrap();
        let mut state = DaemonState::new(config("home"));
        let mut client = FakeClient::new(vec![output("DP-1")]);
        let activation = handle_control_request(
            ControlRequest::ActivateProfile {
                profile: "home".to_string(),
            },
            &mut state,
            &mut client,
            &path,
        );

        let response =
            handle_control_request(ControlRequest::ReloadConfig, &mut state, &mut client, &path);

        let _ = fs::remove_file(path);
        assert!(activation.ok);
        let status = response.data.unwrap();
        assert_eq!(status["auto_apply"], true);
        assert_eq!(status["manual_profile"], serde_json::Value::Null);
    }

    fn config(name: &str) -> Config {
        Config {
            version: 1,
            daemon: DaemonConfig::default(),
            profiles: vec![Profile {
                name: name.to_string(),
                priority: 100,
                enabled: true,
                condition: ProfileCondition {
                    all_connected: vec![MonitorMatcher {
                        connector: Some("DP-1".to_string()),
                        ..MonitorMatcher::default()
                    }],
                    ..ProfileCondition::default()
                },
                outputs: vec![ProfileOutput {
                    matcher: MonitorMatcher {
                        connector: Some("DP-1".to_string()),
                        ..MonitorMatcher::default()
                    },
                    enabled: Some(true),
                    mode: Some("3440x1440@59.973".parse().unwrap()),
                    scale: Some(1.5),
                    transform: None,
                    position: Some(Position { x: 0, y: 0 }),
                    vrr: None,
                }],
            }],
        }
    }

    fn config_toml(name: &str) -> String {
        format!(
            r#"
version = 1

[[profiles]]
name = "{name}"
priority = 100

[profiles.condition]
all_connected = [{{ connector = "DP-1" }}]

[[profiles.outputs]]
match = {{ connector = "DP-1" }}
enabled = true
mode = "3440x1440@59.973"
position = {{ x = 0, y = 0 }}
"#
        )
    }

    fn temp_config_path() -> PathBuf {
        let nanos = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        env::temp_dir().join(format!("niri-monitors-test-{nanos}.toml"))
    }

    fn output(connector: &str) -> NiriOutput {
        let x = match connector {
            "DP-1" => 0,
            "DP-2" => 4_000,
            _ => 8_000,
        };

        NiriOutput {
            connector: connector.to_string(),
            make: "Dell Inc.".to_string(),
            model: "DELL U3419W".to_string(),
            serial: Some("7VK66T2".to_string()),
            description: "Dell Inc. DELL U3419W 7VK66T2".to_string(),
            modes: vec![NiriMode {
                width: 3440,
                height: 1440,
                refresh_millihz: 59973,
                is_preferred: true,
            }],
            current_mode: Some(0),
            is_custom_mode: false,
            logical: Some(LogicalOutput {
                x,
                y: 0,
                width: 3440,
                height: 1440,
                scale: 1.0,
                transform: Transform::Normal,
            }),
            vrr_supported: true,
            vrr_enabled: false,
        }
    }

    struct FakeClient {
        outputs: Vec<NiriOutput>,
        actions: Vec<(String, OutputAction)>,
        fail_after: Option<usize>,
    }

    impl FakeClient {
        fn new(outputs: Vec<NiriOutput>) -> Self {
            Self {
                outputs,
                actions: Vec::new(),
                fail_after: None,
            }
        }
    }

    impl NiriClient for FakeClient {
        fn outputs(&mut self) -> Result<Vec<NiriOutput>, NiriError> {
            Ok(self.outputs.clone())
        }

        fn apply_output_action(
            &mut self,
            output: &str,
            action: OutputAction,
        ) -> Result<(), NiriError> {
            if self.fail_after == Some(self.actions.len()) {
                self.fail_after = None;
                return Err(NiriError::NiriReply("injected failure".into()));
            }
            if let Some(logical) = self
                .outputs
                .iter_mut()
                .find(|candidate| candidate.connector == output)
                .and_then(|candidate| candidate.logical.as_mut())
            {
                match &action {
                    OutputAction::Position(position) => {
                        logical.x = position.x;
                        logical.y = position.y;
                    }
                    OutputAction::Scale(scale) => logical.scale = *scale,
                    OutputAction::Transform(transform) => logical.transform = *transform,
                    _ => {}
                }
            }
            self.actions.push((output.to_string(), action));
            Ok(())
        }
    }
}
