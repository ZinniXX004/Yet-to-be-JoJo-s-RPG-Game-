//! Immutable facts produced by resolution. The presentation animates them and recomputes nothing.
//!
//! No field may be purely visual, such as screen shake or timing; that belongs in Godot.
//! No event may carry a value that is merely plausible. Status damage and healing have no actor,
//! so they are [`Event::StatusDamaged`] and [`Event::StatusHealed`].

use serde::{Deserialize, Serialize};

use crate::battle::BattleOutcome;
use crate::data::{Element, StatusKind};

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "kind", rename_all = "snake_case")]
pub enum Event {
    BattleStarted {
        seed: u64,
    },
    TurnStarted {
        actor: usize,
        tick: u64,
    },
    TurnSkipped {
        actor: usize,
        reason: String,
    },
    ActionUsed {
        actor: usize,
        skill: String,
        name: String,
    },
    Waited {
        actor: usize,
    },
    SpConsumed {
        actor: usize,
        amount: i32,
    },
    Missed {
        actor: usize,
        target: usize,
    },
    /// One combatant hurt another. `actor` is always a real attacker.
    Damaged {
        actor: usize,
        target: usize,
        amount: i32,
        crit: bool,
        element: Element,
    },
    /// Damage from a status the target carries, such as bleed.
    /// No `actor`, `element` or `crit`: whoever applied it may be dead, and nothing is rolled.
    StatusDamaged {
        target: usize,
        status: StatusKind,
        amount: i32,
    },
    /// HP restored through an action. `actor` is always a real healer.
    /// A self-heal has the same `actor` and `target`, and must be counted once.
    Healed {
        actor: usize,
        target: usize,
        amount: i32,
    },
    /// HP restored by a status, such as regeneration. No `actor`, because nobody acted.
    StatusHealed {
        target: usize,
        status: StatusKind,
        amount: i32,
    },
    StatusApplied {
        target: usize,
        status: StatusKind,
        potency: i32,
        duration: u8,
    },
    StatusResisted {
        target: usize,
        status: StatusKind,
    },
    StatusExpired {
        target: usize,
        status: StatusKind,
    },
    TempoLocked {
        target: usize,
        ticks: u32,
    },
    /// A lock that did not land, because its target has not had a turn since the last one.
    TempoLockResisted {
        target: usize,
    },
    Downed {
        target: usize,
    },
    BattleEnded {
        outcome: BattleOutcome,
    },
}
