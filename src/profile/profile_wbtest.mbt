///|
test "P0 profile keeps standards and exclusions separate" {
  let profile = P0Profile::current()
  assert_eq(profile.name, "moonconf-p0-v1")
  assert_eq(profile.netconf_standard, "RFC 6241 (NETCONF 1.1)")
  assert_eq(profile.yang_standard, "RFC 7950 (YANG 1.1)")
  let mut nonempty = 0
  for item in profile.supported {
    if item.length() > 0 {
      nonempty += 1
    }
  }
  assert_eq(nonempty, 5)
  assert_true(profile.excluded.length() >= 5)
}

///|
test "processing limits and exact toolchain baseline" {
  let limits = ProcessingLimits::default()
  assert_true(limits.max_text_chars > 0)
  assert_true(limits.max_output_chars > limits.max_text_chars)
  assert_true(limits.max_xml_depth > 0)
  assert_true(limits.max_yang_depth > 0)
  assert_true(limits.max_xml_nodes > 0)
  assert_true(limits.max_frames > 0)
  assert_true(limits.max_errors > 0)
  assert_true(ToolchainEvidence::expected_baseline().matches_baseline())
  let fuzzy = {
    moon: "1.x",
    moonc: MOONC_BASELINE,
    moonrun: MOON_BASELINE,
    core: MOONC_BASELINE,
  }
  assert_false(fuzzy.matches_baseline())
}
