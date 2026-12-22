//! Turns whole floats back into integers, once, before deserialization.
//!
//! Godot's JSON has no integer type: `95` returns as `95.0`, which `serde` refuses for an `i32`.
//! Do not change the schema to floats instead: float arithmetic differs between platforms and
//! would break determinism. Nothing here computes with floats, and it runs before any state exists.

use serde_json::Value;

/// Recursively turns every float without a fractional part into an integer.
/// Strings, real fractions and values outside `i64` stay as they are.
///
/// ```
/// use rpg_core::json_compat::normalize_integral_floats;
/// use serde_json::{json, Value};
///
/// let mut value = json!({ "hp": 95.0, "rate": 1.5 });
/// normalize_integral_floats(&mut value);
///
/// assert_eq!(value["hp"], Value::from(95_i64));
/// assert_eq!(value["rate"], Value::from(1.5_f64));
/// ```
pub fn normalize_integral_floats(value: &mut Value) {
    match value {
        Value::Number(number) => {
            if number.is_i64() || number.is_u64() {
                return;
            }
            let Some(float) = number.as_f64() else {
                return;
            };
            let representable = float >= (i64::MIN as f64) && float <= (i64::MAX as f64);
            if float.fract() == 0.0 && representable {
                *value = Value::Number((float as i64).into());
            }
        }
        Value::Array(items) => items.iter_mut().for_each(normalize_integral_floats),
        Value::Object(entries) => entries.values_mut().for_each(normalize_integral_floats),
        Value::Null | Value::Bool(_) | Value::String(_) => {}
    }
}

/// Parses `json`, applies [`normalize_integral_floats`] and serializes it again.
/// The only error is invalid JSON; schema errors come later, from the real type.
pub fn normalize_json_str(json: &str) -> Result<String, serde_json::Error> {
    let mut value: Value = serde_json::from_str(json)?;
    normalize_integral_floats(&mut value);
    Ok(value.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde::Deserialize;
    use serde_json::json;

    #[test]
    fn integral_floats_become_integers_at_every_depth() {
        let mut value = json!({
            "hp": 95.0,
            "stats": { "spd": 12.0 },
            "list": [{ "potency": 50.0 }, 7.0],
        });

        normalize_integral_floats(&mut value);

        assert_eq!(value["hp"], Value::from(95_i64));
        assert_eq!(value["stats"]["spd"], Value::from(12_i64));
        assert_eq!(value["list"][0]["potency"], Value::from(50_i64));
        assert_eq!(value["list"][1], Value::from(7_i64));
    }

    #[test]
    fn fractional_numbers_are_preserved() {
        let mut value = json!({ "multiplier": 1.5, "tiny": 0.25 });

        normalize_integral_floats(&mut value);

        assert_eq!(value["multiplier"], Value::from(1.5_f64));
        assert_eq!(value["tiny"], Value::from(0.25_f64));
    }

    #[test]
    fn non_numeric_values_are_untouched() {
        let mut value = json!({
            "id": "skill.strike",
            "looks_numeric": "95.0",
            "flag": true,
            "nothing": Value::Null,
        });
        let before = value.clone();

        normalize_integral_floats(&mut value);

        assert_eq!(value, before);
    }

    #[test]
    fn normalized_payload_deserializes_into_an_integer_schema() {
        #[derive(Deserialize)]
        struct Probe {
            hp: i32,
            spd: i32,
        }

        // Exactly what Godot hands the bridge: every number a float.
        let godot_payload = r#"{"hp": 95.0, "spd": 12.0}"#;

        assert!(
            serde_json::from_str::<Probe>(godot_payload).is_err(),
            "guard: without normalization this must fail, or the test proves nothing"
        );

        let normalized = normalize_json_str(godot_payload).expect("valid json");
        let probe: Probe = serde_json::from_str(&normalized).expect("normalized json");

        assert_eq!(probe.hp, 95);
        assert_eq!(probe.spd, 12);
    }

    #[test]
    fn invalid_json_is_reported_not_swallowed() {
        assert!(normalize_json_str("{ not json").is_err());
    }

    /// An integer an f64 cannot hold exactly and a whole float outside i64 both stay as they are.
    #[test]
    fn integers_beyond_f64_precision_and_floats_beyond_i64_are_untouched() {
        let precise = -9_007_199_254_740_993_i64; // -(2^53 + 1)
        let mut value = json!({ "precise": precise, "huge": 1e20 });

        normalize_integral_floats(&mut value);

        assert_eq!(value["precise"], Value::from(precise));
        assert_eq!(value["huge"], Value::from(1e20_f64));
    }
}
