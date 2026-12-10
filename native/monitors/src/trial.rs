use crate::config::write_atomic;
use crate::daemon::{DaemonState, LastApply, Mode};
use crate::matching::profile_matches_outputs;
use crate::model::{ManualOutputPlacement, Profile};
use crate::niri::apply::{
    ApplyPlan, PlannedOutputAction, build_apply_plan, build_manual_layout_plan, execute_apply_plan,
};
use crate::niri::ipc::{NiriClient, OutputAction};
use crate::niri::output::NiriOutput;
use crate::recovery::restore_outputs;
use serde::{Deserialize, Serialize};
use std::fs;
use std::io;
use std::path::PathBuf;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

const TRIAL_DURATION: Duration = Duration::from_secs(15);

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "snake_case")]
pub enum TrialTarget {
    Saved {
        name: String,
    },
    Draft {
        profile: Profile,
        #[serde(default)]
        expected_outputs: Option<Vec<NiriOutput>>,
    },
    Layout {
        placements: Vec<ManualOutputPlacement>,
    },
}

#[derive(Debug, Clone)]
pub struct PendingTrial {
    id: String,
    deadline: Instant,
    before: Vec<NiriOutput>,
    applied: Vec<NiriOutput>,
    keep_mode: Mode,
    confirmed_actions: Vec<PlannedOutputAction>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct TrialStatus {
    pub id: String,
    pub remaining_ms: u64,
}

impl PendingTrial {
    pub fn status(&self) -> TrialStatus {
        TrialStatus {
            id: self.id.clone(),
            remaining_ms: self
                .deadline
                .saturating_duration_since(Instant::now())
                .as_millis() as u64,
        }
    }

    fn expired(&self) -> bool {
        Instant::now() >= self.deadline
    }
}

#[derive(Debug, Clone)]
pub struct TrialStorage {
    pub path: PathBuf,
    pub compositor: PathBuf,
}

#[derive(Serialize, Deserialize)]
struct RecoveryRecord {
    compositor: PathBuf,
    outputs: Vec<NiriOutput>,
    mode: Mode,
}

impl TrialStorage {
    fn record(
        &self,
        outputs: &[NiriOutput],
        mode: &Mode,
    ) -> Result<(), Box<dyn std::error::Error>> {
        let record = RecoveryRecord {
            compositor: self.compositor.clone(),
            outputs: outputs.to_vec(),
            mode: mode.clone(),
        };
        write_atomic(&self.path, &serde_json::to_vec(&record)?, true)?;
        Ok(())
    }

    fn clear(&self) -> io::Result<()> {
        match fs::remove_file(&self.path) {
            Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(()),
            result => result,
        }
    }

    pub fn recover(
        &self,
        client: &mut impl NiriClient,
    ) -> Result<Option<Mode>, Box<dyn std::error::Error>> {
        let data = match fs::read(&self.path) {
            Ok(data) => data,
            Err(error) if error.kind() == io::ErrorKind::NotFound => return Ok(None),
            Err(error) => return Err(error.into()),
        };
        let record: RecoveryRecord = serde_json::from_slice(&data)?;
        let mode = if record.compositor == self.compositor {
            restore_outputs(client, &record.outputs)?;
            Some(record.mode)
        } else {
            None
        };
        self.clear()?;
        Ok(mode)
    }
}

pub fn plan_trial(
    state: &DaemonState,
    target: TrialTarget,
    before: &[NiriOutput],
) -> Result<(ApplyPlan, Mode), Box<dyn std::error::Error>> {
    let mut config = state.config.clone();
    config.daemon.prevent_disable_all = true;
    let result = match target {
        TrialTarget::Saved { name } => {
            let profile = config
                .profiles
                .iter()
                .find(|profile| profile.name == name && profile.enabled)
                .ok_or("profile is missing or disabled")?;
            if !profile_matches_outputs(profile, before) {
                return Err("profile does not match the connected monitors".into());
            }
            (
                build_apply_plan(&config, profile, before)?,
                Mode::ManualProfile(name),
            )
        }
        TrialTarget::Draft {
            profile,
            expected_outputs,
        } => {
            if expected_outputs
                .as_deref()
                .is_some_and(|expected| !same_layout(expected, before))
            {
                return Err("the monitor layout changed while you were editing it".into());
            }
            if !profile_matches_outputs(&profile, before) {
                return Err("the draft requires monitors that are unavailable".into());
            }
            (
                build_apply_plan(&config, &profile, before)?,
                Mode::ManualLayout,
            )
        }
        TrialTarget::Layout { placements } => (
            build_manual_layout_plan(before, &placements)?,
            Mode::ManualLayout,
        ),
    };
    if let Some(action) = result.0.actions.iter().find(|action| {
        !action.after_confirmation
            && matches!(
                action.action,
                OutputAction::Mode { .. } | OutputAction::Disable
            )
            && before
                .iter()
                .any(|output| output.connector == action.output && output.is_custom_mode)
    }) {
        return Err(format!(
            "{} is using a custom mode that cannot be restored by a trial",
            action.output
        )
        .into());
    }
    Ok(result)
}

pub fn begin_trial(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
    target: TrialTarget,
) -> Result<(), Box<dyn std::error::Error>> {
    if state.trial.is_some() {
        return Err("another monitor change is awaiting confirmation".into());
    }

    let before = client.outputs()?;
    let (mut plan, keep_mode) = plan_trial(state, target, &before)?;
    if plan.actions.is_empty() {
        state.selected_profile = keep_mode.manual_profile().map(str::to_owned);
        state.mode = keep_mode;
        state.outputs = before;
        state.last_apply = Some(LastApply::succeeded(plan.profile, plan.warnings));
        return Ok(());
    }

    if let Some(storage) = &state.trial_storage {
        storage.record(&before, &state.mode)?;
    }
    // IPC cannot read settings on disabled outputs or identify on-demand VRR.
    // Wait for confirmation before writing anything we cannot restore.
    let mut confirmed_actions = Vec::new();
    plan.actions.retain(|action| {
        if action.after_confirmation || matches!(action.action, OutputAction::Vrr(_)) {
            confirmed_actions.push(action.clone());
            false
        } else {
            true
        }
    });
    state.trial = Some(PendingTrial {
        id: SystemTime::now()
            .duration_since(UNIX_EPOCH)?
            .as_nanos()
            .to_string(),
        deadline: Instant::now() + TRIAL_DURATION,
        before,
        applied: Vec::new(),
        keep_mode,
        confirmed_actions,
    });

    let applied = execute_apply_plan(client, &plan)
        .map_err(|error| error.to_string())
        .and_then(|_| client.outputs().map_err(|error| error.to_string()));
    match applied {
        Ok(outputs) => {
            state.trial.as_mut().expect("trial was created").applied = outputs.clone();
            state.outputs = outputs;
            state.last_apply = Some(LastApply::succeeded(plan.profile, plan.warnings));
            Ok(())
        }
        Err(apply_error) => {
            let message = match revert_trial(state, client) {
                Ok(()) => apply_error,
                Err(error) => {
                    format!("{apply_error}. Could not restore the previous layout: {error}")
                }
            };
            state.last_apply = Some(LastApply::failed(plan.profile, plan.warnings, &message));
            Err(message.into())
        }
    }
}

pub fn finish_trial(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
    id: &str,
    keep: bool,
) -> Result<(), Box<dyn std::error::Error>> {
    let trial = state
        .trial
        .as_ref()
        .filter(|trial| trial.id == id)
        .ok_or("this monitor change is no longer pending")?;
    if !keep || trial.expired() || !same_layout(&client.outputs()?, &trial.applied) {
        return revert_trial(state, client);
    }

    if let Some(storage) = &state.trial_storage {
        storage.clear()?;
    }
    let trial = state.trial.take().expect("trial was verified");
    state.selected_profile = trial.keep_mode.manual_profile().map(str::to_owned);
    state.mode = trial.keep_mode;
    let plan = ApplyPlan {
        profile: state.last_apply.as_ref().map_or_else(
            || "Confirm monitor settings".into(),
            |last_apply| last_apply.profile.clone(),
        ),
        actions: trial.confirmed_actions,
        warnings: Vec::new(),
    };
    if let Err(error) = execute_apply_plan(client, &plan) {
        state.last_apply = Some(LastApply::failed(plan.profile, plan.warnings, &error));
        return Err(error.into());
    }
    state.outputs = client.outputs()?;
    Ok(())
}

pub fn check_trial(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
) -> Result<(), Box<dyn std::error::Error>> {
    if let Some(trial) = &state.trial
        && (trial.expired() || !same_layout(&client.outputs()?, &trial.applied))
    {
        revert_trial(state, client)?;
    }
    Ok(())
}

fn revert_trial(
    state: &mut DaemonState,
    client: &mut impl NiriClient,
) -> Result<(), Box<dyn std::error::Error>> {
    let trial = state
        .trial
        .as_ref()
        .expect("only pending trials can be reverted");
    state.outputs = restore_outputs(client, &trial.before)?;
    if let Some(storage) = &state.trial_storage {
        storage.clear()?;
    }
    state.trial = None;
    Ok(())
}

fn same_layout(left: &[NiriOutput], right: &[NiriOutput]) -> bool {
    left.len() == right.len()
        && left.iter().zip(right).all(|(left, right)| {
            left.connector == right.connector
                && left.description == right.description
                && left.logical == right.logical
                && left.active_mode() == right.active_mode()
        })
}
