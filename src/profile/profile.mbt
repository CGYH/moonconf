///|
/// Immutable description of the P0 conformance boundary.
#derive(@debug.Debug, Eq)
pub(all) struct P0Profile {
  name : String
  netconf_standard : String
  yang_standard : String
  supported : Array[String]
  excluded : Array[String]
}

///|
/// Return the declared P0 scope. This is a scope descriptor, not a claim that
/// every listed capability has already passed acceptance.
pub fn P0Profile::current() -> P0Profile {
  {
    name: "moonconf-p0-v1",
    netconf_standard: "RFC 6241 (NETCONF 1.1)",
    yang_standard: "RFC 7950 (YANG 1.1)",
    supported: [
      "YANG P0 statements and builtin types", "YANG/XML instance mapping", "NETCONF hello/rpc/rpc-reply",
      "eight offline operations", "rpc-error and classic framing",
    ],
    excluded: [
      "SSH/TLS transport", "RESTCONF and notifications", "real datastore execution",
      "complete YANG semantic evaluation", "chunked framing",
    ],
  }
}

///|
/// Resource limits for untrusted text and in-memory models. These limits are
/// defensive boundaries, not latency, throughput or memory SLAs.
#derive(@debug.Debug, Eq)
pub(all) struct ProcessingLimits {
  max_text_chars : Int32
  max_output_chars : Int32
  max_xml_depth : Int32
  max_yang_depth : Int32
  max_xml_nodes : Int32
  max_frames : Int32
  max_errors : Int32
}

///|
/// Conservative defaults suitable for offline fixtures; callers may override
/// individual fields through explicit struct construction.
pub fn ProcessingLimits::default() -> ProcessingLimits {
  {
    max_text_chars: 1_000_000,
    max_output_chars: 2_000_000,
    max_xml_depth: 64,
    max_yang_depth: 64,
    max_xml_nodes: 100_000,
    max_frames: 1_024,
    max_errors: 256,
  }
}

///|
/// Exact, reproducible toolchain fields captured by the host.
#derive(@debug.Debug, Eq)
pub(all) struct ToolchainEvidence {
  moon : String
  moonc : String
  moonrun : String
  core : String
}

///|
pub const MOONC_BASELINE : String = "v1.0.0-rc1+3c0520448"

///|
pub const MOON_BASELINE : String = "0.1.20261126 (ccd306a)"

///|
/// Expected baseline values only. Hosts must still run version commands and
/// store their actual output; constructing this value is not test evidence.
pub fn ToolchainEvidence::expected_baseline() -> ToolchainEvidence {
  {
    moon: MOON_BASELINE,
    moonc: MOONC_BASELINE,
    moonrun: MOON_BASELINE,
    core: MOONC_BASELINE,
  }
}

///|
/// Check exact baseline correspondence and reject fuzzy version descriptions.
pub fn ToolchainEvidence::matches_baseline(self : ToolchainEvidence) -> Bool {
  self.moon == MOON_BASELINE &&
  self.moonc == MOONC_BASELINE &&
  self.moonrun == MOON_BASELINE &&
  self.core == MOONC_BASELINE
}

///|
pub fn p0_profile_name() -> String {
  P0Profile::current().name
}
