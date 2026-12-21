use std::num::NonZeroU32;

use tumpel_api::types::{LifecycleSeconds, SessionLifecycleTimersUpdate};

#[test]
fn a_timer_takes_the_typespec_bounds_and_refuses_the_first_value_past_them() {
    assert_eq!("2147483647".parse::<LifecycleSeconds>().unwrap().get(), 2_147_483_647);
    assert!("2147483648".parse::<LifecycleSeconds>().is_err());
    assert!("0".parse::<LifecycleSeconds>().is_err());
    assert!(LifecycleSeconds::try_from(NonZeroU32::new(2_147_483_648).unwrap()).is_err());

    let accepted = r#"{"idleSeconds":1,"suspendedSeconds":300,"stoppedSeconds":2147483647}"#;
    let timers: SessionLifecycleTimersUpdate = serde_json::from_str(accepted).unwrap();
    assert_eq!(
        serde_json::to_value(&timers).unwrap(),
        serde_json::from_str::<serde_json::Value>(accepted).unwrap()
    );

    let refused = r#"{"idleSeconds":1,"suspendedSeconds":300,"stoppedSeconds":2147483648}"#;
    let error = serde_json::from_str::<SessionLifecycleTimersUpdate>(refused).unwrap_err();
    assert!(
        error
            .to_string()
            .contains("LifecycleSeconds: 2147483648 is outside 1 to 2147483647"),
        "{error}"
    );
}
