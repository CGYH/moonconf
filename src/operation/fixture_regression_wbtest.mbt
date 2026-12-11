// Generated from committed operation fixtures; do not edit case data here.

///|
test "custom-operation-get-round-trip operation codec" {
  run_operation_success(
    "custom-operation-get-round-trip",
    "<rpc message-id=\"op-get\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get><filter type=\"subtree\"><top xmlns=\"urn:custom:config\"><name/></top></filter></get></rpc>\n]]>]]>",
    [("operation", "get"), ("filter_type", "subtree"), ("filter_root", "top")],
  )
  |> ignore
}

///|
test "custom-operation-get-config-round-trip operation codec" {
  run_operation_success(
    "custom-operation-get-config-round-trip",
    "<rpc message-id=\"op-get-config\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><get-config><source><running/></source><filter type=\"subtree\"><top xmlns=\"urn:custom:config\"/></filter></get-config></rpc>\n]]>]]>",
    [
      ("operation", "get-config"),
      ("source", "running"),
      ("filter_type", "subtree"),
    ],
  )
  |> ignore
}

///|
test "custom-operation-edit-merge-round-trip operation codec" {
  run_operation_success(
    "custom-operation-edit-merge-round-trip",
    "<rpc message-id=\"op-merge\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"merge\"><name>merge</name></top></config></edit-config></rpc>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("edit_operation", "merge"),
      ("target", "running"),
      ("config_root", "top"),
    ],
  )
  |> ignore
}

///|
test "custom-operation-edit-replace-round-trip operation codec" {
  run_operation_success(
    "custom-operation-edit-replace-round-trip",
    "<rpc message-id=\"op-replace\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><candidate/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"replace\"><name>replace</name></top></config></edit-config></rpc>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("edit_operation", "replace"),
      ("target", "candidate"),
      ("config_root", "top"),
    ],
  )
  |> ignore
}

///|
test "custom-operation-edit-create-round-trip operation codec" {
  run_operation_success(
    "custom-operation-edit-create-round-trip",
    "<rpc message-id=\"op-create\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"create\"><name>create</name></top></config></edit-config></rpc>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("edit_operation", "create"),
      ("target", "running"),
      ("config_root", "top"),
    ],
  )
  |> ignore
}

///|
test "custom-operation-edit-delete-round-trip operation codec" {
  run_operation_success(
    "custom-operation-edit-delete-round-trip",
    "<rpc message-id=\"op-delete\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><candidate/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"delete\"><name>delete</name></top></config></edit-config></rpc>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("edit_operation", "delete"),
      ("target", "candidate"),
      ("config_root", "top"),
    ],
  )
  |> ignore
}

///|
test "custom-operation-copy-config-round-trip operation codec" {
  run_operation_success(
    "custom-operation-copy-config-round-trip",
    "<rpc message-id=\"op-copy\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><copy-config><target><startup/></target><source><running/></source></copy-config></rpc>\n]]>]]>",
    [("operation", "copy-config"), ("source", "running"), ("target", "startup")],
  )
  |> ignore
}

///|
test "custom-operation-delete-config-round-trip operation codec" {
  run_operation_success(
    "custom-operation-delete-config-round-trip",
    "<rpc message-id=\"op-delete-config\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><delete-config><target><startup/></target></delete-config></rpc>\n]]>]]>",
    [("operation", "delete-config"), ("target", "startup")],
  )
  |> ignore
}

///|
test "custom-operation-lock-round-trip operation codec" {
  run_operation_success(
    "custom-operation-lock-round-trip",
    "<rpc message-id=\"op-lock\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><lock><target><running/></target></lock></rpc>\n]]>]]>",
    [("operation", "lock"), ("target", "running")],
  )
  |> ignore
}

///|
test "custom-operation-unlock-round-trip operation codec" {
  run_operation_success(
    "custom-operation-unlock-round-trip",
    "<rpc message-id=\"op-unlock\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><unlock><target><candidate/></target></unlock></rpc>\n]]>]]>",
    [("operation", "unlock"), ("target", "candidate")],
  )
  |> ignore
}

///|
test "custom-operation-close-session-round-trip operation codec" {
  run_operation_success(
    "custom-operation-close-session-round-trip",
    "<rpc message-id=\"op-close\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><close-session/></rpc>\n]]>]]>",
    [("operation", "close-session")],
  )
  |> ignore
}

///|
test "custom-operation-edit-invalid-enum operation codec" {
  run_operation_failure(
    "custom-operation-edit-invalid-enum",
    "<rpc message-id=\"op-invalid\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:nc=\"urn:ietf:params:xml:ns:netconf:base:1.0\"><edit-config><target><running/></target><config><top xmlns=\"urn:custom:config\" nc:operation=\"upsert\"><name>invalid</name></top></config></edit-config></rpc>\n]]>]]>",
    "EDIT_CONFIG_OPERATION_INVALID",
    [
      ("operation", "edit-config"),
      ("edit_operation", "upsert"),
      ("path", "/rpc/edit-config/config/top"),
    ],
  )
}

///|
test "rfc6241-e-1-1-lock-candidate operation codec" {
  run_operation_success(
    "rfc6241-e-1-1-lock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><candidate/></target></lock>\n</rpc>",
    [("operation", "lock"), ("target", "candidate")],
  )
  |> ignore
}

///|
test "rfc6241-e-1-1-lock-running operation codec" {
  run_operation_success(
    "rfc6241-e-1-1-lock-running",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><running/></target></lock>\n</rpc>",
    [("operation", "lock"), ("target", "running")],
  )
  |> ignore
}

///|
test "rfc6241-e-1-2-copy-config-checkpoint operation codec" {
  run_operation_success(
    "rfc6241-e-1-2-copy-config-checkpoint",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><url>file://checkpoint.conf</url></target>\n    <source><running/></source>\n  </copy-config>\n</rpc>",
    [("operation", "copy-config"), ("target", "url"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-e-1-3-edit-config-candidate operation codec" {
  run_operation_success(
    "rfc6241-e-1-3-edit-config-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><candidate/></target>\n    <config>\n      <!-- place incoming configuration changes here -->\n    </config>\n  </edit-config>\n</rpc>",
    [
      ("operation", "edit-config"),
      ("target", "candidate"),
      ("edit_operation", "merge"),
    ],
  )
  |> ignore
}

///|
test "rfc6241-e-1-4-edit-config-running operation codec" {
  run_operation_success(
    "rfc6241-e-1-4-edit-config-running",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config>\n      <!-- place incoming configuration changes here -->\n    </config>\n  </edit-config>\n</rpc>",
    [
      ("operation", "edit-config"),
      ("target", "running"),
      ("edit_operation", "merge"),
    ],
  )
  |> ignore
}

///|
test "rfc6241-e-1-6-copy-config-startup operation codec" {
  run_operation_success(
    "rfc6241-e-1-6-copy-config-startup",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><startup/></target>\n    <source><running/></source>\n  </copy-config>\n</rpc>",
    [("operation", "copy-config"), ("target", "startup"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-e-1-7-unlock-candidate operation codec" {
  run_operation_success(
    "rfc6241-e-1-7-unlock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><candidate/></target></unlock>\n</rpc>",
    [("operation", "unlock"), ("target", "candidate")],
  )
  |> ignore
}

///|
test "rfc6241-e-1-7-unlock-running operation codec" {
  run_operation_success(
    "rfc6241-e-1-7-unlock-running",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><running/></target></unlock>\n</rpc>",
    [("operation", "unlock"), ("target", "running")],
  )
  |> ignore
}

///|
test "rfc6241-edit-config-error operation codec" {
  run_operation_success(
    "rfc6241-edit-config-error",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config><top xmlns=\"http://example.com/schema/1.2/config\"><interface><name>Ethernet0/0</name><mtu>1500</mtu></interface></top></config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <rpc-error>\n    <error-type>application</error-type>\n    <error-tag>invalid-value</error-tag>\n    <error-severity>error</error-severity>\n    <error-app-tag>mtu-out-of-range</error-app-tag>\n    <error-path xmlns:t=\"http://example.com/schema/1.2/config\">/t:top/t:interface[t:name=\"Ethernet0/0\"]/t:mtu</error-path>\n    <error-message xml:lang=\"en\">MTU value 25000 is not within range 256..9192</error-message>\n    <error-info><t:bad-element xmlns:t=\"http://example.com/schema/1.2/config\">mtu</t:bad-element><t:bad-value xmlns:t=\"http://example.com/schema/1.2/config\">25000</t:bad-value></error-info>\n  </rpc-error>\n</rpc-reply>\n]]>]]>",
    [("operation", "edit-config"), ("target", "running")],
  )
  |> ignore
}

///|
test "rfc6241-get-config operation codec" {
  run_operation_success(
    "rfc6241-get-config",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\"><users/></top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name><type>superuser</type><full-name>Charlie Root</full-name><company-info><dept>1</dept><id>1</id></company-info></user>\n        <!-- additional <user> elements appear here... -->\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get-config"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s4-1-get-no-parameters operation codec" {
  run_operation_success(
    "rfc6241-s4-1-get-no-parameters",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get/>\n</rpc>",
    [("operation", "get")],
  )
  |> ignore
}

///|
test "rfc6241-s4-2-get-user-id-exchange operation codec" {
  run_operation_success(
    "rfc6241-s4-2-get-user-id-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:ex=\"http://example.net/content/1.0\" ex:user-id=\"fred\">\n  <get/>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\" xmlns:ex=\"http://example.net/content/1.0\" ex:user-id=\"fred\">\n  <data>\n    <!-- contents here... -->\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-1-no-filter-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-1-no-filter-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get/>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <!-- ... entire set of data returned ... -->\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-2-empty-filter-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-2-empty-filter-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n    </filter>\n  </get>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get"), ("filter_type", "subtree")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-3-users-subtree-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-3-users-subtree-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\"><users/></top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name><type>superuser</type><full-name>Charlie Root</full-name><company-info><dept>1</dept><id>1</id></company-info></user>\n        <user><name>fred</name><type>admin</type><full-name>Fred Flintstone</full-name><company-info><dept>2</dept><id>2</id></company-info></user>\n        <user><name>barney</name><type>admin</type><full-name>Barney Rubble</full-name><company-info><dept>2</dept><id>3</id></company-info></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get-config"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-3-users-user-request operation codec" {
  run_operation_success(
    "rfc6241-s6-4-3-users-user-request",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user/></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>",
    [("operation", "get-config"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-4-names-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-4-names-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user><name/></user></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name></user>\n        <user><name>fred</name></user>\n        <user><name>barney</name></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get-config"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-5-one-user-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-5-one-user-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user><name>fred</name></user></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>fred</name><type>admin</type><full-name>Fred Flintstone</full-name><company-info><dept>2</dept><id>2</id></company-info></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get-config"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-6-user-elements-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-6-user-elements-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users><user><name>fred</name><type/><full-name/></user></users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>fred</name><type>admin</type><full-name>Fred Flintstone</full-name></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get-config"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-7-multiple-subtrees-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-7-multiple-subtrees-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <users>\n          <user><name>root</name><company-info/></user>\n          <user><name>fred</name><company-info><id/></company-info></user>\n          <user><name>barney</name><type>superuser</type><company-info><dept/></company-info></user>\n        </users>\n      </top>\n    </filter>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users>\n        <user><name>root</name><company-info><dept>1</dept><id>1</id></company-info></user>\n        <user><name>fred</name><company-info><id>2</id></company-info></user>\n      </users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get-config"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-8-attribute-name-exchange operation codec" {
  run_operation_success(
    "rfc6241-s6-4-8-attribute-name-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n      <t:top xmlns:t=\"http://example.com/schema/1.2/stats\">\n        <t:interfaces><t:interface t:ifName=\"eth0\"/></t:interfaces>\n      </t:top>\n    </filter>\n  </get>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <t:top xmlns:t=\"http://example.com/schema/1.2/stats\">\n      <t:interfaces>\n        <t:interface t:ifName=\"eth0\"><t:ifInOctets>45621</t:ifInOctets><t:ifOutOctets>774344</t:ifOutOctets></t:interface>\n      </t:interfaces>\n    </t:top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get")],
  )
  |> ignore
}

///|
test "rfc6241-s6-4-8-child-name-request operation codec" {
  run_operation_success(
    "rfc6241-s6-4-8-child-name-request",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/stats\">\n        <interfaces><interface><ifName>eth0</ifName></interface></interfaces>\n      </top>\n    </filter>\n  </get>\n</rpc>",
    [("operation", "get")],
  )
  |> ignore
}

///|
test "rfc6241-s7-2-edit-config-delete-interface-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-2-edit-config-delete-interface-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <default-operation>none</default-operation>\n    <config xmlns:xc=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface xc:operation=\"delete\"><name>Ethernet0/0</name></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("target", "running"),
      ("default_operation", "none"),
      ("edit_operation", "delete"),
    ],
  )
  |> ignore
}

///|
test "rfc6241-s7-2-edit-config-delete-ospf-interface-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-2-edit-config-delete-ospf-interface-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <default-operation>none</default-operation>\n    <config xmlns:xc=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <protocols><ospf><area><name>0.0.0.0</name><interfaces><interface xc:operation=\"delete\"><name>192.0.2.4</name></interface></interfaces></area></ospf></protocols>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("target", "running"),
      ("default_operation", "none"),
      ("edit_operation", "delete"),
    ],
  )
  |> ignore
}

///|
test "rfc6241-s7-2-edit-config-replace-interface-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-2-edit-config-replace-interface-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config xmlns:xc=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface xc:operation=\"replace\"><name>Ethernet0/0</name><mtu>1500</mtu><address><name>192.0.2.4</name><prefix-length>24</prefix-length></address></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("target", "running"),
      ("edit_operation", "replace"),
    ],
  )
  |> ignore
}

///|
test "rfc6241-s7-2-edit-config-set-mtu-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-2-edit-config-set-mtu-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <config>\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface><name>Ethernet0/0</name><mtu>1500</mtu></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("target", "running"),
      ("edit_operation", "merge"),
    ],
  )
  |> ignore
}

///|
test "rfc6241-s7-3-copy-config-url-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-3-copy-config-url-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><running/></target>\n    <source><url>https://user:password@example.com/cfg/new.txt</url></source>\n  </copy-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [("operation", "copy-config"), ("target", "running"), ("source", "url")],
  )
  |> ignore
}

///|
test "rfc6241-s7-4-delete-config-startup-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-4-delete-config-startup-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <delete-config>\n    <target><startup/></target>\n  </delete-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [("operation", "delete-config"), ("target", "startup")],
  )
  |> ignore
}

///|
test "rfc6241-s7-5-lock-denied-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-5-lock-denied-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><running/></target></lock>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <rpc-error> <!-- lock failed -->\n    <error-type>protocol</error-type>\n    <error-tag>lock-denied</error-tag>\n    <error-severity>error</error-severity>\n    <error-message>Lock failed, lock is already held</error-message>\n    <error-info>\n      <session-id>454</session-id>\n      <!-- lock is held by NETCONF session 454 -->\n    </error-info>\n  </rpc-error>\n</rpc-reply>\n]]>]]>",
    [("operation", "lock"), ("target", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s7-5-lock-success-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-5-lock-success-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><running/></target></lock>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/> <!-- lock succeeded -->\n</rpc-reply>\n]]>]]>",
    [("operation", "lock"), ("target", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s7-6-unlock-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-6-unlock-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><running/></target></unlock>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [("operation", "unlock"), ("target", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s7-7-get-stats-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-7-get-stats-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get>\n    <filter type=\"subtree\">\n      <top xmlns=\"http://example.com/schema/1.2/stats\">\n        <interfaces><interface><ifName>eth0</ifName></interface></interfaces>\n      </top>\n    </filter>\n  </get>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/stats\">\n      <interfaces><interface><ifName>eth0</ifName><ifInOctets>45621</ifInOctets><ifOutOctets>774344</ifOutOctets></interface></interfaces>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [("operation", "get")],
  )
  |> ignore
}

///|
test "rfc6241-s7-8-close-session-exchange operation codec" {
  run_operation_success(
    "rfc6241-s7-8-close-session-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <close-session/>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [("operation", "close-session")],
  )
  |> ignore
}

///|
test "rfc6241-s8-3-5-1-get-config-candidate operation codec" {
  run_operation_success(
    "rfc6241-s8-3-5-1-get-config-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><candidate/></source>\n  </get-config>\n</rpc>",
    [("operation", "get-config"), ("source", "candidate")],
  )
  |> ignore
}

///|
test "rfc6241-s8-3-5-2-lock-candidate operation codec" {
  run_operation_success(
    "rfc6241-s8-3-5-2-lock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <lock><target><candidate/></target></lock>\n</rpc>",
    [("operation", "lock"), ("target", "candidate")],
  )
  |> ignore
}

///|
test "rfc6241-s8-3-5-2-unlock-candidate operation codec" {
  run_operation_success(
    "rfc6241-s8-3-5-2-unlock-candidate",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <unlock><target><candidate/></target></unlock>\n</rpc>",
    [("operation", "unlock"), ("target", "candidate")],
  )
  |> ignore
}

///|
test "rfc6241-s8-5-5-1-edit-config-rollback-exchange operation codec" {
  run_operation_success(
    "rfc6241-s8-5-5-1-edit-config-rollback-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <edit-config>\n    <target><running/></target>\n    <error-option>rollback-on-error</error-option>\n    <config>\n      <top xmlns=\"http://example.com/schema/1.2/config\">\n        <interface><name>Ethernet0/0</name><mtu>100000</mtu></interface>\n      </top>\n    </config>\n  </edit-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <ok/>\n</rpc-reply>\n]]>]]>",
    [
      ("operation", "edit-config"),
      ("target", "running"),
      ("error_option", "rollback-on-error"),
    ],
  )
  |> ignore
}

///|
test "rfc6241-s8-7-5-1-copy-config-startup operation codec" {
  run_operation_success(
    "rfc6241-s8-7-5-1-copy-config-startup",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <copy-config>\n    <target><startup/></target>\n    <source><running/></source>\n  </copy-config>\n</rpc>",
    [("operation", "copy-config"), ("target", "startup"), ("source", "running")],
  )
  |> ignore
}

///|
test "rfc6241-s8-9-5-1-get-config-xpath-exchange operation codec" {
  run_operation_success(
    "rfc6241-s8-9-5-1-get-config-xpath-exchange",
    "<rpc message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <get-config>\n    <source><running/></source>\n    <!-- get the user named fred -->\n    <filter xmlns:t=\"http://example.com/schema/1.2/config\" type=\"xpath\" select=\"/t:top/t:users/t:user[t:name='fred']\"/>\n  </get-config>\n</rpc>\n]]>]]>\n<rpc-reply message-id=\"101\" xmlns=\"urn:ietf:params:xml:ns:netconf:base:1.0\">\n  <data>\n    <top xmlns=\"http://example.com/schema/1.2/config\">\n      <users><user><name>fred</name><company-info><id>2</id></company-info></user></users>\n    </top>\n  </data>\n</rpc-reply>\n]]>]]>",
    [
      ("operation", "get-config"),
      ("source", "running"),
      ("filter_type", "xpath"),
    ],
  )
  |> ignore
}
