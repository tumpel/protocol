use tumpel_api::types::GuestMessage;

#[test]
fn a_guest_turn_end_round_trips_with_and_without_a_plan_reset() {
    for wire in [
        r#"{"type":"TurnEnd","turnId":"trn_01","reason":"Completed","lastLineSeq":1,"detail":""}"#,
        r#"{"type":"TurnEnd","turnId":"trn_01","reason":"HarnessExited","lastLineSeq":1,"detail":"Plan usage limit reached","planLimitResetsAt":"2026-12-06T23:00:00-05:00"}"#,
    ] {
        let frame: GuestMessage = serde_json::from_str(wire).unwrap();
        assert!(matches!(frame, GuestMessage::TurnEnd(_)));
        assert_eq!(
            serde_json::to_value(&frame).unwrap(),
            serde_json::from_str::<serde_json::Value>(wire).unwrap()
        );
    }
}
