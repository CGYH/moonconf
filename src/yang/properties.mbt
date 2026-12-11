///|
/// Effective properties use the schema-tree parent, not the XML prefix.
pub fn SchemaNode::effective_config(
  self : SchemaNode,
  parent_config : Bool,
) -> Bool {
  match self.config {
    Some(value) => value
    None => parent_config
  }
}

///|
pub fn SchemaNode::effective_defaults(self : SchemaNode) -> Array[String] {
  if self.defaults.length() > 0 {
    return self.defaults
  }
  match self.type_ref {
    Some(type_ref) if !self.mandatory && self.min_elements == 0 =>
      match type_ref.default_value {
        Some(value) => [value]
        None => []
      }
    _ => []
  }
}

///|
pub fn SchemaNode::effective_status(
  self : SchemaNode,
  parent_status : String,
) -> String {
  if self.status == "current" {
    parent_status
  } else {
    self.status
  }
}
