//! Player and AI intent. A command is a request: it is validated first and may be rejected.
//! `target` indexes [`crate::state::BattleState::combatants`]: stable, and free of hash order.

use serde::{Deserialize, Serialize};

use crate::data::Id;

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "snake_case")]
pub enum Command {
    /// Resolves through the basic attack skill in the data, so its numbers need no recompile.
    Attack {
        target: usize,
    },
    Skill {
        skill: Id,
        target: usize,
    },
    Guard,
    /// Yields the turn at half the usual tempo cost.
    /// Always legal, so the scheduler can never deadlock on an actor.
    Wait,
}
