use tumpel_api::types::PrebuildRepositoryPatch;

#[test]
fn an_onboarding_patch_keeps_left_out_secret_sets_apart_from_an_empty_list() {
    for (wire, sets) in [
        (r#"{"primeOnPush":true}"#, None),
        (r#"{"secretSetIds":[]}"#, Some(0)),
        (r#"{"secretSetIds":["set-1"]}"#, Some(1)),
    ] {
        let patch: PrebuildRepositoryPatch = serde_json::from_str(wire).unwrap();
        assert_eq!(patch.secret_set_ids.as_ref().map(|sets| sets.len()), sets, "{wire}");
        assert_eq!(
            serde_json::to_value(&patch).unwrap(),
            serde_json::from_str::<serde_json::Value>(wire).unwrap()
        );
    }
}
