use tumpel_api::types::ChannelWelcome;

#[test]
fn a_welcome_keeps_left_out_holds_apart_from_an_empty_list() {
    for (wire, holds) in [
        (r#"{"type":"Welcome","hostId":"hst_01","protocolVersion":46}"#, None),
        (
            r#"{"type":"Welcome","hostId":"hst_01","protocolVersion":47,"holds":[]}"#,
            Some(0),
        ),
        (
            r#"{"type":"Welcome","hostId":"hst_01","protocolVersion":47,"holds":[{"sessionId":"ses_01","boxId":"box_01","boxRetention":"Auto","idleSeconds":900,"snapshotCurrent":false}]}"#,
            Some(1),
        ),
    ] {
        let welcome: ChannelWelcome = serde_json::from_str(wire).unwrap();
        assert_eq!(welcome.holds.as_ref().map(Vec::len), holds, "{wire}");
        assert_eq!(
            serde_json::to_value(&welcome).unwrap(),
            serde_json::from_str::<serde_json::Value>(wire).unwrap()
        );
    }
}

#[test]
fn a_welcome_with_null_holds_carries_none_and_is_written_without_them() {
    let welcome: ChannelWelcome =
        serde_json::from_str(r#"{"type":"Welcome","hostId":"hst_01","protocolVersion":47,"holds":null}"#).unwrap();
    assert_eq!(welcome.holds, None);
    assert_eq!(
        serde_json::to_value(&welcome).unwrap(),
        serde_json::json!({"type": "Welcome", "hostId": "hst_01", "protocolVersion": 47})
    );
}
