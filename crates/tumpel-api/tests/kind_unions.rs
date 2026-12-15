use serde_json::json;
use tumpel_api::types::{
    TenantApiLandToolVersionResultLanded as LandToolVersionResult,
    TenantApiSetSecretMemberResultSet as SetSecretMemberResult,
};

#[test]
fn a_conflict_decodes_as_a_conflict_not_as_a_missing_set() {
    let wire = json!({"kind": "Conflict", "constraint": "name"});
    let result: SetSecretMemberResult = serde_json::from_value(wire.clone()).unwrap();
    match &result {
        SetSecretMemberResult::SetConflict(conflict) => assert_eq!(conflict.constraint.as_str(), "name"),
        other => panic!("decoded the wrong variant: {other:?}"),
    }
    assert_eq!(serde_json::to_value(result).unwrap(), wire);
}

#[test]
fn an_inferred_kind_union_preserves_unknown_values_and_rejects_malformed_known_values() {
    let wire = json!({"kind": "FutureResult", "detail": "keep this"});
    let result: SetSecretMemberResult = serde_json::from_value(wire.clone()).unwrap();
    assert_eq!(result, SetSecretMemberResult::Unrecognised(wire.clone()));
    assert_eq!(serde_json::to_value(result).unwrap(), wire);

    let error = serde_json::from_value::<SetSecretMemberResult>(json!({"kind": "Conflict"})).unwrap_err();
    assert!(error.to_string().contains("missing field `constraint`"), "{error}");
}

#[test]
fn repeated_kind_values_still_decode_each_payload_shape() {
    let ready: LandToolVersionResult = serde_json::from_value(json!({
        "kind": "Landed",
        "state": "Ready",
        "toolVersion": 1,
        "digest": "0000000000000000000000000000000000000000000000000000000000000000",
        "sizeBytes": 1
    }))
    .unwrap();
    assert!(matches!(ready, LandToolVersionResult::LandedReady(_)));

    let refused: LandToolVersionResult = serde_json::from_value(json!({
        "kind": "Landed",
        "state": "Refused",
        "toolVersion": 1,
        "detail": "the uploaded archive is invalid",
        "digest": "0000000000000000000000000000000000000000000000000000000000000000",
        "sizeBytes": 1
    }))
    .unwrap();
    match &refused {
        LandToolVersionResult::LandedRefused(refusal) => {
            assert_eq!(refusal.detail.as_str(), "the uploaded archive is invalid");
        }
        other => panic!("decoded the wrong variant: {other:?}"),
    }
}
