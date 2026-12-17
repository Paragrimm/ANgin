@tool
class_name ANginIntegrationRegistry
extends RefCounted
## ANgin Integration Registry
##
## Implements the registry pattern in order to register ANgin integrations

const IDENTIFIER: StringName = "ANginIntegrationRegistry"

var _integrations: Dictionary[StringName, Variant] = {}


func create_integrations() -> void:
	# TODO: Change this after settings are implemented where it's possible to enable/disable integrations
	ANginDialogicIntegration.new()


func register(name: StringName, instance: ANginIntegration) -> void:
	if not instance or not is_instance_valid(instance) or _integrations.has(name):
		return
	_integrations[name] = instance
	ANginLog.info(["[Integration Registry] Registered service: %s" % name])


func unregister(name: StringName) -> void:
	if not _integrations.has(name):
		return
	_integrations.erase(name)
	ANginLog.info(["[Integration Registry] Unregistered service: %s" % name])


func receive(name: StringName) -> ANginIntegration:
	return _integrations.get(name)


func editor_init_all() -> void:
	if _integrations.is_empty():
		create_integrations()
	for integration: ANginIntegration in _integrations.values():
		integration.editor_init()


func editor_cleanup_all() -> void:
	for integration: ANginIntegration in _integrations.values():
		integration.cleanup()


func runtime_init_all(location: ANginLocation) -> void:
	if _integrations.is_empty():
		create_integrations()
	if _integrations.is_empty():
		# No integration registered (e.g. optional addons like Dialogic not installed).
		# The runtime still expects the "all integrations initialized" signal so the UI
		# can proceed to draw hotspots — emit it trivially.
		ANgin.SignalBus.integration_initialized.emit(location, &"no_integrations")
		return
	for integration: ANginIntegration in _integrations.values():
		integration.runtime_init(location)


func runtime_do_all(hotspot_definition: ANginHotspotDefinition) -> void:
	for integration: ANginIntegration in _integrations.values():
		integration.runtime_do(hotspot_definition)
