@tool
class_name ANginChapterDefinition
extends ANginDefinition
## ANgin Chapter Definition
##
## Represents a chapter within the game. Each chapter contains its own
## graph and related definitions.

const IDENTIFIER: String = "ANginChapterDefinition"

## Display order in the chapter list
@export var order: int = 0:
	set(value):
		order = value
		ANginUtilities.save(self)

## All definitions for this chapter (GraphDefinition, LocationDefinitions, etc.)
@export var definitions: Dictionary[String, Dictionary] = {}:
	set(value):
		definitions = value
		ANginUtilities.save(self)

# CRUD Operations


func create(type_name: String, definition: Resource) -> bool:
	if not definition.resource_name:
		definition.resource_name = type_name
	if not definitions.has(type_name):
		definitions[type_name] = {}

	if not definitions[type_name].has(definition.resource_name):
		definitions[type_name][definition.resource_name] = definition
		ANginUtilities.save(self)
		return true
	return false


func create_or_get(type_name: String, definition: Resource) -> Resource:
	if create(type_name, definition):
		return definitions[type_name][definition.resource_name]
	return read(type_name, definition.resource_name)


func read(type_name: String, name: String) -> Resource:
	if not definitions.has(type_name):
		return null
	return definitions[type_name].get(name, null)


func read_all(type_name: String) -> Array[Resource]:
	if not definitions.has(type_name):
		return []
	return definitions[type_name].values()


func update(type_name: String, name: String, new_definition: Resource) -> bool:
	if definitions.has(type_name):
		if definitions[type_name].has(name):
			definitions[type_name][name] = new_definition
			ANginUtilities.save(self)
			return true
	return false


func update_or_create(type_name: String, name: String, definition: Resource) -> bool:
	if not update(type_name, name, definition):
		create(type_name, definition)
		return true
	return false


func delete(type_name: String, name: String) -> bool:
	if definitions.has(type_name):
		if definitions[type_name].has(name):
			definitions[type_name].erase(name)
			ANginUtilities.save(self)
			return true
	return false
