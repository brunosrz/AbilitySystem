/**************************************************************************/
/*  as_utils.cpp                                                          */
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
#include "src/core/as_utils.h"
#include "src/core/ability_system.h"
#include "src/core/as_tag_spec.h"
#include "src/core/as_tag_types.h"
#include "src/resources/as_attribute_set.h"
#include "src/scene/as_component.h"
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/templates/vector.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#else
#include "core/io/compression.h"
#include "core/object/class_db.h"
#include "core/os/os.h"
#include "core/string/print_string.h"
#include "modules/ability_system/core/ability_system.h"
#include "modules/ability_system/core/as_tag_spec.h"
#include "modules/ability_system/core/as_tag_types.h"
#include "modules/ability_system/core/as_utils.h"
#include "modules/ability_system/resources/as_attribute_set.h"
#include "modules/ability_system/scene/as_component.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
using namespace godot;
#endif

// === ASEffectModifier Implementation ===

Dictionary ASEffectModifier::to_dict() const {
	Dictionary dict;
	dict["attribute"] = attribute;
	dict["operation"] = operation;
	dict["magnitude"] = magnitude;
	return dict;
}

void ASEffectModifier::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("attribute")) {
		attribute = p_dict["attribute"];
	}
	if (p_dict.has("operation")) {
		operation = (ModifierOp)(int)p_dict["operation"];
	}
	if (p_dict.has("magnitude")) {
		magnitude = p_dict["magnitude"];
	}
}

// === ASEffectModifierData Implementation ===

Dictionary ASEffectModifierData::to_dict() const {
	Dictionary dict;
	dict["attribute"] = attribute;
	dict["operation"] = operation;
	dict["magnitude"] = magnitude;
	dict["use_custom_magnitude"] = use_custom_magnitude;
	return dict;
}

void ASEffectModifierData::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("attribute")) {
		attribute = p_dict["attribute"];
	}
	if (p_dict.has("operation")) {
		operation = (ModifierOp)(int)p_dict["operation"];
	}
	if (p_dict.has("magnitude")) {
		magnitude = p_dict["magnitude"];
	}
	if (p_dict.has("use_custom_magnitude")) {
		use_custom_magnitude = p_dict["use_custom_magnitude"];
	}
}

// === ASEffectRequirement Implementation ===

Dictionary ASEffectRequirement::to_dict() const {
	Dictionary dict;
	dict["attribute"] = attribute;
	dict["amount"] = amount;
	return dict;
}

void ASEffectRequirement::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("attribute")) {
		attribute = p_dict["attribute"];
	}
	if (p_dict.has("amount")) {
		amount = p_dict["amount"];
	}
}

// === ASAttributeValue Implementation ===

Dictionary ASAttributeValue::to_dict() const {
	Dictionary dict;
	dict["base_value"] = base_value;
	dict["current_value"] = current_value;
	return dict;
}

void ASAttributeValue::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("base_value")) {
		base_value = p_dict["base_value"];
	}
	if (p_dict.has("current_value")) {
		current_value = p_dict["current_value"];
	}
}

// === ASEventTagData Implementation ===

Dictionary ASEventTagData::to_dict() const {
	Dictionary dict;
	dict["event_tag"] = event_tag;
	dict["instigator_id"] = instigator_id;
	dict["target_id"] = target_id;
	dict["magnitude"] = magnitude;
	dict["custom_payload"] = custom_payload;
	dict["timestamp"] = timestamp;
	dict["tick_id"] = tick_id;
	return dict;
}

void ASEventTagData::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("event_tag")) {
		event_tag = p_dict["event_tag"];
	}
	if (p_dict.has("instigator_id")) {
		instigator_id = ObjectID((uint64_t)p_dict["instigator_id"]);
	}
	if (p_dict.has("target_id")) {
		target_id = ObjectID((uint64_t)p_dict["target_id"]);
	}
	if (p_dict.has("magnitude")) {
		magnitude = p_dict["magnitude"];
	}
	if (p_dict.has("custom_payload")) {
		custom_payload = p_dict["custom_payload"];
	}
	if (p_dict.has("timestamp")) {
		timestamp = p_dict["timestamp"];
	}
	if (p_dict.has("tick_id")) {
		tick_id = p_dict["tick_id"];
	}
}

// === ASEventTagHistorical Implementation ===

Dictionary ASEventTagHistorical::to_dict() const {
	Dictionary dict;
	dict["data"] = data.to_dict();
	dict["tick"] = tick;
	return dict;
}

void ASEventTagHistorical::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("data")) {
		data.from_dict(p_dict["data"]);
	}
	if (p_dict.has("tick")) {
		tick = p_dict["tick"];
	}
}

// === ASNameTagHistorical Implementation ===

Dictionary ASNameTagHistorical::to_dict() const {
	Dictionary dict;
	dict["tag_name"] = tag_name;
	dict["target_id"] = target_id;
	dict["timestamp"] = timestamp;
	dict["tick_id"] = tick_id;
	dict["added"] = added;
	return dict;
}

void ASNameTagHistorical::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("tag_name")) {
		tag_name = p_dict["tag_name"];
	}
	if (p_dict.has("target_id")) {
		target_id = ObjectID((uint64_t)p_dict["target_id"]);
	}
	if (p_dict.has("timestamp")) {
		timestamp = p_dict["timestamp"];
	}
	if (p_dict.has("tick_id")) {
		tick_id = p_dict["tick_id"];
	}
	if (p_dict.has("added")) {
		added = p_dict["added"];
	}
}

// === ASConditionalTagHistorical Implementation ===

Dictionary ASConditionalTagHistorical::to_dict() const {
	Dictionary dict;
	dict["tag_name"] = tag_name;
	dict["target_id"] = target_id;
	dict["timestamp"] = timestamp;
	dict["tick_id"] = tick_id;
	dict["added"] = added;
	return dict;
}

void ASConditionalTagHistorical::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("tag_name")) {
		tag_name = p_dict["tag_name"];
	}
	if (p_dict.has("target_id")) {
		target_id = ObjectID((uint64_t)p_dict["target_id"]);
	}
	if (p_dict.has("timestamp")) {
		timestamp = p_dict["timestamp"];
	}
	if (p_dict.has("tick_id")) {
		tick_id = p_dict["tick_id"];
	}
	if (p_dict.has("added")) {
		added = p_dict["added"];
	}
}

// === ASAttributeHistorical Implementation ===

Dictionary ASAttributeHistorical::to_dict() const {
	Dictionary dict;
	dict["attribute"] = attribute;
	dict["old_value"] = old_value;
	dict["new_value"] = new_value;
	dict["delta"] = delta;
	dict["instigator_id"] = instigator_id;
	dict["timestamp"] = timestamp;
	dict["tick_id"] = tick_id;
	dict["operation"] = (int)operation;
	return dict;
}

void ASAttributeHistorical::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("attribute")) {
		attribute = p_dict["attribute"];
	}
	if (p_dict.has("old_value")) {
		old_value = p_dict["old_value"];
	}
	if (p_dict.has("new_value")) {
		new_value = p_dict["new_value"];
	}
	if (p_dict.has("delta")) {
		delta = p_dict["delta"];
	}
	if (p_dict.has("instigator_id")) {
		instigator_id = ObjectID((uint64_t)p_dict["instigator_id"]);
	}
	if (p_dict.has("timestamp")) {
		timestamp = p_dict["timestamp"];
	}
	if (p_dict.has("tick_id")) {
		tick_id = p_dict["tick_id"];
	}
	if (p_dict.has("operation")) {
		operation = (ModifierOp)(int)p_dict["operation"];
	}
}

// === ASAbilityHistorical Implementation ===

Dictionary ASAbilityHistorical::to_dict() const {
	Dictionary dict;
	dict["ability_tag"] = ability_tag;
	dict["status"] = status;
	dict["instigator_id"] = instigator_id;
	dict["timestamp"] = timestamp;
	dict["tick_id"] = tick_id;
	dict["level"] = level;
	return dict;
}

void ASAbilityHistorical::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("ability_tag")) {
		ability_tag = p_dict["ability_tag"];
	}
	if (p_dict.has("status")) {
		status = p_dict["status"];
	}
	if (p_dict.has("instigator_id")) {
		instigator_id = ObjectID((uint64_t)p_dict["instigator_id"]);
	}
	if (p_dict.has("timestamp")) {
		timestamp = p_dict["timestamp"];
	}
	if (p_dict.has("tick_id")) {
		tick_id = p_dict["tick_id"];
	}
	if (p_dict.has("level")) {
		level = p_dict["level"];
	}
}

// === ASEffectHistorical Implementation ===

Dictionary ASEffectHistorical::to_dict() const {
	Dictionary dict;
	dict["effect_tag"] = effect_tag;
	dict["status"] = status;
	dict["instigator_id"] = instigator_id;
	dict["timestamp"] = timestamp;
	dict["tick_id"] = tick_id;
	dict["stack_count"] = stack_count;
	return dict;
}

void ASEffectHistorical::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("effect_tag")) {
		effect_tag = p_dict["effect_tag"];
	}
	if (p_dict.has("status")) {
		status = p_dict["status"];
	}
	if (p_dict.has("instigator_id")) {
		instigator_id = ObjectID((uint64_t)p_dict["instigator_id"]);
	}
	if (p_dict.has("timestamp")) {
		timestamp = p_dict["timestamp"];
	}
	if (p_dict.has("tick_id")) {
		tick_id = p_dict["tick_id"];
	}
	if (p_dict.has("stack_count")) {
		stack_count = p_dict["stack_count"];
	}
}

// === ASStateCacheEntry Implementation ===

void ASStateCacheEntry::clear() {
	tick = 0;
	attributes.clear();
	tags.clear();
	active_effects.clear();
}

Dictionary ASStateCacheEntry::to_dict() const {
	Dictionary dict;
	dict["tick"] = tick;

	// Convert attributes
	Dictionary attr_dict;
	for (const auto &E : attributes) {
		attr_dict[E.key] = E.value;
	}
	dict["attributes"] = attr_dict;

	// Convert tags
	Array tags_array;
	for (const StringName &tag : tags) {
		tags_array.push_back(tag);
	}
	dict["tags"] = tags_array;

	// Convert effects
	Array effects_array;
	for (const ASEffectState &effect : active_effects) {
		effects_array.push_back(effect.to_dict());
	}
	dict["active_effects"] = effects_array;

	return dict;
}

void ASStateCacheEntry::from_dict(const Dictionary &p_dict) {
	clear();

	if (p_dict.has("tick")) {
		tick = p_dict["tick"];
	}

	if (p_dict.has("attributes")) {
		Dictionary attr_dict = p_dict["attributes"];
		Array keys = attr_dict.keys();
		for (int i = 0; i < keys.size(); i++) {
			StringName key = keys[i];
			attributes[key] = attr_dict[key];
		}
	}

	if (p_dict.has("tags")) {
		Array tags_array = p_dict["tags"];
		for (int i = 0; i < tags_array.size(); i++) {
			tags.push_back(tags_array[i]);
		}
	}

	if (p_dict.has("active_effects")) {
		Array effects_array = p_dict["active_effects"];
		for (int i = 0; i < effects_array.size(); i++) {
			ASEffectState effect;
			effect.from_dict(effects_array[i]);
			active_effects.push_back(effect);
		}
	}
}

// === ASEffectState Implementation ===

Dictionary ASEffectState::to_dict() const {
	Dictionary dict;
	dict["tag"] = tag;
	dict["remaining_time"] = remaining_time;
	dict["period_timer"] = period_timer;
	dict["stack_count"] = stack_count;
	dict["level"] = level;
	return dict;
}

void ASEffectState::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("tag")) {
		tag = p_dict["tag"];
	}
	if (p_dict.has("remaining_time")) {
		remaining_time = p_dict["remaining_time"];
	}
	if (p_dict.has("period_timer")) {
		period_timer = p_dict["period_timer"];
	}
	if (p_dict.has("stack_count")) {
		stack_count = p_dict["stack_count"];
	}
	if (p_dict.has("level")) {
		level = p_dict["level"];
	}
}

// === ASCooldownData Implementation ===

Dictionary ASCooldownData::to_dict() const {
	Dictionary dict;
	dict["remaining"] = remaining;
	dict["initial_duration"] = initial_duration;
	dict["tags"] = tags;
	return dict;
}

void ASCooldownData::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("remaining")) {
		remaining = p_dict["remaining"];
	}
	if (p_dict.has("initial_duration")) {
		initial_duration = p_dict["initial_duration"];
	}
	if (p_dict.has("tags")) {
		tags = (Array)p_dict["tags"];
	}
}

// === ASCueHistorical Implementation ===

Dictionary ASCueHistorical::to_dict() const {
	Dictionary dict;
	dict["cue_tag"] = cue_tag;
	dict["status"] = status;
	dict["instigator_id"] = instigator_id;
	dict["timestamp"] = timestamp;
	dict["tick_id"] = tick_id;
	return dict;
}

void ASCueHistorical::from_dict(const Dictionary &p_dict) {
	if (p_dict.has("cue_tag")) {
		cue_tag = p_dict["cue_tag"];
	}
	if (p_dict.has("status")) {
		status = p_dict["status"];
	}
	if (p_dict.has("instigator_id")) {
		instigator_id = ObjectID((uint64_t)p_dict["instigator_id"]);
	}
	if (p_dict.has("timestamp")) {
		timestamp = p_dict["timestamp"];
	}
	if (p_dict.has("tick_id")) {
		tick_id = p_dict["tick_id"];
	}
}

// === ASStateCacheEntry Implementation ===

void ASStateCache::_bind_methods() {
	ClassDB::bind_method(D_METHOD("capture_state", "component"), &ASStateCache::capture_state);
	ClassDB::bind_method(D_METHOD("restore_state", "component", "tick"), &ASStateCache::restore_state);
	ClassDB::bind_method(D_METHOD("clear"), &ASStateCache::clear);
	ClassDB::bind_method(D_METHOD("set_buffer_size", "size"), &ASStateCache::set_buffer_size);
	ClassDB::bind_method(D_METHOD("get_buffer_size"), &ASStateCache::get_buffer_size);
	ClassDB::bind_method(D_METHOD("get_current_tick"), &ASStateCache::get_current_tick);
	ClassDB::bind_method(D_METHOD("has_tick", "tick"), &ASStateCache::has_tick);
	ClassDB::bind_method(D_METHOD("get_available_ticks"), &ASStateCache::get_available_ticks);
	ClassDB::bind_method(D_METHOD("serialize"), &ASStateCache::serialize);
	ClassDB::bind_method(D_METHOD("deserialize", "data"), &ASStateCache::deserialize);
	ClassDB::bind_method(D_METHOD("dump_cache"), &ASStateCache::dump_cache);
	ClassDB::bind_method(D_METHOD("get_used_slots"), &ASStateCache::get_used_slots);

	ADD_PROPERTY(PropertyInfo(Variant::INT, "buffer_size"), "set_buffer_size", "get_buffer_size");
}

// === ASStateCache Implementation ===

ASStateCache::ASStateCache() {
	cache_buffer.resize(buffer_size);
	ASStateCacheEntry *ptr = cache_buffer.ptrw();
	for (uint32_t i = 0; i < buffer_size; i++) {
		ptr[i].tick = 0; // Mark as empty
	}
}

ASStateCache::~ASStateCache() {
	clear();
}

void ASStateCache::capture_state(ASComponent *p_component) {
	ERR_FAIL_NULL(p_component);
	capture_state_at_tick(p_component, current_tick + 1);
}

void ASStateCache::capture_state_at_tick(ASComponent *p_component, uint32_t p_tick) {
	ERR_FAIL_NULL(p_component);
	current_tick = p_tick;

	// Use circular buffer
	current_index = current_tick % buffer_size;
	ASStateCacheEntry *ptr = cache_buffer.ptrw();
	ASStateCacheEntry &entry = ptr[current_index];

	entry.tick = current_tick;
	entry.attributes.clear();
	entry.tags.clear();
	entry.active_effects.clear();

	// Capture attributes
	TypedArray<ASAttributeSet> sets = p_component->get_attribute_sets();
	for (int i = 0; i < sets.size(); i++) {
		Ref<ASAttributeSet> s = sets[i];
		if (s.is_null()) {
			continue;
		}

		TypedArray<StringName> attrs = s->get_attribute_list();
		for (int j = 0; j < attrs.size(); j++) {
			StringName name = attrs[j];
			entry.attributes[name] = s->get_attribute_base_value(name);
		}
	}

	// Capture tags
	TypedArray<StringName> all_tags = p_component->get_tags();
	for (int i = 0; i < all_tags.size(); i++) {
		entry.tags.push_back(all_tags[i]);
	}

	// Capture effects
	for (int i = 0; i < p_component->active_effects.size(); i++) {
		Ref<ASEffectSpec> spec = p_component->active_effects[i];
		if (spec.is_null()) {
			continue;
		}
		Ref<ASEffect> effect = spec->get_effect();
		if (effect.is_null()) {
			continue;
		}

		ASEffectState effect_state;
		effect_state.tag = effect->get_effect_tag();
		effect_state.remaining_time = spec->get_duration_remaining();
		effect_state.period_timer = spec->get_period_timer();
		effect_state.stack_count = spec->get_stack_count();
		effect_state.level = spec->get_level();

		entry.active_effects.push_back(effect_state);
	}
}

bool ASStateCache::restore_state(ASComponent *p_component, uint32_t p_tick) {
	ERR_FAIL_NULL_V(p_component, false);

	// Find entry with matching tick
	for (int i = 0; i < cache_buffer.size(); i++) {
		const ASStateCacheEntry &entry = cache_buffer[i];
		if (entry.tick == p_tick) {
			// Restore attributes
			for (const auto &E : entry.attributes) {
				p_component->set_attribute_base_value_by_tag(E.key, E.value);
			}

			// Restore tags (silent)
			if (p_component->owned_tags.is_valid()) {
				p_component->owned_tags->clear();
				for (const StringName &tag : entry.tags) {
					p_component->owned_tags->add_tag(tag);
				}
			}

			// Restore effects
			p_component->active_effects.clear();
			for (const ASEffectState &effect_state : entry.active_effects) {
				Ref<ASEffect> effect = p_component->find_effect_by_tag(effect_state.tag);
				if (effect.is_valid()) {
					Ref<ASEffectSpec> spec;
					spec.instantiate();
					spec->init(effect, effect_state.level);
					spec->set_duration_remaining(effect_state.remaining_time);
					spec->set_period_timer(effect_state.period_timer);
					spec->set_stack_count(effect_state.stack_count);
					spec->set_target_component(p_component);
					p_component->active_effects.push_back(spec);
				}
			}

			return true;
		}
	}

	return false; // Tick not found
}

void ASStateCache::clear() {
	ASStateCacheEntry *ptr = cache_buffer.ptrw();
	for (uint32_t i = 0; i < buffer_size; i++) {
		ptr[i].clear();
	}
	current_index = 0;
	current_tick = 0;
}

void ASStateCache::set_buffer_size(uint32_t p_size) {
	p_size = MAX(1U, p_size);
	if (p_size == buffer_size) {
		return;
	}

	clear();
	buffer_size = p_size;
	cache_buffer.resize(buffer_size);
	ASStateCacheEntry *ptr = cache_buffer.ptrw();
	for (uint32_t i = 0; i < buffer_size; i++) {
		ptr[i].tick = 0; // Mark as empty
	}
}

bool ASStateCache::has_tick(uint32_t p_tick) const {
	for (int i = 0; i < cache_buffer.size(); i++) {
		if (cache_buffer[i].tick == p_tick) {
			return true;
		}
	}
	return false;
}

ASStateCacheEntry ASStateCache::get_entry(uint32_t p_tick) const {
	for (int i = 0; i < cache_buffer.size(); i++) {
		if (cache_buffer[i].tick == p_tick) {
			return cache_buffer[i];
		}
	}
	return ASStateCacheEntry(); // Return empty entry if not found
}

Array ASStateCache::get_available_ticks() const {
	Array ticks;
	for (int i = 0; i < cache_buffer.size(); i++) {
		if (cache_buffer[i].tick > 0) {
			ticks.push_back(cache_buffer[i].tick);
		}
	}
	return ticks;
}

Array ASStateCache::serialize() const {
	Array result;
	for (const ASStateCacheEntry &entry : cache_buffer) {
		if (entry.is_valid()) {
			result.push_back(entry.to_dict());
		}
	}
	return result;
}

void ASStateCache::deserialize(const Array &p_data) {
	clear();
	ASStateCacheEntry *ptr = cache_buffer.ptrw();
	for (int i = 0; i < p_data.size(); i++) {
		ASStateCacheEntry entry;
		entry.from_dict(p_data[i]);
		if (!entry.is_valid()) {
			continue;
		}
		uint32_t index = entry.tick % buffer_size;
		if (ptr[index].tick < entry.tick) {
			ptr[index] = entry;
		}
		current_tick = MAX(current_tick, entry.tick);
	}
	current_index = current_tick % buffer_size;
}

void ASStateCache::dump_cache() const {
#ifdef ABILITY_SYSTEM_GDEXTENSION
	UtilityFunctions::print("=== ASStateCache Dump ===");
	UtilityFunctions::print("Buffer size: ", buffer_size);
	UtilityFunctions::print("Current tick: ", current_tick);
	UtilityFunctions::print("Current index: ", current_index);

	for (int i = 0; i < cache_buffer.size(); i++) {
		const ASStateCacheEntry &entry = cache_buffer[i];
		if (entry.is_valid()) {
			UtilityFunctions::print("Slot ", i, ": tick=", entry.tick,
					" attrs=", (int)entry.attributes.size(),
					" tags=", (int)entry.tags.size(),
					" effects=", (int)entry.active_effects.size());
		}
	}
	UtilityFunctions::print("=== End Cache Dump ===");
#else
	print_line("=== ASStateCache Dump ===");
	print_line(vformat("Buffer size: %d", buffer_size));
	print_line(vformat("Current tick: %d", current_tick));
	print_line(vformat("Current index: %d", current_index));

	for (int i = 0; i < cache_buffer.size(); i++) {
		const ASStateCacheEntry &entry = cache_buffer[i];
		if (entry.is_valid()) {
			print_line(vformat("Slot %d: tick=%d attrs=%d tags=%d effects=%d", i, (int)entry.tick, (int)entry.attributes.size(), (int)entry.tags.size(), (int)entry.active_effects.size()));
		}
	}
	print_line("=== End Cache Dump ===");
#endif
}

int ASStateCache::get_used_slots() const {
	int count = 0;
	for (const ASStateCacheEntry &entry : cache_buffer) {
		if (entry.is_valid()) {
			count++;
		}
	}
	return count;
}

void ASComponentState::clear() {
	tick = 0;
	attributes.clear();
	tags.clear();
	active_effects.clear();
	cooldowns.clear();
	name_history.clear();
	conditional_history.clear();
	event_history.clear();
	attribute_history.clear();
	ability_history.clear();
	effect_history.clear();
	cue_history.clear();
}

Dictionary ASComponentState::to_dict() const {
	Dictionary dict;
	dict["tick"] = tick;

	// Convert attributes
	Dictionary attr_dict;
	for (const auto &E : attributes) {
		attr_dict[E.key] = E.value;
	}
	dict["attributes"] = attr_dict;

	// Convert other arrays and maps
	Array tags_array;
	for (const StringName &tag : tags) {
		tags_array.push_back(tag);
	}
	dict["tags"] = tags_array;

	Array effects_array;
	for (const ASEffectState &effect : active_effects) {
		effects_array.push_back(effect.to_dict());
	}
	dict["active_effects"] = effects_array;

	Dictionary cooldowns_dict;
	for (const auto &E : cooldowns) {
		cooldowns_dict[E.key] = E.value.to_dict();
	}
	dict["cooldowns"] = cooldowns_dict;

	// Historical data (optional)
	Array name_hist_array;
	for (const ASNameTagHistorical &entry : name_history) {
		name_hist_array.push_back(entry.to_dict());
	}
	dict["name_history"] = name_hist_array;

	Array cond_hist_array;
	for (const ASConditionalTagHistorical &entry : conditional_history) {
		cond_hist_array.push_back(entry.to_dict());
	}
	dict["conditional_history"] = cond_hist_array;

	Array event_hist_array;
	for (const ASEventTagHistorical &entry : event_history) {
		event_hist_array.push_back(entry.to_dict());
	}
	dict["event_history"] = event_hist_array;

	Array attr_hist_array;
	for (const ASAttributeHistorical &entry : attribute_history) {
		attr_hist_array.push_back(entry.to_dict());
	}
	dict["attribute_history"] = attr_hist_array;

	Array ability_hist_array;
	for (const ASAbilityHistorical &entry : ability_history) {
		ability_hist_array.push_back(entry.to_dict());
	}
	dict["ability_history"] = ability_hist_array;

	Array effect_hist_array;
	for (const ASEffectHistorical &entry : effect_history) {
		effect_hist_array.push_back(entry.to_dict());
	}
	dict["effect_history"] = effect_hist_array;

	Array cue_hist_array;
	for (const ASCueHistorical &entry : cue_history) {
		cue_hist_array.push_back(entry.to_dict());
	}
	dict["cue_history"] = cue_hist_array;

	return dict;
}

void ASComponentState::from_dict(const Dictionary &p_dict) {
	clear();

	if (p_dict.has("tick")) {
		tick = p_dict["tick"];
	}

	// Load attributes
	if (p_dict.has("attributes")) {
		Dictionary attr_dict = p_dict["attributes"];
		Array keys = attr_dict.keys();
		for (int i = 0; i < keys.size(); i++) {
			StringName key = keys[i];
			attributes[key] = attr_dict[key];
		}
	}

	// Load other data...
}

void ASComponentState::capture_from_component(ASComponent *p_component) {
	ERR_FAIL_NULL(p_component);

	clear();

	// Capture basic state
	tick = p_component->current_tick;

	// Capture attributes
	TypedArray<ASAttributeSet> sets = p_component->get_attribute_sets();
	for (int i = 0; i < sets.size(); i++) {
		Ref<ASAttributeSet> s = sets[i];
		if (s.is_null()) {
			continue;
		}

		TypedArray<StringName> attrs = s->get_attribute_list();
		for (int j = 0; j < attrs.size(); j++) {
			StringName name = attrs[j];
			attributes[name] = s->get_attribute_base_value(name);
		}
	}

	// Capture tags
	TypedArray<StringName> all_tags = p_component->get_tags();
	for (int i = 0; i < all_tags.size(); i++) {
		tags.push_back(all_tags[i]);
	}

	// Capture effects
	for (int i = 0; i < p_component->active_effects.size(); i++) {
		Ref<ASEffectSpec> spec = p_component->active_effects[i];
		if (spec.is_null()) {
			continue;
		}
		Ref<ASEffect> effect = spec->get_effect();
		if (effect.is_null()) {
			continue;
		}

		ASEffectState effect_state;
		effect_state.tag = effect->get_effect_tag();
		effect_state.remaining_time = spec->get_duration_remaining();
		effect_state.period_timer = spec->get_period_timer();
		effect_state.stack_count = spec->get_stack_count();
		effect_state.level = spec->get_level();

		active_effects.push_back(effect_state);
	}

	// Capture cooldowns
	for (const auto &E : p_component->active_cooldowns) {
		cooldowns[E.key] = E.value;
	}

	// Capture historical data
	name_history = p_component->_name_history;
	conditional_history = p_component->_cond_history;
	event_history = p_component->_event_history;
	attribute_history = p_component->_attribute_history;
	ability_history = p_component->_ability_history;
	effect_history = p_component->_effect_history;
	cue_history = p_component->_cue_history;
}

void ASComponentState::apply_to_component(ASComponent *p_component) const {
	ERR_FAIL_NULL(p_component);

	// Restore attributes
	for (const auto &E : attributes) {
		p_component->set_attribute_base_value_by_tag(E.key, E.value);
	}

	// Restore tags (silent)
	if (p_component->owned_tags.is_valid()) {
		p_component->owned_tags->clear();
		for (const StringName &tag : tags) {
			p_component->owned_tags->add_tag(tag);
		}
	}

	// Restore effects
	p_component->active_effects.clear();
	for (const ASEffectState &effect_state : active_effects) {
		Ref<ASEffect> effect = p_component->find_effect_by_tag(effect_state.tag);
		if (effect.is_valid()) {
			Ref<ASEffectSpec> spec;
			spec.instantiate();
			spec->init(effect, effect_state.level);
			spec->set_duration_remaining(effect_state.remaining_time);
			spec->set_period_timer(effect_state.period_timer);
			spec->set_stack_count(effect_state.stack_count);
			spec->set_target_component(p_component);
			p_component->active_effects.push_back(spec);
		}
	}

	// Restore cooldowns
	p_component->active_cooldowns.clear();
	for (const auto &E : cooldowns) {
		p_component->active_cooldowns[E.key] = E.value;
	}

	// Restore historical data
	p_component->_name_history = name_history;
	p_component->_cond_history = conditional_history;
	p_component->_event_history = event_history;
	p_component->_attribute_history = attribute_history;
	p_component->_ability_history = ability_history;
	p_component->_effect_history = effect_history;
	p_component->_cue_history = cue_history;

	p_component->current_tick = tick;
}

bool ASComponentState::equals(const ASComponentState &p_other) const {
	if (tick != p_other.tick) {
		return false;
	}
	if (attributes.size() != p_other.attributes.size()) {
		return false;
	}
	if (tags.size() != p_other.tags.size()) {
		return false;
	}
	// ... detailed comparison
	return true;
}

ASComponentState ASComponentState::compute_diff(const ASComponentState &p_other) const {
	ASComponentState diff;
	// Compute differences between states
	return diff;
}

void ASComponentState::apply_diff(const ASComponentState &p_diff) {
	// Apply diff to current state
}

// === ASStateUtils Implementation ===

void ASStateUtils::_bind_methods() {
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("compare_states", "a", "b"), &ASStateUtils::compare_states);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("compute_state_difference", "a", "b"), &ASStateUtils::compute_state_difference);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("serialize_state", "state"), &ASStateUtils::serialize_state);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("deserialize_state", "data"), &ASStateUtils::deserialize_state);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("compress_state", "state"), &ASStateUtils::compress_state);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("decompress_state", "data"), &ASStateUtils::decompress_state);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("validate_state", "state"), &ASStateUtils::validate_state);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("get_validation_errors", "state"), &ASStateUtils::get_validation_errors);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("dump_state", "state"), &ASStateUtils::dump_state);
	ClassDB::bind_static_method("ASStateUtils", D_METHOD("state_to_string", "state"), &ASStateUtils::state_to_string);

	// Bind Modifier Constants
	ClassDB::bind_integer_constant("ASStateUtils", "ModifierOp", "ADD", (int)ModifierOp::ADD);
	ClassDB::bind_integer_constant("ASStateUtils", "ModifierOp", "MULTIPLY", (int)ModifierOp::MULTIPLY);
	ClassDB::bind_integer_constant("ASStateUtils", "ModifierOp", "DIVIDE", (int)ModifierOp::DIVIDE);
	ClassDB::bind_integer_constant("ASStateUtils", "ModifierOp", "OVERRIDE", (int)ModifierOp::OVERRIDE);
}

bool ASStateUtils::compare_states(const Ref<ASStateSnapshot> &p_a, const Ref<ASStateSnapshot> &p_b) {
	if (p_a.is_null() || p_b.is_null()) {
		return p_a == p_b;
	}
	return p_a->get_tick() == p_b->get_tick() && p_a->get_attributes() == p_b->get_attributes() && p_a->get_tags() == p_b->get_tags() && p_a->get_active_effects() == p_b->get_active_effects();
}

float ASStateUtils::compute_state_difference(const Ref<ASStateSnapshot> &p_a, const Ref<ASStateSnapshot> &p_b) {
	if (p_a.is_null() || p_b.is_null()) {
		return p_a == p_b ? 0.0f : 1.0f;
	}

	float difference = p_a->get_tick() == p_b->get_tick() ? 0.0f : 1.0f;
	Dictionary a_attributes = p_a->get_attributes();
	Dictionary b_attributes = p_b->get_attributes();
	Array attribute_keys = a_attributes.keys();
	for (int i = 0; i < attribute_keys.size(); i++) {
		Variant key = attribute_keys[i];
		if (!b_attributes.has(key)) {
			difference += 1.0f;
		} else {
			difference += Math::abs((float)a_attributes[key] - (float)b_attributes[key]);
		}
	}
	attribute_keys = b_attributes.keys();
	for (int i = 0; i < attribute_keys.size(); i++) {
		if (!a_attributes.has(attribute_keys[i])) {
			difference += 1.0f;
		}
	}

	PackedStringArray a_tags = p_a->get_tags();
	PackedStringArray b_tags = p_b->get_tags();
	for (int i = 0; i < a_tags.size(); i++) {
		if (!b_tags.has(a_tags[i])) {
			difference += 1.0f;
		}
	}
	for (int i = 0; i < b_tags.size(); i++) {
		if (!a_tags.has(b_tags[i])) {
			difference += 1.0f;
		}
	}

	Array a_effects = p_a->get_active_effects();
	Array b_effects = p_b->get_active_effects();
	if (a_effects != b_effects) {
		difference += (float)MAX(1, MAX(a_effects.size(), b_effects.size()));
	}
	return difference;
}

PackedByteArray ASStateUtils::serialize_state(const Ref<ASStateSnapshot> &p_state) {
	if (p_state.is_null() || !validate_state(p_state)) {
		return PackedByteArray();
	}
	return p_state->serialize_binary();
}

Ref<ASStateSnapshot> ASStateUtils::deserialize_state(const PackedByteArray &p_data) {
	if (p_data.is_empty()) {
		return Ref<ASStateSnapshot>();
	}
	Ref<ASStateSnapshot> snapshot;
	snapshot.instantiate();
	snapshot->deserialize_binary(p_data);
	if (!validate_state(snapshot)) {
		return Ref<ASStateSnapshot>();
	}
	return snapshot;
}

PackedByteArray ASStateUtils::compress_state(const Ref<ASStateSnapshot> &p_state) {
	PackedByteArray serialized = serialize_state(p_state);
	if (serialized.is_empty()) {
		return PackedByteArray();
	}
#ifdef ABILITY_SYSTEM_GDEXTENSION
	PackedByteArray compressed = serialized.compress();
	if (compressed.is_empty()) {
		return PackedByteArray();
	}
	PackedByteArray result;
	result.resize(4);
	result.encode_u32(0, (uint32_t)serialized.size());
	result.append_array(compressed);
	return result;
#else
	if (serialized.size() > UINT32_MAX) {
		return PackedByteArray();
	}
	int64_t max_compressed_size = Compression::get_max_compressed_buffer_size(serialized.size(), Compression::MODE_FASTLZ);
	if (max_compressed_size <= 0) {
		return PackedByteArray();
	}
	PackedByteArray compressed;
	compressed.resize(max_compressed_size);
	int64_t compressed_size = Compression::compress(compressed.ptrw(), serialized.ptr(), serialized.size(), Compression::MODE_FASTLZ);
	if (compressed_size <= 0) {
		return PackedByteArray();
	}
	compressed.resize(compressed_size);
	PackedByteArray result;
	result.resize(4);
	uint32_t serialized_size = (uint32_t)serialized.size();
	for (uint32_t i = 0; i < 4; i++) {
		result.ptrw()[i] = (uint8_t)(serialized_size >> (i * 8));
	}
	result.append_array(compressed);
	return result;
#endif
}

Ref<ASStateSnapshot> ASStateUtils::decompress_state(const PackedByteArray &p_data) {
	constexpr uint32_t MAX_DECOMPRESSED_STATE_SIZE = 64 * 1024 * 1024;
	if (p_data.size() <= 4) {
		return Ref<ASStateSnapshot>();
	}
	uint32_t size;
#ifdef ABILITY_SYSTEM_GDEXTENSION
	size = p_data.decode_u32(0);
#else
	size = (uint32_t)p_data[0] | ((uint32_t)p_data[1] << 8) | ((uint32_t)p_data[2] << 16) | ((uint32_t)p_data[3] << 24);
#endif
	if (size == 0 || size > MAX_DECOMPRESSED_STATE_SIZE) {
		return Ref<ASStateSnapshot>();
	}
#ifdef ABILITY_SYSTEM_GDEXTENSION
	PackedByteArray compressed = p_data.slice(4);
	PackedByteArray serialized = compressed.decompress(size);
	if (serialized.size() != size) {
		return Ref<ASStateSnapshot>();
	}
	return deserialize_state(serialized);
#else
	PackedByteArray serialized;
	serialized.resize(size);
	int64_t decompressed_size = Compression::decompress(serialized.ptrw(), size, p_data.ptr() + 4, p_data.size() - 4, Compression::MODE_FASTLZ);
	if (decompressed_size != size) {
		return Ref<ASStateSnapshot>();
	}
	return deserialize_state(serialized);
#endif
}

bool ASStateUtils::validate_state(const Ref<ASStateSnapshot> &p_state) {
	return get_validation_errors(p_state).is_empty();
}

Array ASStateUtils::get_validation_errors(const Ref<ASStateSnapshot> &p_state) {
	Array errors;
	if (p_state.is_null()) {
		errors.push_back("Snapshot is null.");
		return errors;
	}
	if (p_state->get_tick() == 0) {
		errors.push_back("Snapshot tick must be greater than zero.");
	}
	Dictionary attributes = p_state->get_attributes();
	Array keys = attributes.keys();
	for (int i = 0; i < keys.size(); i++) {
		Variant value = attributes[keys[i]];
		if ((value.get_type() != Variant::INT && value.get_type() != Variant::FLOAT) || !Math::is_finite((double)value)) {
			errors.push_back("Attribute values must be numeric.");
			break;
		}
	}
	PackedStringArray tags = p_state->get_tags();
	for (int i = 0; i < tags.size(); i++) {
		if (tags[i].is_empty()) {
			errors.push_back("Tags must not be empty.");
			break;
		}
	}
	Array effects = p_state->get_active_effects();
	for (int i = 0; i < effects.size(); i++) {
		if (Variant(effects[i]).get_type() != Variant::DICTIONARY || !Dictionary(effects[i]).has("tag")) {
			errors.push_back("Each active effect must be a Dictionary with a tag.");
			break;
		}
		Variant effect_tag = Dictionary(effects[i])["tag"];
		if ((effect_tag.get_type() != Variant::STRING && effect_tag.get_type() != Variant::STRING_NAME) || String(effect_tag).is_empty()) {
			errors.push_back("Active effect tags must be non-empty strings.");
			break;
		}
	}
	return errors;
}

void ASStateUtils::dump_state(const Ref<ASStateSnapshot> &p_state) {
	if (p_state.is_null()) {
#ifdef ABILITY_SYSTEM_GDEXTENSION
		UtilityFunctions::print("ASComponentState: <null>");
#else
		print_line("ASComponentState: <null>");
#endif
		return;
	}
#ifdef ABILITY_SYSTEM_GDEXTENSION
	UtilityFunctions::print("=== ASComponentState Dump ===");
	UtilityFunctions::print("Tick: ", (int)p_state->get_tick());
	UtilityFunctions::print("Attributes: ", (int)p_state->get_attributes().size());
	UtilityFunctions::print("Tags: ", (int)p_state->get_tags().size());
	UtilityFunctions::print("Active Effects: ", (int)p_state->get_active_effects().size());
	UtilityFunctions::print("=== End State Dump ===");
#else
	print_line("=== ASComponentState Dump ===");
	print_line(vformat("Tick: %d", (int)p_state->get_tick()));
	print_line(vformat("Attributes: %d", (int)p_state->get_attributes().size()));
	print_line(vformat("Tags: %d", (int)p_state->get_tags().size()));
	print_line(vformat("Active Effects: %d", (int)p_state->get_active_effects().size()));
	print_line("=== End State Dump ===");
#endif
}

String ASStateUtils::state_to_string(const Ref<ASStateSnapshot> &p_state) {
	if (p_state.is_null()) {
		return "ASComponentState(<null>)";
	}
	return String("ASComponentState(tick=") + String::num(p_state->get_tick()) + ")";
}
