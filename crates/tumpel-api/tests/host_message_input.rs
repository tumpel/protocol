use tumpel_api::types::{TenantApiForwardedHostMessage, TenantApiHostMessageInput};

#[test]
fn suspension_reports_reach_the_tenant_as_their_own_messages_not_box_gone() {
    let suspended: TenantApiHostMessageInput = serde_json::from_value(serde_json::json!({
        "tenantId": "tenant-1",
        "hostId": "host-1",
        "message": { "type": "BoxSuspended", "sessionId": "session-1", "boxId": "box-1", "diskBytes": 4096 },
    }))
    .unwrap();
    assert!(matches!(
        suspended.message,
        TenantApiForwardedHostMessage::BoxSuspended(_)
    ));

    let evicted: TenantApiHostMessageInput = serde_json::from_value(serde_json::json!({
        "tenantId": "tenant-1",
        "hostId": "host-1",
        "message": { "type": "SuspendedDiskEvicted", "sessionId": "session-1", "boxId": "box-1", "diskBytes": 4096 },
    }))
    .unwrap();
    assert!(matches!(
        evicted.message,
        TenantApiForwardedHostMessage::SuspendedDiskEvicted(_)
    ));

    let gone: TenantApiHostMessageInput = serde_json::from_value(serde_json::json!({
        "tenantId": "tenant-1",
        "hostId": "host-1",
        "message": { "type": "BoxGone", "sessionId": "session-1", "boxId": "box-1" },
    }))
    .unwrap();
    assert!(matches!(gone.message, TenantApiForwardedHostMessage::BoxGone(_)));
}

#[test]
fn a_host_report_with_an_unknown_type_reaches_the_tenant_unrecognised() {
    let input: TenantApiHostMessageInput = serde_json::from_value(serde_json::json!({
        "tenantId": "tenant-1",
        "hostId": "host-1",
        "message": { "type": "FutureReport", "sessionId": "session-1", "boxId": "box-1" },
    }))
    .unwrap();
    assert!(matches!(input.message, TenantApiForwardedHostMessage::Unrecognised(_)));
}
