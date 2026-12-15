/**************************************************************************/
/*  as_container.cpp                                                      */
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
#include "src/resources/as_container.h"
#include "src/core/ability_system.h"
#include "src/resources/as_ability.h"
#include "src/resources/as_attribute_set.h"
#include "src/resources/as_cue.h"
#include "src/resources/as_effect.h"
#else
#include "core/object/class_db.h"
#include "modules/ability_system/core/ability_system.h"
#include "modules/ability_system/resources/as_ability.h"
#include "modules/ability_system/resources/as_attribute_set.h"
#include "modules/ability_system/resources/as_container.h"
#include "modules/ability_system/resources/as_cue.h"
#include "modules/ability_system/resources/as_effect.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
using namespace godot;
#endif

void ASContainer::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_abilities", "abilities"), &ASContainer::set_abilities);
	ClassDB::bind_method(D_METHOD("get_abilities"), &ASContainer::get_abilities);

	ClassDB::bind_method(D_METHOD("set_attribute_set", "attribute_set"), &ASContainer::set_attribute_set);
	ClassDB::bind_method(D_METHOD("get_attribute_set"), &ASContainer::get_attribute_set);

	ClassDB::bind_method(D_METHOD("set_effects", "effects"), &ASContainer::set_effects);
	ClassDB::bind_method(D_METHOD("get_effects"), &ASContainer::get_effects);

	ClassDB::bind_method(D_METHOD("set_cues", "cues"), &ASContainer::set_cues);
	ClassDB::bind_method(D_METHOD("get_cues"), &ASContainer::get_cues);

	ClassDB::bind_method(D_METHOD("set_events", "events"), &ASContainer::set_events);
	ClassDB::bind_method(D_METHOD("get_events"), &ASContainer::get_events);
	ClassDB::bind_method(D_METHOD("set_custom_fields", "custom_fields"), &ASContainer::set_custom_fields);
	ClassDB::bind_method(D_METHOD("get_custom_fields"), &ASContainer::get_custom_fields);

	ClassDB::bind_method(D_METHOD("has_ability", "ability"), &ASContainer::has_ability);
	ClassDB::bind_method(D_METHOD("has_effect", "effect"), &ASContainer::has_effect);
	ClassDB::bind_method(D_METHOD("has_cue", "tag"), &ASContainer::has_cue);
	ClassDB::bind_method(D_METHOD("has_cue_resource", "cue"), &ASContainer::has_cue_resource);

	ClassDB::bind_method(D_METHOD("add_ability", "ability"), &ASContainer::add_ability);
	ClassDB::bind_method(D_METHOD("add_effect", "effect"), &ASContainer::add_effect);
	ClassDB::bind_method(D_METHOD("add_cue", "cue"), &ASContainer::add_cue);
	ClassDB::bind_method(D_METHOD("add_custom_field", "field"), &ASContainer::add_custom_field);
	ClassDB::bind_method(D_METHOD("has_custom_field", "field_name"), &ASContainer::has_custom_field);
	ClassDB::bind_method(D_METHOD("get_custom_field", "field_name", "default_value"), &ASContainer::get_custom_field, DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("set_custom_field_value", "field_name", "value"), &ASContainer::set_custom_field_value);
	ClassDB::bind_method(D_METHOD("remove_custom_field", "field_name"), &ASContainer::remove_custom_field);

	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "abilities", PROPERTY_HINT_ARRAY_TYPE, "ASAbility"), "set_abilities", "get_abilities");
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "attribute_set", PROPERTY_HINT_RESOURCE_TYPE, "ASAttributeSet"), "set_attribute_set", "get_attribute_set");
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "effects", PROPERTY_HINT_ARRAY_TYPE, "ASEffect"), "set_effects", "get_effects");
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "cues", PROPERTY_HINT_ARRAY_TYPE, "ASCue"), "set_cues", "get_cues");
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "events", PROPERTY_HINT_ARRAY_TYPE, "StringName"), "set_events", "get_events");
	ADD_PROPERTY(PropertyInfo(Variant::ARRAY, "custom_fields", PROPERTY_HINT_ARRAY_TYPE, "ASContainerField"), "set_custom_fields", "get_custom_fields");
}

void ASContainer::set_abilities(const TypedArray<ASAbility> &p_abilities) {
	abilities = p_abilities;
}

TypedArray<ASAbility> ASContainer::get_abilities() const {
	return abilities;
}

void ASContainer::set_effects(const TypedArray<ASEffect> &p_effects) {
	effects = p_effects;
}

TypedArray<ASEffect> ASContainer::get_effects() const {
	return effects;
}

void ASContainer::set_attribute_set(const Ref<ASAttributeSet> &p_set) {
	attribute_set = p_set;
}

Ref<ASAttributeSet> ASContainer::get_attribute_set() const {
	return attribute_set;
}

void ASContainer::set_cues(const TypedArray<ASCue> &p_cues) {
	cues = p_cues;
}

TypedArray<ASCue> ASContainer::get_cues() const {
	return cues;
}

void ASContainer::set_events(const TypedArray<StringName> &p_events) {
	events = p_events;
	if (AbilitySystem::get_singleton()) {
		for (int i = 0; i < p_events.size(); i++) {
			AbilitySystem::get_singleton()->register_tag(p_events[i], (ASTagType)AbilitySystem::TAG_TYPE_EVENT);
		}
	}
}

TypedArray<StringName> ASContainer::get_events() const {
	return events;
}

void ASContainer::set_custom_fields(const TypedArray<ASContainerField> &p_fields) {
	custom_fields.clear();
	for (int i = 0; i < p_fields.size(); i++) {
		add_custom_field(p_fields[i]);
	}
}

TypedArray<ASContainerField> ASContainer::get_custom_fields() const {
	return custom_fields;
}

void ASContainer::add_custom_field(const Ref<ASContainerField> &p_field) {
	if (p_field.is_null() || p_field->get_field_name().is_empty()) {
		return;
	}
	for (int i = 0; i < custom_fields.size(); i++) {
		Ref<ASContainerField> existing = custom_fields[i];
		if (existing.is_valid() && existing->get_field_name() == p_field->get_field_name()) {
			custom_fields[i] = p_field;
			emit_changed();
			return;
		}
	}
	custom_fields.push_back(p_field);
	emit_changed();
}

bool ASContainer::has_custom_field(const StringName &p_name) const {
	for (int i = 0; i < custom_fields.size(); i++) {
		Ref<ASContainerField> field = custom_fields[i];
		if (field.is_valid() && field->get_field_name() == p_name) {
			return true;
		}
	}
	return false;
}

Variant ASContainer::get_custom_field(const StringName &p_name, const Variant &p_default) const {
	for (int i = 0; i < custom_fields.size(); i++) {
		Ref<ASContainerField> field = custom_fields[i];
		if (field.is_valid() && field->get_field_name() == p_name) {
			return field->get_value();
		}
	}
	return p_default;
}

bool ASContainer::set_custom_field_value(const StringName &p_name, const Variant &p_value) {
	for (int i = 0; i < custom_fields.size(); i++) {
		Ref<ASContainerField> field = custom_fields[i];
		if (field.is_valid() && field->get_field_name() == p_name) {
			if (!field->is_value_compatible(p_value)) {
				return false;
			}
			field->set_value(p_value);
			return true;
		}
	}
	return false;
}

void ASContainer::remove_custom_field(const StringName &p_name) {
	bool removed = false;
	for (int i = custom_fields.size() - 1; i >= 0; i--) {
		Ref<ASContainerField> field = custom_fields[i];
		if (field.is_valid() && field->get_field_name() == p_name) {
			custom_fields.remove_at(i);
			removed = true;
		}
	}
	if (removed) {
		emit_changed();
	}
}

bool ASContainer::has_ability(const Ref<ASAbility> &p_ability) const {
	for (int i = 0; i < abilities.size(); i++) {
		if (abilities[i] == p_ability) {
			return true;
		}
	}
	// Check AttributeSet unlocked abilities as well
	if (attribute_set.is_valid()) {
		TypedArray<ASAbility> unlocked = attribute_set->get_unlocked_abilities();
		for (int i = 0; i < unlocked.size(); i++) {
			if (unlocked[i] == p_ability) {
				return true;
			}
		}
	}
	return false;
}

bool ASContainer::has_effect(const Ref<ASEffect> &p_effect) const {
	if (p_effect.is_null()) {
		return false;
	}
	for (int i = 0; i < effects.size(); i++) {
		if (effects[i] == p_effect) {
			return true;
		}
	}
	// Typed custom fields can hold reusable catalogs without applying those
	// effects as initial effects when the container is loaded.
	for (int i = 0; i < custom_fields.size(); i++) {
		Ref<ASContainerField> field = custom_fields[i];
		if (field.is_null()) {
			continue;
		}
		Variant value = field->get_value();
		if (value.get_type() == Variant::OBJECT) {
			Ref<ASEffect> custom_effect = value;
			if (custom_effect == p_effect) {
				return true;
			}
		} else if (value.get_type() == Variant::ARRAY) {
			Array catalog = value;
			for (int j = 0; j < catalog.size(); j++) {
				Ref<ASEffect> custom_effect = catalog[j];
				if (custom_effect == p_effect) {
					return true;
				}
			}
		}
	}
	return false;
}

bool ASContainer::has_cue(const StringName &p_tag) const {
	for (int i = 0; i < cues.size(); i++) {
		Ref<ASCue> cue = cues[i];
		if (cue.is_valid() && cue->get_cue_tag() == p_tag) {
			return true;
		}
	}
	return false;
}

bool ASContainer::has_cue_resource(const Ref<ASCue> &p_cue) const {
	for (int i = 0; i < cues.size(); i++) {
		if (cues[i] == p_cue) {
			return true;
		}
	}
	return false;
}

void ASContainer::add_ability(const Ref<ASAbility> &p_ability) {
	if (p_ability.is_valid()) {
		abilities.push_back(p_ability);
	}
}

void ASContainer::add_effect(const Ref<ASEffect> &p_effect) {
	if (p_effect.is_valid()) {
		effects.push_back(p_effect);
	}
}

void ASContainer::add_cue(const Ref<ASCue> &p_cue) {
	if (p_cue.is_valid()) {
		cues.push_back(p_cue);
	}
}

ASContainer::ASContainer() {
}

ASContainer::~ASContainer() {
}
