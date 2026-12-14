/**************************************************************************/
/*  as_container_field.cpp                                                */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

#ifdef ABILITY_SYSTEM_GDEXTENSION
#include "src/resources/as_container_field.h"
#include <godot_cpp/classes/class_db_singleton.hpp>
#include <godot_cpp/classes/script.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#else
#include "core/object/class_db.h"
#include "core/object/script_language.h"
#include "core/variant/array.h"
#include "core/variant/dictionary.h"
#include "modules/ability_system/resources/as_container_field.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
using namespace godot;
#endif

String ASContainerField::_get_type_options() {
	String options;
	for (int type = 0; type < Variant::VARIANT_MAX; type++) {
		if (type > 0) {
			options += ",";
		}
		options += Variant::get_type_name(Variant::Type(type));
	}
	return options;
}

Variant ASContainerField::_make_default_value(Variant::Type p_type) {
	switch (p_type) {
		case Variant::BOOL:
			return false;
		case Variant::INT:
			return int64_t(0);
		case Variant::FLOAT:
			return 0.0;
		case Variant::STRING:
			return String();
		case Variant::VECTOR2:
			return Vector2();
		case Variant::VECTOR2I:
			return Vector2i();
		case Variant::RECT2:
			return Rect2();
		case Variant::RECT2I:
			return Rect2i();
		case Variant::VECTOR3:
			return Vector3();
		case Variant::VECTOR3I:
			return Vector3i();
		case Variant::TRANSFORM2D:
			return Transform2D();
		case Variant::VECTOR4:
			return Vector4();
		case Variant::VECTOR4I:
			return Vector4i();
		case Variant::PLANE:
			return Plane();
		case Variant::QUATERNION:
			return Quaternion();
		case Variant::AABB:
			return AABB();
		case Variant::BASIS:
			return Basis();
		case Variant::TRANSFORM3D:
			return Transform3D();
		case Variant::PROJECTION:
			return Projection();
		case Variant::COLOR:
			return Color();
		case Variant::STRING_NAME:
			return StringName();
		case Variant::NODE_PATH:
			return NodePath();
		case Variant::RID:
			return RID();
		case Variant::OBJECT:
			return Ref<Resource>();
		case Variant::CALLABLE:
			return Callable();
		case Variant::SIGNAL:
			return Signal();
		case Variant::DICTIONARY:
			return Dictionary();
		case Variant::ARRAY:
			return Array();
		case Variant::PACKED_BYTE_ARRAY:
			return PackedByteArray();
		case Variant::PACKED_INT32_ARRAY:
			return PackedInt32Array();
		case Variant::PACKED_INT64_ARRAY:
			return PackedInt64Array();
		case Variant::PACKED_FLOAT32_ARRAY:
			return PackedFloat32Array();
		case Variant::PACKED_FLOAT64_ARRAY:
			return PackedFloat64Array();
		case Variant::PACKED_STRING_ARRAY:
			return PackedStringArray();
		case Variant::PACKED_VECTOR2_ARRAY:
			return PackedVector2Array();
		case Variant::PACKED_VECTOR3_ARRAY:
			return PackedVector3Array();
		case Variant::PACKED_COLOR_ARRAY:
			return PackedColorArray();
		case Variant::PACKED_VECTOR4_ARRAY:
			return PackedVector4Array();
		case Variant::NIL:
		case Variant::VARIANT_MAX:
			return Variant();
	}
	return Variant();
}

bool ASContainerField::_is_resource_compatible(const Ref<Resource> &p_resource, const String &p_class_name) {
	if (p_resource.is_null() || p_class_name.is_empty() || p_class_name == "Resource") {
		return true;
	}
#ifdef ABILITY_SYSTEM_GDEXTENSION
	if (ClassDBSingleton::get_singleton()->is_parent_class(p_resource->get_class(), StringName(p_class_name))) {
#else
	if (ClassDB::is_parent_class(p_resource->get_class(), StringName(p_class_name))) {
#endif
		return true;
	}
	Ref<Script> script = p_resource->get_script();
	while (script.is_valid()) {
		if (script->get_global_name() == StringName(p_class_name)) {
			return true;
		}
		script = script->get_base_script();
	}
	return false;
}

String ASContainerField::_get_array_hint() const {
	if (array_element_type == Variant::OBJECT) {
		return array_resource_class.is_empty() ? "Resource" : array_resource_class;
	}
	return Variant::get_type_name(array_element_type);
}

void ASContainerField::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_field_name", "field_name"), &ASContainerField::set_field_name);
	ClassDB::bind_method(D_METHOD("get_field_name"), &ASContainerField::get_field_name);
	ClassDB::bind_method(D_METHOD("set_value_type", "value_type"), &ASContainerField::set_value_type);
	ClassDB::bind_method(D_METHOD("get_value_type"), &ASContainerField::get_value_type);
	ClassDB::bind_method(D_METHOD("set_resource_class", "resource_class"), &ASContainerField::set_resource_class);
	ClassDB::bind_method(D_METHOD("get_resource_class"), &ASContainerField::get_resource_class);
	ClassDB::bind_method(D_METHOD("set_array_element_type", "array_element_type"), &ASContainerField::set_array_element_type);
	ClassDB::bind_method(D_METHOD("get_array_element_type"), &ASContainerField::get_array_element_type);
	ClassDB::bind_method(D_METHOD("set_array_resource_class", "array_resource_class"), &ASContainerField::set_array_resource_class);
	ClassDB::bind_method(D_METHOD("get_array_resource_class"), &ASContainerField::get_array_resource_class);
	ClassDB::bind_method(D_METHOD("set_value", "value"), &ASContainerField::set_value);
	ClassDB::bind_method(D_METHOD("get_value"), &ASContainerField::get_value);
	ClassDB::bind_method(D_METHOD("is_value_compatible", "value"), &ASContainerField::is_value_compatible);

	ADD_PROPERTY(PropertyInfo(Variant::STRING_NAME, "field_name"), "set_field_name", "get_field_name");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "value_type", PROPERTY_HINT_ENUM, _get_type_options()), "set_value_type", "get_value_type");
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "resource_class", PROPERTY_HINT_ENUM_SUGGESTION, "Resource,ASAbility,ASAttributeSet,ASContainer,ASCue,ASEffect,ASPackage,ASStateSnapshot"), "set_resource_class", "get_resource_class");
	ADD_PROPERTY(PropertyInfo(Variant::INT, "array_element_type", PROPERTY_HINT_ENUM, _get_type_options()), "set_array_element_type", "get_array_element_type");
	ADD_PROPERTY(PropertyInfo(Variant::STRING, "array_resource_class", PROPERTY_HINT_ENUM_SUGGESTION, "Resource,ASAbility,ASAttributeSet,ASContainer,ASCue,ASEffect,ASPackage,ASStateSnapshot"), "set_array_resource_class", "get_array_resource_class");
	ADD_PROPERTY(PropertyInfo(Variant::NIL, "value"), "set_value", "get_value");
}

void ASContainerField::_validate_property(PropertyInfo &p_property) const {
	if (p_property.name == StringName("resource_class") && value_type != Variant::OBJECT) {
		p_property.usage = PROPERTY_USAGE_NONE;
	} else if (p_property.name == StringName("array_element_type") && value_type != Variant::ARRAY) {
		p_property.usage = PROPERTY_USAGE_NONE;
	} else if (p_property.name == StringName("array_resource_class") && (value_type != Variant::ARRAY || array_element_type != Variant::OBJECT)) {
		p_property.usage = PROPERTY_USAGE_NONE;
	} else if (p_property.name == StringName("value")) {
		p_property.type = value_type;
		p_property.hint = PROPERTY_HINT_NONE;
		p_property.hint_string = String();
		if (value_type == Variant::OBJECT) {
			p_property.hint = PROPERTY_HINT_RESOURCE_TYPE;
			p_property.hint_string = resource_class;
		} else if (value_type == Variant::ARRAY) {
			p_property.hint = PROPERTY_HINT_ARRAY_TYPE;
			p_property.hint_string = _get_array_hint();
		}
	}
}

void ASContainerField::set_field_name(const StringName &p_name) {
	if (field_name == p_name) {
		return;
	}
	field_name = p_name;
	emit_changed();
}

StringName ASContainerField::get_field_name() const {
	return field_name;
}

void ASContainerField::set_value_type(int p_type) {
	ERR_FAIL_COND(p_type < Variant::NIL || p_type >= Variant::VARIANT_MAX);
	Variant::Type next_type = Variant::Type(p_type);
	if (value_type == next_type) {
		return;
	}
	value_type = next_type;
	value = _make_default_value(value_type);
	notify_property_list_changed();
	emit_changed();
}

int ASContainerField::get_value_type() const {
	return value_type;
}

void ASContainerField::set_resource_class(const String &p_class_name) {
	if (resource_class == p_class_name) {
		return;
	}
	resource_class = p_class_name.is_empty() ? "Resource" : p_class_name;
	notify_property_list_changed();
	emit_changed();
}

String ASContainerField::get_resource_class() const {
	return resource_class;
}

void ASContainerField::set_array_element_type(int p_type) {
	ERR_FAIL_COND(p_type < Variant::NIL || p_type >= Variant::VARIANT_MAX);
	Variant::Type next_type = Variant::Type(p_type);
	if (array_element_type == next_type) {
		return;
	}
	array_element_type = next_type;
	if (value_type == Variant::ARRAY) {
		value = Array();
	}
	notify_property_list_changed();
	emit_changed();
}

int ASContainerField::get_array_element_type() const {
	return array_element_type;
}

void ASContainerField::set_array_resource_class(const String &p_class_name) {
	if (array_resource_class == p_class_name) {
		return;
	}
	array_resource_class = p_class_name.is_empty() ? "Resource" : p_class_name;
	notify_property_list_changed();
	emit_changed();
}

String ASContainerField::get_array_resource_class() const {
	return array_resource_class;
}

void ASContainerField::set_value(const Variant &p_value) {
	ERR_FAIL_COND_MSG(!is_value_compatible(p_value), "ASContainerField: Value does not match the selected type or resource filter.");
	value = p_value;
	emit_changed();
}

Variant ASContainerField::get_value() const {
	return value;
}

bool ASContainerField::is_value_compatible(const Variant &p_value) const {
	if (p_value.get_type() != value_type) {
		return value_type == Variant::OBJECT && p_value.get_type() == Variant::NIL;
	}
	if (value_type == Variant::OBJECT) {
		Object *object = p_value;
		if (object == nullptr) {
			return true;
		}
		Ref<Resource> resource = Object::cast_to<Resource>(object);
		return resource.is_valid() && _is_resource_compatible(resource, resource_class);
	}
	if (value_type == Variant::ARRAY) {
		Array array = p_value;
		for (int i = 0; i < array.size(); i++) {
			Variant item = array[i];
			if (item.get_type() != array_element_type && !(array_element_type == Variant::OBJECT && item.get_type() == Variant::NIL)) {
				return false;
			}
			if (array_element_type == Variant::OBJECT) {
				Object *object = item;
				if (object == nullptr) {
					continue;
				}
				Ref<Resource> resource = Object::cast_to<Resource>(object);
				if (resource.is_null() || !_is_resource_compatible(resource, array_resource_class)) {
					return false;
				}
			}
		}
	}
	return true;
}

ASContainerField::ASContainerField() {
}
