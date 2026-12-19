use tumpel_api::types::SessionList;

#[test]
fn an_empty_session_list_round_trips_as_an_array() {
    let response: SessionList = serde_json::from_str("[]").unwrap();
    assert_eq!(serde_json::to_string(&response).unwrap(), "[]");
}
