class_name ANginRuntimeLinkRegistry
extends RefCounted
## Accumulates topic link entries across all passages shown during a session.
##
## Keyed by link_target (e.g. "Topics/Info 1"), so feed entries remain
## resolvable after the active passage has changed.
## ANginRuntime2D owns one instance; call clear() on chapter transitions.

## Maps link_target String → ANginRuntimeTopicEntry.
## Entries are upserted so the most recently resolved state is always current.
var _entries: Dictionary = {}


## Registers a single entry under its link_target.
## No-ops for entries with an empty link_target.
func register(entry: ANginRuntimeTopicEntry) -> void:
	if not entry or entry.link_target.is_empty():
		return
	_entries[entry.link_target] = entry


## Registers all entries in [entries].
func register_all(entries: Array[ANginRuntimeTopicEntry]) -> void:
	for entry: ANginRuntimeTopicEntry in entries:
		register(entry)


## Returns the entry for [link_target], or null when unknown.
func get_entry(link_target: String) -> ANginRuntimeTopicEntry:
	return _entries.get(link_target, null)


## Removes all registered entries.
func clear() -> void:
	_entries.clear()
