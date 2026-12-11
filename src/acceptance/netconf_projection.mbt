///|
fn request_filter(
  messages : Array[@netconf.NetconfMessage],
) -> @xml.XmlElement? {
  match first_rpc(messages) {
    Some(rpc) =>
      match rpc.operation {
        Get(operation) => operation.filter
        GetConfig(operation) => operation.filter
        _ => None
      }
    None => None
  }
}

///|
fn deepest_xml_node(element : @xml.XmlElement) -> @xml.XmlElement {
  let children = element.element_children()
  if children.length() == 0 {
    element
  } else {
    deepest_xml_node(children[children.length() - 1])
  }
}

///|
fn first_attribute_match(element : @xml.XmlElement) -> String? {
  for attribute in element.attributes {
    let name = attribute.name
    if name.local_name != "type" &&
      name.local_name != "xmlns" &&
      name.prefix != Some("xmlns") &&
      name.namespace_uri != "http://www.w3.org/2000/xmlns/" {
      return Some(name.qualified_name + "=" + attribute.value)
    }
  }
  for child in element.element_children() {
    match first_attribute_match(child) {
      Some(value) => return Some(value)
      None => ()
    }
  }
  None
}

///|
fn first_content_match(element : @xml.XmlElement) -> String? {
  if element.element_children().length() == 0 &&
    element.text_content().length() > 0 {
    return Some(element.name.local_name + "=" + element.text_content())
  }
  for child in element.element_children() {
    match first_content_match(child) {
      Some(value) => return Some(value)
      None => ()
    }
  }
  None
}

///|
fn filter_observation_projection(
  path : String,
  filter : @xml.XmlElement,
) -> SemanticValue? {
  let children = filter.element_children()
  match path {
    "/filter_type" =>
      match filter.attribute("type") {
        Some(attribute) => Some(Text(attribute.value))
        None => Some(Null)
      }
    "/filter_root" | "/containment_node" =>
      if children.length() == 0 {
        Some(Null)
      } else {
        Some(Text(children[0].name.local_name))
      }
    "/selection_node" => Some(Text(deepest_xml_node(filter).name.local_name))
    "/attribute_match" =>
      match first_attribute_match(filter) {
        Some(value) => Some(Text(value))
        None => Some(Null)
      }
    "/content_match" =>
      match first_content_match(filter) {
        Some(value) => Some(Text(value))
        None => Some(Null)
      }
    _ => None
  }
}

///|
fn enhanced_filter_projection(
  path : String,
  filter : @xml.XmlElement,
  round_trip : Bool,
) -> SemanticValue? {
  match path {
    "/message_types" => Some(string_list(["filter"]))
    "/round_trip" => Some(Boolean(round_trip))
    _ => filter_observation_projection(path, filter)
  }
}

///|
fn reply_data_roots(
  messages : Array[@netconf.NetconfMessage],
) -> Array[@xml.XmlElement] {
  let roots : Array[@xml.XmlElement] = []
  for message in messages {
    match message {
      RpcReply(reply) =>
        for root in reply.data {
          roots.push(root)
        }
      _ => ()
    }
  }
  roots
}

///|
fn reply_data_text(
  messages : Array[@netconf.NetconfMessage],
  name : String,
) -> String? {
  let roots = reply_data_roots(messages)
  let mut found : String? = None
  for root in roots {
    match xml_text_last(root, name) {
      Some(value) => found = Some(value)
      None => ()
    }
  }
  found
}

///|
fn reply_data_has(
  messages : Array[@netconf.NetconfMessage],
  name : String,
) -> Bool {
  for root in reply_data_roots(messages) {
    let found : Array[@xml.XmlElement] = []
    collect_xml_named(root, name, found)
    if found.length() > 0 {
      return true
    }
  }
  false
}

///|
fn error_info_text(errors : Array[@netconf.RpcError], name : String) -> String? {
  for error in errors {
    match error.info {
      Some(info) =>
        for child in info.element_children() {
          if child.name.local_name == name {
            return Some(child.text_content())
          }
        }
      None => ()
    }
  }
  None
}

///|
fn explicit_edit_operation(element : @xml.XmlElement) -> String? {
  for attribute in element.attributes {
    if attribute.name.local_name == "operation" &&
      attribute.name.namespace_uri == @operation.NETCONF_BASE_NAMESPACE {
      return Some(attribute.value)
    }
  }
  for child in element.element_children() {
    match explicit_edit_operation(child) {
      Some(value) => return Some(value)
      None => ()
    }
  }
  None
}

///|
fn extension_attribute_names(
  messages : Array[@netconf.NetconfMessage],
) -> Array[String] {
  for message in messages {
    match message {
      RpcReply(reply) =>
        if reply.extension_attributes.length() > 0 {
          let names : Array[String] = []
          for attribute in reply.extension_attributes {
            names.push(attribute.name.qualified_name)
          }
          return names
        }
      _ => ()
    }
  }
  match first_rpc(messages) {
    Some(rpc) => {
      let names : Array[String] = []
      for attribute in rpc.extension_attributes {
        names.push(attribute.name.qualified_name)
      }
      names
    }
    None => []
  }
}

///|
fn enhanced_netconf_projection(
  path : String,
  messages : Array[@netconf.NetconfMessage],
  errors : Array[@netconf.RpcError],
  round_trip : Bool,
) -> SemanticValue? {
  if path == "/filter_type" ||
    path == "/filter_root" ||
    path == "/containment_node" ||
    path == "/selection_node" ||
    path == "/attribute_match" ||
    path == "/content_match" {
    return match request_filter(messages) {
      Some(filter) => filter_observation_projection(path, filter)
      None => None
    }
  }
  match path {
    "/reply_payload" =>
      match first_reply(messages) {
        Some(reply) =>
          if reply.extensions.length() == 0 {
            Some(Null)
          } else {
            Some(Text(reply.extensions[0].name.local_name))
          }
        None => None
      }
    "/bad_attribute" =>
      match error_info_text(errors, "bad-attribute") {
        Some(value) => Some(Text(value))
        None => None
      }
    "/session_id" =>
      match error_info_text(errors, "session-id") {
        Some(value) => Some(Text(value))
        None => None
      }
    "/selected_names" => {
      let names : Array[String] = []
      for root in reply_data_roots(messages) {
        let elements : Array[@xml.XmlElement] = []
        collect_xml_named(root, "name", elements)
        for element in elements {
          names.push(element.text_content())
        }
      }
      Some(string_list(names))
    }
    "/company_info_present" =>
      Some(Boolean(reply_data_has(messages, "company-info")))
    "/if_in_octets" =>
      match reply_data_text(messages, "ifInOctets") {
        Some(value) => Some(Text(value))
        None => None
      }
    "/if_out_octets" =>
      match reply_data_text(messages, "ifOutOctets") {
        Some(value) => Some(Text(value))
        None => None
      }
    "/original_order" => Some(Boolean(round_trip && errors.length() > 0))
    "/returned_attributes" =>
      Some(string_list(extension_attribute_names(messages)))
    "/edit_operation" =>
      match first_rpc(messages) {
        Some(rpc) =>
          match rpc.operation {
            EditConfig(edit) =>
              match explicit_edit_operation(edit.config) {
                Some(value) => Some(Text(value))
                None => None
              }
            _ => None
          }
        None => None
      }
    "/config_root" =>
      match first_rpc(messages) {
        Some(rpc) =>
          match rpc.operation {
            EditConfig(edit) => {
              let children = edit.config.element_children()
              if children.length() == 0 {
                Some(Null)
              } else {
                Some(Text(children[0].name.local_name))
              }
            }
            _ => None
          }
        None => None
      }
    _ => None
  }
}
