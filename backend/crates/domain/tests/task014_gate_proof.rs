// TASK-014 gate proof (temporary): deliberate failing test to prove Gate 2 fails.
#[test]
fn gate_proof_deliberate_failure() {
    assert_eq!(
        1, 2,
        "TASK-014 gate proof: deliberate failure must fail Gate 2"
    );
}
