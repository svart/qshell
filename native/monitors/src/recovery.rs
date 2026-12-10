use crate::config::empty_config;
use crate::model::{MonitorMatcher, Position, Profile, ProfileCondition, ProfileOutput};
use crate::niri::apply::{ApplyPlan, ApplyPlanError, build_apply_plan, execute_apply_plan};
use crate::niri::ipc::NiriClient;
use crate::niri::output::NiriOutput;

/// Rebuild the previous layout against the current inventory. Connector reuse
/// must not restore one monitor's settings onto a replacement monitor.
fn restore_plan(
    before: &[NiriOutput],
    current: &[NiriOutput],
) -> Result<ApplyPlan, ApplyPlanError> {
    let restored = before
        .iter()
        .filter(|old| {
            current.iter().any(|now| {
                now.connector == old.connector
                    && now.make == old.make
                    && now.model == old.model
                    && now.serial == old.serial
            })
        })
        .collect::<Vec<_>>();
    let restoring_enabled = restored.iter().any(|old| old.logical.is_some());
    let inventory_changed = restored.len() != before.len() || restored.len() != current.len();
    let mut profile = Profile {
        name: "Restore previous layout".into(),
        priority: 0,
        enabled: true,
        condition: ProfileCondition::default(),
        outputs: restored
            .into_iter()
            .filter(|old| old.logical.is_some() || restoring_enabled)
            .map(|old| ProfileOutput {
                matcher: MonitorMatcher {
                    connector: Some(old.connector.clone()),
                    ..MonitorMatcher::default()
                },
                enabled: Some(old.logical.is_some()),
                mode: (old.logical.is_some() && !old.is_custom_mode)
                    .then(|| old.active_mode().copied().map(Into::into))
                    .flatten(),
                scale: old.logical.as_ref().map(|logical| logical.scale),
                transform: old.logical.as_ref().map(|logical| logical.transform),
                position: old.logical.as_ref().map(|logical| Position {
                    x: logical.x,
                    y: logical.y,
                }),
                vrr: None,
            })
            .collect(),
    };

    if profile.outputs.is_empty() {
        profile.outputs = current
            .first()
            .filter(|_| current.iter().all(|output| output.logical.is_none()))
            .map(|output| ProfileOutput {
                matcher: MonitorMatcher {
                    connector: Some(output.connector.clone()),
                    ..MonitorMatcher::default()
                },
                enabled: Some(true),
                mode: None,
                scale: None,
                transform: None,
                position: None,
                vrr: None,
            })
            .into_iter()
            .collect();
        if profile.outputs.is_empty() {
            return Ok(ApplyPlan {
                profile: profile.name,
                actions: Vec::new(),
                warnings: Vec::new(),
            });
        }
    }

    let config = empty_config();
    match build_apply_plan(&config, &profile, current) {
        // A newly connected screen may occupy an old position. Restore display
        // settings and let the existing placement stand where it still fits.
        Err(ApplyPlanError::OverlappingLayout { .. }) if inventory_changed => {
            for output in &mut profile.outputs {
                output.position = None;
            }
            build_apply_plan(&config, &profile, current)
        }
        result => result,
    }
}

pub fn restore_outputs(
    client: &mut impl NiriClient,
    before: &[NiriOutput],
) -> Result<Vec<NiriOutput>, Box<dyn std::error::Error>> {
    let current = client.outputs()?;
    let plan = restore_plan(before, &current)?;
    execute_apply_plan(client, &plan)?;
    Ok(client.outputs()?)
}
