//! A mapping with lower-case string keys in @[query()].
//!
//! Use @[lower_case()] on the lookup key. The configuration editor and
//! persisted value preserve the original spelling. Values and non-string
//! keys are unchanged.
//!
//! The editor rejects duplicate keys, ignoring case. If an existing
//! configuration contains duplicates, an already lower-case key takes
//! precedence. Otherwise the lexicographically last spelling wins.

inherit Variable.Mapping;

constant type = "CaseInsensitiveMapping";

protected mixed query_for_editing()
{
  return ::query();
}

mixed query()
{
  mixed stored = query_for_editing();
  if (!mappingp(stored))
    return stored;

  array(string) keys = sort(filter(indices(stored), stringp));
  mapping normalized = stored - keys;
  foreach (keys, string key) {
    string canonical = lower_case(key);
    if (canonical == key || !has_index(stored, canonical))
      normalized[canonical] = stored[key];
  }
  return normalized;
}

mixed encode()
{
  return query_for_editing();
}

protected string form_key(string key)
{
  return lower_case(key);
}
