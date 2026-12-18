use tumpel_api::types::TenantApiPersonaPatchChange;

#[test]
fn a_persona_patch_keeps_left_out_files_apart_from_an_empty_list() {
    for (wire, files) in [
        (r#"{"name":"reviewer"}"#, None),
        (r#"{"files":[]}"#, Some(0)),
        (
            r#"{"files":[{"path":"CLAUDE.md","mediaType":"text/markdown","digest":"0000000000000000000000000000000000000000000000000000000000000000","sizeBytes":12}]}"#,
            Some(1),
        ),
    ] {
        let patch: TenantApiPersonaPatchChange = serde_json::from_str(wire).unwrap();
        assert_eq!(patch.files.as_ref().map(|set| set.len()), files, "{wire}");
        assert_eq!(
            serde_json::to_value(&patch).unwrap(),
            serde_json::from_str::<serde_json::Value>(wire).unwrap()
        );
    }
}
