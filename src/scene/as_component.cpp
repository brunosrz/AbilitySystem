/**************************************************************************/
/*  as_component.cpp                                                      */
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
#include "src/scene/as_component.h"
#include "src/core/ability_system.h"
#include "src/core/as_ability_spec.h"
#include "src/core/as_cue_spec.h"
#include "src/core/as_effect_spec.h"
#include "src/core/as_tag_spec.h"
#include "src/resources/as_ability.h"
#include "src/resources/as_attribute.h"
#include "src/resources/as_attribute_set.h"
#include "src/resources/as_container.h"
#include "src/resources/as_cue.h"
#include "src/resources/as_effect.h"
#include "src/resources/as_package.h"
#include "src/resources/as_state_snapshot.h"
#else
#include "core/object/callable_mp.h"
#include "core/object/class_db.h"
#include "modules/ability_system/core/ability_system.h"
#include "modules/ability_system/core/as_ability_spec.h"
#include "modules/ability_system/core/as_cue_spec.h"
#include "modules/ability_system/core/as_effect_spec.h"
#include "modules/ability_system/core/as_tag_spec.h"
#include "modules/ability_system/resources/as_ability.h"
#include "modules/ability_system/resources/as_ability_phase.h"
#include "modules/ability_system/resources/as_attribute.h"
#include "modules/ability_system/resources/as_attribute_set.h"
#include "modules/ability_system/resources/as_container.h"
#include "modules/ability_system/resources/as_cue.h"
#include "modules/ability_system/resources/as_effect.h"
#include "modules/ability_system/resources/as_package.h"
#include "modules/ability_system/resources/as_state_snapshot.h"
#include "modules/ability_system/scene/as_component.h"
#include "scene/main/scene_tree.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
#include <godot_cpp/classes/animated_sprite2d.hpp>
#include <godot_cpp/classes/animated_sprite3d.hpp>
#include <godot_cpp/classes/animation_player.hpp>
#include <godot_cpp/classes/audio_stream.hpp>
#include <godot_cpp/classes/audio_stream_player.hpp>
#include <godot_cpp/classes/audio_stream_player2d.hpp>
#include <godot_cpp/classes/audio_stream_player3d.hpp>
#include <godot_cpp/classes/character_body2d.hpp>
#include <godot_cpp/classes/character_body3d.hpp>
#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/multiplayer_api.hpp>
#include <godot_cpp/classes/project_settings.hpp>
#include <godot_cpp/classes/sprite3d.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#else
#include "core/config/engine.h"
#include "core/config/project_settings.h"
#include "core/os/os.h"
#include "core/os/time.h"
#include "scene/2d/animated_sprite_2d.h"
#include "scene/2d/audio_stream_player_2d.h"
#include "scene/2d/physics/character_body_2d.h"
#include "scene/3d/audio_stream_player_3d.h"
#include "scene/3d/physics/character_body_3d.h"
#include "scene/3d/sprite_3d.h"
#include "scene/animation/animation_player.h"
#include "scene/audio/audio_stream_player.h"
#include "scene/main/multiplayer_api.h"
#include "servers/audio/audio_stream.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
using namespace godot;
#endif

// Methods implementation

void ASComponent::_bind_methods() {
	// --- Ability Container ---
	ClassDB::bind_method(D_METHOD("set_container", "container"), &ASComponent::set_container);
	ClassDB::bind_method(D_METHOD("get_container"), &ASComponent::get_container);
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "container", PROPERTY_HINT_RESOURCE_TYPE, "ASContainer"), "set_container", "get_container");

	ClassDB::bind_method(D_METHOD("set_snapshot_state", "snapshot"), &ASComponent::set_snapshot_state);
	ClassDB::bind_method(D_METHOD("get_snapshot_state"), &ASComponent::get_snapshot_state);
	ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "snapshot_state", PROPERTY_HINT_RESOURCE_TYPE, "ASStateSnapshot"), "set_snapshot_state", "get_snapshot_state");

	// --- Initialization API ---
	ClassDB::bind_method(D_METHOD("apply_container", "container", "level"), &ASComponent::apply_container, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("add_attribute_set", "set"), &ASComponent::add_attribute_set);

	// --- Ability Management API ---
	ClassDB::bind_method(D_METHOD("unlock_ability_by_tag", "tag"), &ASComponent::unlock_ability_by_tag);
	ClassDB::bind_method(D_METHOD("unlock_ability_by_resource", "ability"), &ASComponent::unlock_ability_by_resource);
	ClassDB::bind_method(D_METHOD("lock_ability_by_tag", "tag"), &ASComponent::lock_ability_by_tag);
	ClassDB::bind_method(D_METHOD("lock_ability_by_resource", "ability"), &ASComponent::lock_ability_by_resource);
	ClassDB::bind_method(D_METHOD("is_ability_unlocked", "tag"), &ASComponent::is_ability_unlocked);

	// --- Ability Activation API (By Tag) ---
	ClassDB::bind_method(D_METHOD("can_activate_ability_by_tag", "tag"), &ASComponent::can_activate_ability_by_tag);
	ClassDB::bind_method(D_METHOD("try_activate_ability_by_tag", "tag", "target_node"), &ASComponent::try_activate_ability_by_tag, DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("cancel_ability_by_tag", "tag"), &ASComponent::cancel_ability_by_tag);
	ClassDB::bind_method(D_METHOD("is_ability_active", "tag"), &ASComponent::is_ability_active);

	// --- Ability Activation API (By Resource) ---
	ClassDB::bind_method(D_METHOD("can_activate_ability_by_resource", "ability"), &ASComponent::can_activate_ability_by_resource);
	ClassDB::bind_method(D_METHOD("try_activate_ability_by_resource", "ability", "target_node", "parent_id"), &ASComponent::try_activate_ability_by_resource, DEFVAL(Variant()), DEFVAL(0));
	ClassDB::bind_method(D_METHOD("cancel_ability_by_resource", "ability"), &ASComponent::cancel_ability_by_resource);

	ClassDB::bind_method(D_METHOD("cancel_all_abilities"), &ASComponent::cancel_all_abilities);

	// --- Effect Activation API (By Tag) ---
	ClassDB::bind_method(D_METHOD("can_activate_effect_by_tag", "tag"), &ASComponent::can_activate_effect_by_tag);
	ClassDB::bind_method(D_METHOD("try_activate_effect_by_tag", "tag", "level", "target_node"), &ASComponent::try_activate_effect_by_tag, DEFVAL(1.0f), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("cancel_effect_by_tag", "tag"), &ASComponent::cancel_effect_by_tag);

	// --- Effect Activation API (By Resource) ---
	ClassDB::bind_method(D_METHOD("can_activate_effect_by_resource", "effect"), &ASComponent::can_activate_effect_by_resource);
	ClassDB::bind_method(D_METHOD("try_activate_effect_by_resource", "effect", "level", "target_node"), &ASComponent::try_activate_effect_by_resource, DEFVAL(1.0f), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("cancel_effect_by_resource", "effect"), &ASComponent::cancel_effect_by_resource);

	// --- Effect Specification API (Low level) ---
	ClassDB::bind_method(D_METHOD("make_outgoing_spec", "effect", "level", "target_node"), &ASComponent::make_outgoing_spec, DEFVAL(1.0f), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("apply_effect_spec_to_self", "spec"), &ASComponent::apply_effect_spec_to_self);
	ClassDB::bind_method(D_METHOD("apply_effect_spec_to_target", "spec", "target"), &ASComponent::apply_effect_spec_to_target);
	ClassDB::bind_method(D_METHOD("remove_active_effect", "spec"), &ASComponent::remove_active_effect);
	ClassDB::bind_method(D_METHOD("remove_effect_by_tag", "tag"), &ASComponent::remove_effect_by_tag);
	ClassDB::bind_method(D_METHOD("remove_effect_by_resource", "effect"), &ASComponent::remove_effect_by_resource);
	ClassDB::bind_method(D_METHOD("clear_effects"), &ASComponent::clear_effects);
	ClassDB::bind_method(D_METHOD("apply_effect_by_tag", "tag", "level", "target_node"), &ASComponent::apply_effect_by_tag, DEFVAL(1.0f), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("apply_effect_by_resource", "effect", "level", "target_node"), &ASComponent::apply_effect_by_resource, DEFVAL(1.0f), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("apply_package", "package", "level", "source_component"), &ASComponent::apply_package, DEFVAL(1.0f), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("has_active_effect_by_tag", "tag"), &ASComponent::has_active_effect_by_tag);
	ClassDB::bind_method(D_METHOD("has_active_effect_by_resource", "effect"), &ASComponent::has_active_effect_by_resource);

	// --- Attribute API (By Tag) ---
	ClassDB::bind_method(D_METHOD("get_attribute_value_by_tag", "tag"), &ASComponent::get_attribute_value_by_tag);
	ClassDB::bind_method(D_METHOD("get_attribute_base_value_by_tag", "tag"), &ASComponent::get_attribute_base_value_by_tag);
	ClassDB::bind_method(D_METHOD("set_attribute_base_value_by_tag", "tag", "value"), &ASComponent::set_attribute_base_value_by_tag);
	ClassDB::bind_method(D_METHOD("has_attribute_by_tag", "tag"), &ASComponent::has_attribute_by_tag);

	// --- Attribute API (By Resource) ---
	ClassDB::bind_method(D_METHOD("get_attribute_value_by_resource", "attribute"), &ASComponent::get_attribute_value_by_resource);
	ClassDB::bind_method(D_METHOD("get_attribute_base_value_by_resource", "attribute"), &ASComponent::get_attribute_base_value_by_resource);
	ClassDB::bind_method(D_METHOD("set_attribute_base_value_by_resource", "attribute", "value"), &ASComponent::set_attribute_base_value_by_resource);
	ClassDB::bind_method(D_METHOD("has_attribute_by_resource", "attribute"), &ASComponent::has_attribute_by_resource);

	ClassDB::bind_method(D_METHOD("get_attribute_max_value", "tag"), &ASComponent::get_attribute_max_value);
	ClassDB::bind_method(D_METHOD("get_attribute_percent", "tag"), &ASComponent::get_attribute_percent);

	ClassDB::bind_method(D_METHOD("start_cooldown", "ability_tag", "duration", "tags"), &ASComponent::start_cooldown);
	ClassDB::bind_method(D_METHOD("is_on_cooldown", "ability_tag"), &ASComponent::is_on_cooldown);
	ClassDB::bind_method(D_METHOD("get_cooldown_remaining", "ability_tag"), &ASComponent::get_cooldown_remaining);
	ClassDB::bind_method(D_METHOD("get_cooldown_percent", "ability_tag"), &ASComponent::get_cooldown_percent);
	ClassDB::bind_method(D_METHOD("tick", "delta"), &ASComponent::tick);

	// --- Tag Management ---
	ClassDB::bind_method(D_METHOD("add_tag", "tag"), &ASComponent::add_tag);
	ClassDB::bind_method(D_METHOD("remove_tag", "tag"), &ASComponent::remove_tag);
	ClassDB::bind_method(D_METHOD("remove_all_tags"), &ASComponent::remove_all_tags);
	ClassDB::bind_method(D_METHOD("has_tag", "tag"), &ASComponent::has_tag);
	ClassDB::bind_method(D_METHOD("get_tags"), &ASComponent::get_tags);
	ClassDB::bind_method(D_METHOD("get_attribute_sets"), &ASComponent::get_attribute_sets);
	ClassDB::bind_method(D_METHOD("get_unlocked_abilities"), &ASComponent::get_unlocked_abilities);
	ClassDB::bind_method(D_METHOD("get_active_abilities"), &ASComponent::get_active_abilities);
	ClassDB::bind_method(D_METHOD("get_active_effects"), &ASComponent::get_active_effects);
	ClassDB::bind_method(D_METHOD("get_registered_cues"), &ASComponent::get_registered_cues);
	ClassDB::bind_method(D_METHOD("get_active_cues"), &ASComponent::get_active_cues);
	ClassDB::bind_method(D_METHOD("get_owned_tags"), &ASComponent::get_owned_tags);
	ClassDB::bind_method(D_METHOD("find_effect_by_tag", "tag"), &ASComponent::find_effect_by_tag);

	// --- Multiplayer & Prediction ---
	ClassDB::bind_method(D_METHOD("capture_snapshot"), &ASComponent::capture_snapshot);
	ClassDB::bind_method(D_METHOD("apply_snapshot", "tick"), &ASComponent::apply_snapshot);
	ClassDB::bind_method(D_METHOD("rollback_to_tick", "tick"), &ASComponent::rollback_to_tick);
	ClassDB::bind_method(D_METHOD("_is_server"), &ASComponent::_is_server);
	ClassDB::bind_method(D_METHOD("_is_local_authority"), &ASComponent::_is_local_authority);

	ClassDB::bind_method(D_METHOD("request_activate_ability", "tag"), &ASComponent::request_activate_ability);
	ClassDB::bind_method(D_METHOD("confirm_ability_activation", "tag"), &ASComponent::confirm_ability_activation);

	// --- Cue Activation API (By Tag) ---
	ClassDB::bind_method(D_METHOD("can_activate_cue_by_tag", "tag"), &ASComponent::can_activate_cue_by_tag);
	ClassDB::bind_method(D_METHOD("try_activate_cue_by_tag", "tag", "data", "target_node"), &ASComponent::try_activate_cue_by_tag, DEFVAL(Dictionary()), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("cancel_cue_by_tag", "tag"), &ASComponent::cancel_cue_by_tag);

	// --- Cue Activation API (By Resource) ---
	ClassDB::bind_method(D_METHOD("can_activate_cue_by_resource", "cue"), &ASComponent::can_activate_cue_by_resource);
	ClassDB::bind_method(D_METHOD("try_activate_cue_by_resource", "cue", "data", "target_node"), &ASComponent::try_activate_cue_by_resource, DEFVAL(Dictionary()), DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("cancel_cue_by_resource", "cue"), &ASComponent::cancel_cue_by_resource);

	ClassDB::bind_method(D_METHOD("register_cue_resource", "cue"), &ASComponent::register_cue_resource);
	ClassDB::bind_method(D_METHOD("unregister_cue_resource", "tag"), &ASComponent::unregister_cue_resource);
	ClassDB::bind_method(D_METHOD("get_cue_resource", "tag"), &ASComponent::get_cue_resource);

	// --- Montage API ---
	ClassDB::bind_method(D_METHOD("play_montage", "name", "target"), &ASComponent::play_montage, DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("stop_montage", "target"), &ASComponent::stop_montage, DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("is_montage_playing", "name", "target"), &ASComponent::is_montage_playing, DEFVAL(Variant()));
	ClassDB::bind_method(D_METHOD("play_sound", "sound", "target"), &ASComponent::play_sound, DEFVAL(Variant()));

	// --- Node Registration ---
	ClassDB::bind_method(D_METHOD("register_node", "name", "node"), &ASComponent::register_node);
	ClassDB::bind_method(D_METHOD("unregister_node", "name"), &ASComponent::unregister_node);
	ClassDB::bind_method(D_METHOD("get_node_ptr", "name"), &ASComponent::get_node_ptr);

	ClassDB::bind_method(D_METHOD("set_animation_player", "node"), &ASComponent::set_animation_player);
	ClassDB::bind_method(D_METHOD("get_animation_player"), &ASComponent::get_animation_player);
	ClassDB::bind_method(D_METHOD("set_audio_player", "node"), &ASComponent::set_audio_player);
	ClassDB::bind_method(D_METHOD("get_audio_player"), &ASComponent::get_audio_player);

	// --- Metadata Preview ---
	ClassDB::bind_method(D_METHOD("get_ability_duration_preview", "tag"), &ASComponent::get_ability_duration_preview);
	ClassDB::bind_method(D_METHOD("get_ability_cost_preview", "tag", "attribute"), &ASComponent::get_ability_cost_preview);
	ClassDB::bind_method(D_METHOD("get_ability_cooldown_preview", "tag"), &ASComponent::get_ability_cooldown_preview);

	// --- Calculation Engine ---
	ClassDB::bind_method(D_METHOD("calculate_modifier_magnitude", "spec", "modifier_index"), &ASComponent::calculate_modifier_magnitude);
	ClassDB::bind_method(D_METHOD("calculate_effect_duration", "spec"), &ASComponent::calculate_effect_duration);

	GDVIRTUAL_BIND(_on_calculate_custom_magnitude, "effect_spec", "modifier_index");

	// --- Signals ---
	ADD_SIGNAL(MethodInfo("attribute_changed", PropertyInfo(Variant::STRING_NAME, "attribute_name"), PropertyInfo(Variant::FLOAT, "old_value"), PropertyInfo(Variant::FLOAT, "new_value")));
	ADD_SIGNAL(MethodInfo("tag_changed", PropertyInfo(Variant::STRING_NAME, "tag_name"), PropertyInfo(Variant::BOOL, "is_present")));
	ADD_SIGNAL(MethodInfo("ability_activated", PropertyInfo(Variant::OBJECT, "ability_spec", PROPERTY_HINT_NONE, "ASAbilitySpec")));
	ADD_SIGNAL(MethodInfo("ability_ended", PropertyInfo(Variant::OBJECT, "ability_spec", PROPERTY_HINT_NONE, "ASAbilitySpec"), PropertyInfo(Variant::BOOL, "was_cancelled")));
	ADD_SIGNAL(MethodInfo("ability_failed", PropertyInfo(Variant::STRING_NAME, "ability_name"), PropertyInfo(Variant::STRING, "reason")));

	ADD_SIGNAL(MethodInfo("effect_failed", PropertyInfo(Variant::STRING_NAME, "effect_name"), PropertyInfo(Variant::STRING, "reason")));
	ADD_SIGNAL(MethodInfo("cue_failed", PropertyInfo(Variant::STRING_NAME, "cue_name"), PropertyInfo(Variant::STRING, "reason")));

	ADD_SIGNAL(MethodInfo("effect_applied", PropertyInfo(Variant::OBJECT, "effect_spec", PROPERTY_HINT_NONE, "ASEffectSpec")));
	ADD_SIGNAL(MethodInfo("effect_removed", PropertyInfo(Variant::OBJECT, "effect_spec", PROPERTY_HINT_NONE, "ASEffectSpec")));
	ADD_SIGNAL(MethodInfo("tag_event_received", PropertyInfo(Variant::STRING_NAME, "event_tag"), PropertyInfo(Variant::DICTIONARY, "data")));
	ADD_SIGNAL(MethodInfo("cooldown_started", PropertyInfo(Variant::STRING_NAME, "ability_tag"), PropertyInfo(Variant::FLOAT, "duration")));
	ADD_SIGNAL(MethodInfo("cooldown_ended", PropertyInfo(Variant::STRING_NAME, "ability_tag")));

	// --- AS Events ---
	ClassDB::bind_method(D_METHOD("dispatch_event", "tag", "instigator", "magnitude", "custom_payload"), &ASComponent::dispatch_event, DEFVAL(Variant()), DEFVAL(0.0f), DEFVAL(Dictionary()));
	ClassDB::bind_method(D_METHOD("has_event_occurred", "tag", "lookback_sec"), &ASComponent::has_event_occurred, DEFVAL(1.0f));
	ClassDB::bind_method(D_METHOD("clear_event_history"), &ASComponent::clear_event_history);

	// --- AS Tag Historical ---
	ClassDB::bind_method(D_METHOD("clear_tag_history"), &ASComponent::clear_tag_history);
	ClassDB::bind_method(D_METHOD("clear_name_history"), &ASComponent::clear_name_history);
	ClassDB::bind_method(D_METHOD("clear_conditional_history"), &ASComponent::clear_conditional_history);
	ClassDB::bind_method(D_METHOD("clear_attribute_history"), &ASComponent::clear_attribute_history);
	ClassDB::bind_method(D_METHOD("clear_ability_history"), &ASComponent::clear_ability_history);
	ClassDB::bind_method(D_METHOD("clear_effect_history"), &ASComponent::clear_effect_history);
	ClassDB::bind_method(D_METHOD("clear_cue_history"), &ASComponent::clear_cue_history);
	ClassDB::bind_method(D_METHOD("clear_all_history"), &ASComponent::clear_all_history);

	ClassDB::bind_method(D_METHOD("get_name_history_size"), &ASComponent::get_name_history_size);
	ClassDB::bind_method(D_METHOD("get_conditional_history_size"), &ASComponent::get_conditional_history_size);
	ClassDB::bind_method(D_METHOD("get_event_history_size"), &ASComponent::get_event_history_size);
	ClassDB::bind_method(D_METHOD("get_attribute_history_size"), &ASComponent::get_attribute_history_size);
	ClassDB::bind_method(D_METHOD("get_ability_history_size"), &ASComponent::get_ability_history_size);
	ClassDB::bind_method(D_METHOD("get_effect_history_size"), &ASComponent::get_effect_history_size);
	ClassDB::bind_method(D_METHOD("get_cue_history_size"), &ASComponent::get_cue_history_size);

	ClassDB::bind_method(D_METHOD("get_attribute_history", "lookback_sec"), &ASComponent::get_attribute_history, DEFVAL(1.0f));
	ClassDB::bind_method(D_METHOD("get_ability_history", "lookback_sec"), &ASComponent::get_ability_history, DEFVAL(1.0f));
	ClassDB::bind_method(D_METHOD("get_effect_history", "lookback_sec"), &ASComponent::get_effect_history, DEFVAL(1.0f));
	ClassDB::bind_method(D_METHOD("get_cue_history", "lookback_sec"), &ASComponent::get_cue_history, DEFVAL(1.0f));
	ClassDB::bind_method(D_METHOD("get_attribute_last_delta", "attribute"), &ASComponent::get_attribute_last_delta);

	ADD_SIGNAL(MethodInfo("event_received", PropertyInfo(Variant::STRING_NAME, "tag"), PropertyInfo(Variant::OBJECT, "instigator", PROPERTY_HINT_NODE_TYPE, "Node"), PropertyInfo(Variant::FLOAT, "magnitude"), PropertyInfo(Variant::DICTIONARY, "custom_payload")));
}

ASComponent *ASComponent::resolve(Node *p_node, const StringName &p_alias) {
	if (!p_node) {
		return nullptr;
	}

	// 1. Direct check: the node itself
	ASComponent *asc = Object::cast_to<ASComponent>(p_node);
	if (asc) {
		return asc;
	}

	// 2. Child check: first ASComponent child
	if (p_node != nullptr) {
		for (int i = 0; i < p_node->get_child_count(); i++) {
			Node *child = p_node->get_child(i);
			asc = Object::cast_to<ASComponent>(child);
			if (asc) {
				return asc;
			}
		}
	}

	return nullptr;
}

void ASComponent::_notification(int p_what) {
	switch (p_what) {
		case NOTIFICATION_READY: {
			if (Engine::get_singleton()->is_editor_hint()) {
				set_physics_process(false);
				set_process(false);
				return;
			}

			// Validate parent is CharacterBody2D or CharacterBody3D
			Node *parent = get_parent();
			if (!parent || (!Object::cast_to<CharacterBody2D>(parent) && !Object::cast_to<CharacterBody3D>(parent))) {
				ERR_PRINT("ASComponent FATAL: Can only be child of CharacterBody2D or CharacterBody3D. Disabling component.");
				set_physics_process(false);
				return;
			}

			// Cache the validated CharacterBody parent
			character_body_2d = (CharacterBody2D *)Object::cast_to<CharacterBody2D>(parent);
			character_body_3d = (CharacterBody3D *)Object::cast_to<CharacterBody3D>(parent);

			if (container.is_valid()) {
				apply_container(container);
			}

			// Explicitly disable idle process to ensure 100% physics-based operation
			set_process(false);
			set_physics_process(true);
		} break;
		case NOTIFICATION_PHYSICS_PROCESS: {
			if (Engine::get_singleton()->is_editor_hint()) {
				return;
			}

			if (_is_local_authority()) {
				tick(get_physics_process_delta_time());
			} else {
				// Clients still need to advance their local tick clock
				current_tick++;
				// If we have active abilities (predicted), we MUST tick to process their logic
				if (!active_abilities.is_empty()) {
					tick(get_physics_process_delta_time());
				}
			}
		} break;
	}
}

void ASComponent::_process_cooldowns(float p_delta) {
	if (active_cooldowns.is_empty()) {
		return;
	}

	// Safe iteration: copy keys first to avoid iterator invalidation during re-entrant calls
	Vector<StringName> keys;
	for (const KeyValue<StringName, ASCooldownData> &E : active_cooldowns) {
		keys.push_back(E.key);
	}

	Vector<StringName> to_remove;
	for (int i = 0; i < keys.size(); i++) {
		StringName key = keys[i];
		if (!active_cooldowns.has(key)) {
			continue;
		}

		ASCooldownData &cd = active_cooldowns[key];
		cd.update(p_delta);

		if (cd.is_expired()) {
			// Cleanup tags - this might trigger re-entrant calls!
			for (int j = 0; j < cd.tags.size(); j++) {
				remove_tag(cd.tags[j]);
			}
			to_remove.push_back(key);
		}
	}

	for (int i = 0; i < to_remove.size(); i++) {
		active_cooldowns.erase(to_remove[i]);
		emit_signal("cooldown_ended", to_remove[i]);
	}
}

void ASComponent::start_cooldown(const StringName &p_ability_tag, float p_duration, const TypedArray<StringName> &p_cooldown_tags) {
	if (p_duration <= 0) {
		return;
	}

	ASCooldownData cd;
	cd.remaining = p_duration;
	cd.initial_duration = p_duration;
	cd.tags = p_cooldown_tags;
	active_cooldowns[p_ability_tag] = cd;

	for (int i = 0; i < p_cooldown_tags.size(); i++) {
		add_tag(p_cooldown_tags[i]);
	}

	emit_signal("cooldown_started", p_ability_tag, p_duration);
}

bool ASComponent::is_on_cooldown(const StringName &p_ability_tag) const {
	return active_cooldowns.has(p_ability_tag);
}

float ASComponent::get_cooldown_remaining(const StringName &p_ability_tag) const {
	if (active_cooldowns.has(p_ability_tag)) {
		return active_cooldowns[p_ability_tag].remaining;
	}
	return 0.0f;
}

float ASComponent::get_cooldown_percent(const StringName &p_ability_tag) const {
	if (active_cooldowns.has(p_ability_tag)) {
		const ASCooldownData &cd = active_cooldowns[p_ability_tag];
		if (cd.initial_duration > 0.0f) {
			return cd.remaining / cd.initial_duration;
		}
	}
	return 0.0f;
}

float ASComponent::get_attribute_max_value(const StringName &p_tag) const {
	for (int i = 0; i < attribute_sets.size(); i++) {
		if (attribute_sets[i].is_valid() && attribute_sets[i]->has_attribute(p_tag)) {
			// Get attribute resource to find max value
			Ref<ASAttribute> attr_res = attribute_sets[i]->get_attribute_definition(p_tag);
			if (attr_res.is_valid()) {
				return attr_res->get_max_value();
			}
			return 100.0f; // Fallback
		}
	}
	return 0.0f;
}

float ASComponent::get_attribute_percent(const StringName &p_tag) const {
	float current = get_attribute_value_by_tag(p_tag);
	float max = get_attribute_max_value(p_tag);
	if (max > 0.0f) {
		return current / max;
	}
	return 0.0f;
}

void ASComponent::set_attribute_base_value_by_tag(const StringName &p_tag, float p_value) {
	if (is_inside_tree() && !is_multiplayer_authority() && !_is_predicting) {
		return;
	}
	for (int i = 0; i < attribute_sets.size(); i++) {
		if (attribute_sets[i].is_valid() && attribute_sets[i]->has_attribute(p_tag)) {
			float old_val = attribute_sets[i]->get_attribute_base_value(p_tag);
			attribute_sets[i]->set_attribute_base_value(p_tag, p_value);

			// Record history
			ASAttributeHistorical entry;
			entry.attribute = p_tag;
			entry.old_value = old_val;
			entry.new_value = p_value;
			entry.delta = p_value - old_val;
#ifdef ABILITY_SYSTEM_GDEXTENSION
			entry.timestamp = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
			entry.timestamp = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
			entry.tick_id = current_tick;
			_attribute_history.push_back(entry);
			if (_attribute_history.size() > _attr_history_max_size) {
				_attribute_history.remove_at(0);
			}

			_update_attribute_current_values();
			return;
		}
	}
}

void ASComponent::add_tag(const StringName &p_tag) {
	if (is_inside_tree() && !is_multiplayer_authority() && !_is_predicting) {
		return;
	}
	if (owned_tags.is_valid()) {
		if (owned_tags->add_tag(p_tag)) {
			// Register in appropriate history
			ASTagType tag_type = ASTagUtils::detect_tag_type(p_tag);

			switch (tag_type) {
				case ASTagType::NAME: {
					_record_name_tag_event(p_tag, true);
					break;
				}
				case ASTagType::CONDITIONAL: {
					_record_conditional_tag_event(p_tag, true);
					break;
				}
				case ASTagType::EVENT:
					// Events are handled by dispatch_event, not add_tag
					break;
				case ASTagType::UNKNOWN:
					break;
			}

			_cancel_abilities_invalidated_by_tag_state();
			_handle_ability_triggers(p_tag, ASAbility::TRIGGER_ON_TAG_ADDED);
			emit_signal("tag_changed", p_tag, true);
		}
	}
}

void ASComponent::remove_tag(const StringName &p_tag) {
	if (is_inside_tree() && !is_multiplayer_authority() && !_is_predicting) {
		return;
	}
	if (owned_tags.is_valid()) {
		if (owned_tags->remove_tag(p_tag)) {
			// Register in appropriate history
			ASTagType tag_type = ASTagUtils::detect_tag_type(p_tag);

			switch (tag_type) {
				case ASTagType::NAME: {
					_record_name_tag_event(p_tag, false);
					break;
				}
				case ASTagType::CONDITIONAL: {
					_record_conditional_tag_event(p_tag, false);
					break;
				}
				case ASTagType::EVENT:
					// Events are handled by dispatch_event, not remove_tag
					break;
				case ASTagType::UNKNOWN:
					break;
			}

			_cancel_abilities_invalidated_by_tag_state();
			_handle_ability_triggers(p_tag, ASAbility::TRIGGER_ON_TAG_REMOVED);
			emit_signal("tag_changed", p_tag, false);
		}
	}
}

void ASComponent::remove_all_tags() {
	if (is_inside_tree() && !is_multiplayer_authority() && !_is_predicting) {
		return;
	}
	if (owned_tags.is_null()) {
		return;
	}
	TypedArray<StringName> tags = get_tags();
	owned_tags->clear();
	_cancel_abilities_invalidated_by_tag_state();
	for (int i = 0; i < tags.size(); i++) {
		emit_signal("tag_changed", (StringName)tags[i], false);
		_handle_ability_triggers((StringName)tags[i], ASAbility::TRIGGER_ON_TAG_REMOVED);
	}
}

void ASComponent::_cancel_abilities_invalidated_by_tag_state() {
	Vector<Ref<ASAbilitySpec>> active_snapshot = active_abilities;
	for (int i = active_snapshot.size() - 1; i >= 0; i--) {
		Ref<ASAbilitySpec> spec = active_snapshot[i];
		if (spec.is_null() || !spec->get_is_active() || active_abilities.find(spec) == -1) {
			continue;
		}
		Ref<ASAbility> ability = spec->get_ability();
		if (ability.is_valid() && !ability->has_valid_activation_tag_state(this)) {
			_end_ability_spec(spec, true);
		}
	}
}

void ASComponent::_end_ability_spec(const Ref<ASAbilitySpec> &p_spec, bool p_cancelled) {
	if (p_spec.is_null() || !p_spec->get_is_active()) {
		return;
	}
	Ref<ASAbility> ability = p_spec->get_ability();
	if (ability.is_null()) {
		p_spec->set_is_active(false);
		int active_index = active_abilities.find(p_spec);
		if (active_index != -1) {
			active_abilities.remove_at(active_index);
		}
		return;
	}

	// Mark inactive and detach before callbacks. Removing owned tags or executing
	// cues can re-enter cancellation; this makes the lifecycle exactly once.
	p_spec->set_is_active(false);
	int active_index = active_abilities.find(p_spec);
	if (active_index != -1) {
		active_abilities.remove_at(active_index);
	}
	TypedArray<ASAbilitySpec> sub_specs = p_spec->get_sub_specs();
	for (int i = sub_specs.size() - 1; i >= 0; i--) {
		Ref<ASAbilitySpec> sub_spec = sub_specs[i];
		if (sub_spec.is_valid() && sub_spec->get_is_active()) {
			_end_ability_spec(sub_spec, true);
		}
	}

	ability->end_ability(this, p_spec);
	_record_ability_event(ability->get_ability_tag(), p_cancelled ? "Canceled" : "Finished", nullptr, p_spec->get_level());
	TypedArray<StringName> end_events = ability->get_events_on_end();
	for (int i = 0; i < end_events.size(); i++) {
		dispatch_event(end_events[i]);
	}
	ObjectID parent_id = p_spec->get_parent_id();
	if (parent_id.is_valid()) {
		Object *parent_object = ObjectDB::get_instance(parent_id);
		ASAbilitySpec *parent_spec = Object::cast_to<ASAbilitySpec>(parent_object);
		if (parent_spec) {
			parent_spec->remove_sub_spec(p_spec);
		}
	}
	emit_signal("ability_ended", p_spec, p_cancelled);
}

bool ASComponent::has_tag(const StringName &p_tag) const {
	if (owned_tags.is_null()) {
		return false;
	}
	return owned_tags->has_tag(p_tag, false);
}

TypedArray<StringName> ASComponent::get_tags() const {
	if (owned_tags.is_null()) {
		return TypedArray<StringName>();
	}
	return owned_tags->get_all_tags();
}

Ref<ASTagSpec> ASComponent::get_owned_tags() const {
	return owned_tags;
}

TypedArray<ASAbilitySpec> ASComponent::get_unlocked_abilities() const {
	TypedArray<ASAbilitySpec> ret;
	for (int i = 0; i < unlocked_abilities.size(); i++) {
		ret.push_back(unlocked_abilities[i]);
	}
	return ret;
}

TypedArray<ASAbilitySpec> ASComponent::get_active_abilities() const {
	TypedArray<ASAbilitySpec> ret;
	for (int i = 0; i < active_abilities.size(); i++) {
		ret.push_back(active_abilities[i]);
	}
	return ret;
}

TypedArray<ASEffectSpec> ASComponent::get_active_effects() const {
	TypedArray<ASEffectSpec> ret;
	for (int i = 0; i < active_effects.size(); i++) {
		ret.push_back(active_effects[i]);
	}
	return ret;
}

TypedArray<ASCueSpec> ASComponent::get_active_cues() const {
	TypedArray<ASCueSpec> ret;
	for (int i = 0; i < active_cues.size(); i++) {
		ret.push_back(active_cues[i]);
	}
	return ret;
}

TypedArray<ASCue> ASComponent::get_registered_cues() const {
	TypedArray<ASCue> ret;
	for (int i = 0; i < registered_cues.size(); i++) {
		ret.push_back(registered_cues[i]);
	}
	return ret;
}

void ASComponent::tick(float p_delta) {
	current_tick++;
	_process_effects(p_delta);
	_process_abilities(p_delta);
	_process_cooldowns(p_delta);

	capture_snapshot(); // Cache every tick for accurate prediction/rollback
}

void ASComponent::_process_effects(float p_delta) {
	if (active_effects.is_empty()) {
		return;
	}

	bool removed_any = false;
	bool recalculate_needed = false;

	// Use a copy for safe iteration because _remove_effect_at_index triggers tags/signals
	// which can modify the active_effects vector re-entrantly.
	Vector<Ref<ASEffectSpec>> effects_to_process = active_effects;

	for (int i = effects_to_process.size() - 1; i >= 0; i--) {
		Ref<ASEffectSpec> spec = effects_to_process[i];
		if (spec.is_null()) {
			continue;
		}

		// Verify it's still in the main list
		int current_idx = active_effects.find(spec);
		if (current_idx == -1) {
			continue;
		}

		Ref<ASEffect> effect = spec->get_effect();

		// --- Periodic tick ---
		if (effect->get_period() > 0.0f) {
			float timer = spec->get_period_timer() - p_delta;
			if (timer <= 0.0f) {
				timer += effect->get_period();
				// Apply instant-style attribute modification for this tick
				for (int j = 0; j < effect->get_modifier_count(); j++) {
					StringName attr = effect->get_modifier_attribute(j);
					ASEffect::ModifierOp op = effect->get_modifier_operation(j);
					float mag = calculate_modifier_magnitude(spec, j);
					float current_base = get_attribute_base_value_by_tag(attr);
					float next_base = current_base;
					switch (op) {
						case ASEffect::OP_ADD:
							next_base += mag;
							break;
						case ASEffect::OP_MULTIPLY:
							next_base *= mag;
							break;
						case ASEffect::OP_DIVIDE:
							if (mag != 0) {
								next_base /= mag;
							}
							break;
						case ASEffect::OP_OVERRIDE:
							next_base = mag;
							break;
					}
					set_attribute_base_value_by_tag(attr, next_base);
				}
				recalculate_needed = true;
			}
			spec->set_period_timer(timer);
		}

		// Process a periodic tick at the duration boundary before expiring the effect.
		if (effect->get_duration_policy() == ASEffect::POLICY_DURATION) {
			float remaining = spec->get_duration_remaining() - p_delta;
			spec->set_duration_remaining(remaining);
			if (remaining <= 0) {
				current_idx = active_effects.find(spec);
				if (current_idx != -1) {
					_remove_effect_at_index(current_idx);
					removed_any = true;
				}
				continue;
			}
		}
	}

	if (removed_any || recalculate_needed) {
		_update_attribute_current_values();
	}
}

void ASComponent::_process_abilities(float p_delta) {
	if (active_abilities.is_empty()) {
		return;
	}

	// Safe iteration: copy to handle re-entrant activation/cancellation
	Vector<Ref<ASAbilitySpec>> to_process = active_abilities;

	for (int i = to_process.size() - 1; i >= 0; i--) {
		Ref<ASAbilitySpec> spec = to_process[i];
		if (spec.is_null()) {
			continue;
		}

		// Process only if still active and in our real list
		int current_idx = active_abilities.find(spec);
		if (current_idx == -1) {
			continue;
		}

		if (!spec->tick(p_delta)) {
			ObjectID parent_id = spec->get_parent_id();
			_end_ability_spec(spec, false);

			// Phase Transition logic: if this was a phase, try starting the next one.
			if (parent_id.is_valid()) {
				// Clean up this spec from parent's sub-specs first
				Object *p_obj = ObjectDB::get_instance(parent_id);
				ASAbilitySpec *p_spec = Object::cast_to<ASAbilitySpec>(p_obj);
				if (p_spec) {
					p_spec->remove_sub_spec(spec);
				}

				bool phase_started = true;

				// Loop to handle multiple sequential instant phases in the same frame
				while (phase_started) {
					phase_started = false;
					Object *parent_obj = ObjectDB::get_instance(parent_id);
					ASAbilitySpec *parent_spec = Object::cast_to<ASAbilitySpec>(parent_obj);

					if (parent_spec && parent_spec->get_is_active()) {
						Ref<ASAbility> parent_ability = parent_spec->get_ability();
						TypedArray<ASAbility> phases = parent_ability->get_phases();
						int next_phase_idx = parent_spec->get_current_phase_index() + 1;

						if (next_phase_idx > 0 && next_phase_idx < phases.size()) {
							Ref<ASAbility> next_phase = phases[next_phase_idx];
							if (next_phase.is_valid()) {
								parent_spec->set_current_phase_index(next_phase_idx);
								Ref<ASAbilitySpec> next_spec;
								next_spec.instantiate();
								next_spec->init(next_phase, parent_spec->get_level());
								next_spec->set_owner(this);
								next_spec->set_parent_id(ObjectID(parent_id));

								if (next_phase->can_activate_ability(this, next_spec)) {
									// Mark as sub-spec
									parent_spec->add_sub_spec(next_spec);
									next_spec->set_is_active(true);
									next_phase->activate_ability(this, next_spec, nullptr);
									emit_signal("ability_activated", next_spec);

									if (next_phase->get_duration_policy() == ASAbility::POLICY_INSTANT) {
										_end_ability_spec(next_spec, false);
										parent_spec->remove_sub_spec(next_spec);
										// Continue loop to check for another phase
										phase_started = true;
									} else {
										active_abilities.push_back(next_spec);
										_cancel_abilities_invalidated_by_tag_state();
									}
								}
							}
						}
					}
				}
			}
		}
	}
}

void ASComponent::_remove_effect_at_index(int p_idx) {
	Ref<ASEffectSpec> spec = active_effects[p_idx];
	Ref<ASEffect> effect = spec->get_effect();

	_record_effect_event(effect->get_effect_tag(), "Removed", (Node *)spec->get_source_component(), spec->get_stack_count());

	// Remove tags
	TypedArray<StringName> granted = effect->get_granted_tags();
	for (int i = 0; i < granted.size(); i++) {
		remove_tag(granted[i]);
	}

	// Trigger Cues (Tags and Direct)
	{
		// 1. Cue Tags (Registry based)
		StringName effect_tag = effect->get_effect_tag();
		if (effect_tag != StringName()) {
			Ref<ASCue> cue = get_cue_resource(effect_tag);
			if (cue.is_null() && spec->get_source_component()) {
				cue = spec->get_source_component()->get_cue_resource(effect_tag);
			}

			if (cue.is_valid() && cue->get_event_type() == ASCue::ON_REMOVE) {
				Ref<ASCueSpec> cue_spec;
				cue_spec.instantiate();
				cue_spec->init_from_effect(cue, spec->get_source_component(), this, spec, 0.0f);
				_execute_cue_with_spec(effect_tag, cue_spec);
			} else if (cue.is_null()) {
				emit_signal("tag_event_received", effect_tag, Dictionary());
			}
		}

		// 2. Direct Cues (Resource based)
		TypedArray<ASCue> cues = effect->get_cues();
		for (int i = 0; i < cues.size(); i++) {
			Ref<ASCue> cue = cues[i];
			if (cue.is_valid() && cue->get_event_type() == ASCue::ON_REMOVE) {
				Ref<ASCueSpec> cue_spec;
				cue_spec.instantiate();
				cue_spec->init_from_effect(cue, spec->get_source_component(), this, spec, 0.0f);
				cue->execute(cue_spec);
			}
		}
	}

	active_effects.remove_at(p_idx);
	emit_signal("effect_removed", spec);

	// Emit events on remove
	TypedArray<StringName> remove_events = effect->get_events_on_remove();
	for (int i = 0; i < remove_events.size(); i++) {
		dispatch_event(remove_events[i], spec->get_source_component(), spec->get_level());
	}

	// Recalculate if duration/infinite
	if (effect->get_duration_policy() != ASEffect::POLICY_INSTANT) {
		_update_attribute_current_values();
	}
}

void ASComponent::remove_active_effect(Ref<ASEffectSpec> p_spec) {
	ERR_FAIL_COND(p_spec.is_null());
	int idx = active_effects.find(p_spec);
	if (idx != -1) {
		_remove_effect_at_index(idx);
		_update_attribute_current_values();
	}
}

void ASComponent::remove_effect_by_tag(const StringName &p_tag) {
	Vector<Ref<ASEffectSpec>> to_remove;
	for (int i = 0; i < active_effects.size(); i++) {
		Ref<ASEffect> effect = active_effects[i]->get_effect();
		if (effect.is_valid() && effect->get_effect_tag() == p_tag) {
			to_remove.push_back(active_effects[i]);
		}
	}

	for (int i = 0; i < to_remove.size(); i++) {
		remove_active_effect(to_remove[i]);
	}
}

void ASComponent::remove_effect_by_resource(const Ref<ASEffect> &p_effect) {
	ERR_FAIL_COND(p_effect.is_null());
	Vector<Ref<ASEffectSpec>> to_remove;
	for (int i = 0; i < active_effects.size(); i++) {
		if (active_effects[i]->get_effect() == p_effect) {
			to_remove.push_back(active_effects[i]);
		}
	}

	for (int i = 0; i < to_remove.size(); i++) {
		remove_active_effect(to_remove[i]);
	}
}

void ASComponent::clear_effects() {
	for (int i = active_effects.size() - 1; i >= 0; i--) {
		_remove_effect_at_index(i);
	}
	_update_attribute_current_values();
}

bool ASComponent::has_active_effect_by_tag(const StringName &p_tag) const {
	for (int i = 0; i < active_effects.size(); i++) {
		Ref<ASEffect> effect = active_effects[i]->get_effect();
		if (effect.is_valid() && effect->get_effect_tag() == p_tag) {
			return true;
		}
	}
	return false;
}

bool ASComponent::has_active_effect_by_resource(const Ref<ASEffect> &p_effect) const {
	for (int i = 0; i < active_effects.size(); i++) {
		if (active_effects[i]->get_effect() == p_effect) {
			return true;
		}
	}
	return false;
}

void ASComponent::cancel_all_abilities() {
	Vector<Ref<ASAbilitySpec>> active_snapshot = active_abilities;
	for (int i = active_snapshot.size() - 1; i >= 0; i--) {
		_end_ability_spec(active_snapshot[i], true);
	}
}

void ASComponent::apply_container(Ref<ASContainer> p_container, int p_lvl) {
	ERR_FAIL_COND(p_container.is_null());

	// 1. Duplicate container (shallow) to allow local modifications without affecting the resource file
	// but keeping the same effect/ability resource references (blueprints).
	Ref<ASContainer> local_container = p_container->duplicate(false);
	set_container(local_container);
	Ref<ASAttributeSet> attr_set = local_container->get_attribute_set();

	if (attr_set.is_valid()) {
		// Register a unique instance of the AttributeSet
		Ref<ASAttributeSet> local_set = attr_set->duplicate(true);
		local_container->set_attribute_set(local_set);
		add_attribute_set(local_set);

		// Grant abilities defined by the AttributeSet (already unlocked)
		TypedArray<ASAbility> unlocked = local_set->get_unlocked_abilities();
		for (int i = 0; i < unlocked.size(); i++) {
			Ref<ASAbility> ability = unlocked[i];
			if (ability.is_valid()) {
				unlock_ability_by_resource(ability);
			}
		}
	}

	// 2. Apply Effects
	TypedArray<ASEffect> effects = local_container->get_effects();
	for (int i = 0; i < effects.size(); i++) {
		Ref<ASEffect> effect = effects[i];
		if (effect.is_valid()) {
			Ref<ASEffectSpec> spec = make_outgoing_spec(effect, (float)p_lvl);
			apply_effect_spec_to_self(spec);
		}
	}

	// 3. Register Cues
	TypedArray<ASCue> cues = local_container->get_cues();
	for (int i = 0; i < cues.size(); i++) {
		Ref<ASCue> cue = cues[i];
		if (cue.is_valid()) {
			register_cue_resource(cue);
		}
	}

	// Force update of current values after setting base values
	_update_attribute_current_values();
}

// --- Ability Unlocking API (Permanent for the Actor instance) ---

void ASComponent::unlock_ability_by_resource(const Ref<ASAbility> &p_ability) {
	ERR_FAIL_COND(p_ability.is_null());
	if (attribute_sets.size() > 0) {
		Ref<ASAttributeSet> primary_set = attribute_sets[0];
		if (primary_set.is_valid()) {
			TypedArray<ASAbility> unlocked = primary_set->get_unlocked_abilities();
			if (unlocked.find(p_ability) == -1) {
				unlocked.push_back(p_ability);
				primary_set->set_unlocked_abilities(unlocked);
			}
		}
	}

	for (int i = 0; i < unlocked_abilities.size(); i++) {
		if (unlocked_abilities[i]->get_ability() == p_ability) {
			return;
		}
	}

	Ref<ASAbilitySpec> spec;
	spec.instantiate();
	spec->init(p_ability);
	spec->set_owner(this);
	unlocked_abilities.push_back(spec);

	// Recursively unlock sub-abilities and phases
	TypedArray<ASAbility> subs = p_ability->get_sub_abilities();
	for (int i = 0; i < subs.size(); i++) {
		Ref<ASAbility> sub = subs[i];
		if (sub.is_valid()) {
			unlock_ability_by_resource(sub);
		}
	}

	TypedArray<ASAbility> phases = p_ability->get_phases();
	for (int i = 0; i < phases.size(); i++) {
		Ref<ASAbility> phase = phases[i];
		if (phase.is_valid()) {
			unlock_ability_by_resource(phase);
		}
	}
}

void ASComponent::unlock_ability_by_tag(const StringName &p_tag) {
	if (container.is_valid()) {
		TypedArray<ASAbility> catalog = container->get_abilities();
		for (int i = 0; i < catalog.size(); i++) {
			Ref<ASAbility> ability = catalog[i];
			if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
				unlock_ability_by_resource(ability);
				return;
			}
		}
	}
	ERR_PRINT(vformat("ASComponent: unlock_ability_by_tag failed - '%s' not found in catalog.", p_tag));
}

void ASComponent::lock_ability_by_resource(const Ref<ASAbility> &p_ability) {
	ERR_FAIL_COND(p_ability.is_null());
	if (attribute_sets.size() > 0) {
		Ref<ASAttributeSet> primary_set = attribute_sets[0];
		if (primary_set.is_valid()) {
			TypedArray<ASAbility> unlocked = primary_set->get_unlocked_abilities();
			int idx = unlocked.find(p_ability);
			if (idx != -1) {
				unlocked.remove_at(idx);
				primary_set->set_unlocked_abilities(unlocked);
			}
		}
	}

	for (int i = 0; i < unlocked_abilities.size(); i++) {
		if (unlocked_abilities[i]->get_ability() == p_ability) {
			unlocked_abilities.remove_at(i);
			break;
		}
	}
	cancel_ability_by_resource(p_ability);
}

void ASComponent::lock_ability_by_tag(const StringName &p_tag) {
	if (attribute_sets.size() > 0) {
		Ref<ASAttributeSet> primary_set = attribute_sets[0];
		if (primary_set.is_valid()) {
			TypedArray<ASAbility> unlocked = primary_set->get_unlocked_abilities();
			for (int i = 0; i < unlocked.size(); i++) {
				Ref<ASAbility> ability = unlocked[i];
				if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
					unlocked.remove_at(i);
					primary_set->set_unlocked_abilities(unlocked);
					break;
				}
			}
		}
	}

	for (int i = 0; i < unlocked_abilities.size(); i++) {
		if (unlocked_abilities[i]->get_ability()->get_ability_tag() == p_tag) {
			unlocked_abilities.remove_at(i);
			break;
		}
	}
	cancel_ability_by_tag(p_tag);
}

bool ASComponent::is_ability_unlocked(const StringName &p_tag) const {
	for (int i = 0; i < unlocked_abilities.size(); i++) {
		if (unlocked_abilities[i]->get_ability()->get_ability_tag() == p_tag) {
			return true;
		}
	}
	return false;
}

// --- Ability Activation API (By Tag) ---

bool ASComponent::is_ability_active(const StringName &p_tag) const {
	for (int i = 0; i < active_abilities.size(); i++) {
		if (active_abilities[i]->get_ability()->get_ability_tag() == p_tag) {
			return true;
		}
	}
	return false;
}

bool ASComponent::can_activate_ability_by_tag(const StringName &p_tag) {
	if (!is_ability_unlocked(p_tag)) {
		return false;
	}

	if (container.is_valid()) {
		TypedArray<ASAbility> catalog = container->get_abilities();
		for (int i = 0; i < catalog.size(); i++) {
			Ref<ASAbility> ability = catalog[i];
			if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
				Ref<ASAbilitySpec> temp_spec;
				temp_spec.instantiate();
				temp_spec->init(ability);
				temp_spec->set_owner(this);
				return ability->can_activate_ability(this, temp_spec);
			}
		}
	}
	return false;
}

bool ASComponent::try_activate_ability_by_tag(const StringName &p_tag, Object *p_target_node) {
	if (is_ability_active(p_tag)) {
		return false;
	}

	bool authority = !is_inside_tree() || is_multiplayer_authority();
	if (!authority) {
		_is_predicting = true;
	}

	bool success = false;
	if (container.is_valid()) {
		TypedArray<ASAbility> catalog = container->get_abilities();
		for (int i = 0; i < catalog.size(); i++) {
			Ref<ASAbility> ability = catalog[i];
			if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
				if (is_ability_unlocked(p_tag)) {
					Ref<ASAbilitySpec> spec;
					spec.instantiate();
					spec->init(ability);
					spec->set_owner(this);

					if (ability->can_activate_ability(this, spec)) {
						// Cancel abilities by tag as requested by the activating ability
						TypedArray<StringName> cancel_tags = ability->get_activation_cancel_tags();
						for (int j = 0; j < cancel_tags.size(); j++) {
							cancel_ability_by_tag(cancel_tags[j]);
						}

						spec->set_is_active(true);
						ability->activate_ability(this, spec, p_target_node);
						emit_signal("ability_activated", spec);
						_record_ability_event(ability->get_ability_tag(), "Started", Object::cast_to<Node>(p_target_node), spec->get_level());

						TypedArray<StringName> activate_events = ability->get_events_on_activate();
						for (int j = 0; j < activate_events.size(); j++) {
							dispatch_event(activate_events[j]);
						}

						if (ability->get_duration_policy() != ASAbility::POLICY_INSTANT) {
							active_abilities.push_back(spec);
							_cancel_abilities_invalidated_by_tag_state();
						} else {
							_end_ability_spec(spec, false);
						}

						success = true;
						break;
					}
				}
			}
		}
	}

	if (!authority) {
		_is_predicting = false;
	}

	if (!success) {
		emit_signal("ability_failed", p_tag, "Ability locked or not in catalog");
	}
	return success;
}

void ASComponent::cancel_ability_by_tag(const StringName &p_tag) {
	Vector<Ref<ASAbilitySpec>> active_snapshot = active_abilities;
	for (int i = active_snapshot.size() - 1; i >= 0; i--) {
		Ref<ASAbilitySpec> spec = active_snapshot[i];
		Ref<ASAbility> ability = spec.is_valid() ? spec->get_ability() : Ref<ASAbility>();
		if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
			_end_ability_spec(spec, true);
		}
	}
}

// --- Ability Activation API (By Resource) ---

bool ASComponent::can_activate_ability_by_resource(const Ref<ASAbility> &p_ability) {
	ERR_FAIL_COND_V(p_ability.is_null(), false);
	if (!is_ability_unlocked(p_ability->get_ability_tag())) {
		return false;
	}
	Ref<ASAbilitySpec> temp_spec;
	temp_spec.instantiate();
	temp_spec->init(p_ability);
	temp_spec->set_owner(this);
	return p_ability->can_activate_ability(this, temp_spec);
}

bool ASComponent::try_activate_ability_by_resource(const Ref<ASAbility> &p_ability, Object *p_target_node, int p_parent_id) {
	ERR_FAIL_COND_V(p_ability.is_null(), false);

	bool authority = !is_inside_tree() || is_multiplayer_authority();
	if (!authority) {
		_is_predicting = true;
	}

	bool success = false;
	if (is_ability_unlocked(p_ability->get_ability_tag())) {
		Ref<ASAbilitySpec> spec;
		// Find the actual spec in unlocked_abilities
		for (int i = 0; i < unlocked_abilities.size(); i++) {
			if (unlocked_abilities[i]->get_ability() == p_ability) {
				spec = unlocked_abilities[i];
				break;
			}
		}

		if (spec.is_null() || spec->get_is_active()) {
			if (!authority) {
				_is_predicting = false;
			}
			return false;
		}

		if (can_activate_ability_by_resource(p_ability)) {
			// Cancel abilities by tag as requested by the activating ability
			TypedArray<StringName> cancel_tags = p_ability->get_activation_cancel_tags();
			for (int j = 0; j < cancel_tags.size(); j++) {
				cancel_ability_by_tag(cancel_tags[j]);
			}

			spec->set_is_active(true);
			spec->set_parent_id(ObjectID((uint64_t)p_parent_id));

			if (p_parent_id != 0) {
				Object *p_obj = ObjectDB::get_instance(ObjectID((uint64_t)p_parent_id));
				ASAbilitySpec *p_spec = Object::cast_to<ASAbilitySpec>(p_obj);
				if (p_spec) {
					p_spec->add_sub_spec(spec);
				}
			}

			// Phases support: start the first phase if any
			TypedArray<ASAbility> phases = p_ability->get_phases();
			if (!phases.is_empty()) {
				Ref<ASAbility> first_phase = phases[0];
				if (first_phase.is_valid()) {
					spec->set_current_phase_index(0);
					Ref<ASAbilitySpec> phase_spec;
					phase_spec.instantiate();
					phase_spec->init(first_phase, spec->get_level());
					phase_spec->set_owner(this);
					phase_spec->set_parent_id(ObjectID(spec->get_instance_id()));
					spec->add_sub_spec(phase_spec);

					if (first_phase->can_activate_ability(this, phase_spec)) {
						phase_spec->set_is_active(true);
						first_phase->activate_ability(this, phase_spec, p_target_node);
						emit_signal("ability_activated", phase_spec);

						if (first_phase->get_duration_policy() != ASAbility::POLICY_INSTANT) {
							active_abilities.push_back(phase_spec);
							_cancel_abilities_invalidated_by_tag_state();
						} else {
							_end_ability_spec(phase_spec, false);
							spec->remove_sub_spec(phase_spec);
						}
					}
				}
			}

			p_ability->activate_ability(this, spec, p_target_node);
			emit_signal("ability_activated", spec);
			_record_ability_event(p_ability->get_ability_tag(), "Started", Object::cast_to<Node>(p_target_node), spec->get_level());
			TypedArray<StringName> activate_events = p_ability->get_events_on_activate();
			for (int j = 0; j < activate_events.size(); j++) {
				dispatch_event(activate_events[j]);
			}

			if (p_ability->get_duration_policy() != ASAbility::POLICY_INSTANT) {
				active_abilities.push_back(spec);
				_cancel_abilities_invalidated_by_tag_state();
			} else {
				_end_ability_spec(spec, false);
			}

			// Handle Auto-activate sub-abilities
			TypedArray<StringName> auto_subs = p_ability->get_sub_abilities_auto_activate();
			TypedArray<ASAbility> sub_list = p_ability->get_sub_abilities();
			for (int i = 0; i < auto_subs.size(); i++) {
				StringName target_tag = auto_subs[i];
				for (int j = 0; j < sub_list.size(); j++) {
					Ref<ASAbility> sub = sub_list[j];
					if (sub.is_valid() && sub->get_ability_tag() == target_tag) {
						try_activate_ability_by_resource(sub, p_target_node, (int)(uint64_t)spec->get_instance_id());
						break;
					}
				}
			}

			success = true;
		}
	}

	if (!authority) {
		_is_predicting = false;
	}
	return success;
}

void ASComponent::cancel_ability_by_resource(const Ref<ASAbility> &p_ability) {
	ERR_FAIL_COND(p_ability.is_null());
	Vector<Ref<ASAbilitySpec>> active_snapshot = active_abilities;
	for (int i = active_snapshot.size() - 1; i >= 0; i--) {
		Ref<ASAbilitySpec> spec = active_snapshot[i];
		if (spec.is_valid() && spec->get_ability() == p_ability) {
			_end_ability_spec(spec, true);
		}
	}
}

// --- Effect Activation API ---

bool ASComponent::can_activate_effect_by_resource(const Ref<ASEffect> &p_effect) {
	ERR_FAIL_COND_V(p_effect.is_null(), false);

	if (owned_tags.is_null()) {
		owned_tags.instantiate();
	}

	if (!owned_tags->has_all_tags(p_effect->get_activation_required_all_tags())) {
		emit_signal("effect_failed", p_effect->get_effect_tag(), "Required tags missing");
		return false;
	}

	if (!p_effect->get_activation_required_any_tags().is_empty() &&
			!owned_tags->has_any_tags(p_effect->get_activation_required_any_tags())) {
		emit_signal("effect_failed", p_effect->get_effect_tag(), "Required any tags missing");
		return false;
	}

	if (owned_tags->has_any_tags(p_effect->get_activation_blocked_any_tags())) {
		emit_signal("effect_failed", p_effect->get_effect_tag(), "Blocked by tags");
		return false;
	}

	if (!p_effect->get_activation_blocked_all_tags().is_empty() &&
			owned_tags->has_all_tags(p_effect->get_activation_blocked_all_tags())) {
		emit_signal("effect_failed", p_effect->get_effect_tag(), "Blocked by all tags");
		return false;
	}

	for (int i = 0; i < p_effect->get_requirement_count(); i++) {
		StringName attr = p_effect->get_requirement_attribute(i);
		float amount = p_effect->get_requirement_amount(i);
		if (get_attribute_value_by_tag(attr) < amount) {
			emit_signal("effect_failed", p_effect->get_effect_tag(), "Attribute requirement not met");
			return false;
		}
	}

	return true;
}

bool ASComponent::can_activate_effect_by_tag(const StringName &p_tag) {
	if (container.is_valid()) {
		TypedArray<ASEffect> effects = container->get_effects();
		for (int i = 0; i < effects.size(); i++) {
			Ref<ASEffect> effect = effects[i];
			if (effect.is_valid() && effect->get_effect_tag() == p_tag) {
				return can_activate_effect_by_resource(effect);
			}
		}
	}
	emit_signal("effect_failed", p_tag, "Effect tag not found in container catalog");
	return false;
}

bool ASComponent::try_activate_effect_by_resource(const Ref<ASEffect> &p_effect, float p_lvl, Object *p_target_node) {
	if (can_activate_effect_by_resource(p_effect)) {
		apply_effect_by_resource(p_effect, p_lvl, p_target_node);
		return true;
	}
	return false;
}

bool ASComponent::try_activate_effect_by_tag(const StringName &p_tag, float p_lvl, Object *p_target_node) {
	if (can_activate_effect_by_tag(p_tag)) {
		apply_effect_by_tag(p_tag, p_lvl, p_target_node);
		return true;
	}
	return false;
}

void ASComponent::cancel_effect_by_tag(const StringName &p_tag) {
	remove_effect_by_tag(p_tag);
}

void ASComponent::cancel_effect_by_resource(const Ref<ASEffect> &p_effect) {
	remove_effect_by_resource(p_effect);
}

// --- Effect Execution API (Low level) ---

void ASComponent::apply_effect_by_tag(const StringName &p_tag, float p_lvl, Object *p_target_node) {
	Ref<ASEffect> effect = find_effect_by_tag(p_tag);
	if (effect.is_valid()) {
		apply_effect_by_resource(effect, p_lvl, p_target_node);
	} else {
		ERR_PRINT(vformat("ASComponent: apply_effect_by_tag failed - Effect tag '%s' not found in container or unlocked abilities.", p_tag));
	}
}

void ASComponent::apply_effect_by_resource(const Ref<ASEffect> &p_effect, float p_lvl, Object *p_target_node) {
	Ref<ASEffectSpec> spec = make_outgoing_spec(p_effect, p_lvl, p_target_node);
	apply_effect_spec_to_self(spec);
}

void ASComponent::apply_package(const Ref<ASPackage> &p_package, float p_lvl, ASComponent *p_source_component) {
	ERR_FAIL_COND(p_package.is_null());

	// 1. Deliver effect resources
	TypedArray<ASEffect> effects = p_package->get_effects();
	for (int i = 0; i < effects.size(); i++) {
		Ref<ASEffect> effect = effects[i];
		if (effect.is_valid()) {
			Ref<ASEffectSpec> spec;
			if (p_source_component) {
				spec = p_source_component->make_outgoing_spec(effect, p_lvl);
			} else {
				spec.instantiate();
				spec->init(effect, p_lvl);
			}
			apply_effect_spec_to_self(spec);
		}
	}

	// 2. Deliver effect tags
	TypedArray<StringName> effect_tags = p_package->get_effect_tags();
	for (int i = 0; i < effect_tags.size(); i++) {
		StringName tag = effect_tags[i];
		if (p_source_component) {
			Ref<ASContainer> src_container = p_source_component->get_container();
			if (src_container.is_valid()) {
				TypedArray<ASEffect> source_effects = src_container->get_effects();
				for (int j = 0; j < source_effects.size(); j++) {
					Ref<ASEffect> e = source_effects[j];
					if (e.is_valid() && e->get_effect_tag() == tag) {
						Ref<ASEffectSpec> spec = p_source_component->make_outgoing_spec(e, p_lvl);
						apply_effect_spec_to_self(spec);
						break;
					}
				}
			}
		} else {
			apply_effect_by_tag(tag, p_lvl);
		}
	}

	// 3. Deliver cue resources
	TypedArray<ASCue> cues = p_package->get_cues();
	for (int i = 0; i < cues.size(); i++) {
		Ref<ASCue> cue = cues[i];
		if (cue.is_valid()) {
			Dictionary cue_data;
			cue_data["level"] = p_lvl;
			try_activate_cue_by_resource(cue, cue_data, nullptr);
		}
	}

	// 4. Deliver cue tags
	TypedArray<StringName> cue_tags = p_package->get_cue_tags();
	for (int i = 0; i < cue_tags.size(); i++) {
		StringName tag = cue_tags[i];
		Dictionary cue_tag_data;
		cue_tag_data["level"] = p_lvl;
		try_activate_cue_by_tag(tag, cue_tag_data, nullptr);
	}

	// 5. Deliver events
	TypedArray<StringName> deliver_events = p_package->get_events_on_deliver();
	for (int i = 0; i < deliver_events.size(); i++) {
		dispatch_event(deliver_events[i], p_source_component, p_lvl);
	}
}

Ref<ASEffect> ASComponent::find_effect_by_tag(const StringName &p_tag) const {
	if (container.is_valid()) {
		TypedArray<ASEffect> catalog = container->get_effects();
		for (int i = 0; i < catalog.size(); i++) {
			Ref<ASEffect> e = catalog[i];
			if (e.is_valid() && e->get_effect_tag() == p_tag) {
				return e;
			}
		}
	}

	for (int i = 0; i < unlocked_abilities.size(); i++) {
		if (unlocked_abilities[i].is_null()) {
			continue;
		}
		Ref<ASAbility> ability = unlocked_abilities[i]->get_ability();
		if (ability.is_valid()) {
			TypedArray<ASEffect> ability_effects = ability->get_effects();
			for (int k = 0; k < ability_effects.size(); k++) {
				Ref<ASEffect> e = ability_effects[k];
				if (e.is_valid() && e->get_effect_tag() == p_tag) {
					return e;
				}
			}
		}
	}
	return Ref<ASEffect>();
}

Ref<ASEffectSpec> ASComponent::make_outgoing_spec(Ref<ASEffect> p_effect, float p_lvl, Object *p_target_node) {
	ERR_FAIL_COND_V(p_effect.is_null(), Ref<ASEffectSpec>());

	// Validation: Outgoing effects must be part of the archetype contract.
	if (container.is_valid()) {
		if (!container->has_effect(p_effect)) {
			bool found = false;
			for (int i = 0; i < unlocked_abilities.size(); i++) {
				Ref<ASAbility> ability = unlocked_abilities[i]->get_ability();
				if (ability.is_valid()) {
					TypedArray<ASEffect> ability_effects = ability->get_effects();
					for (int k = 0; k < ability_effects.size(); k++) {
						if (ability_effects[k] == p_effect) {
							found = true;
							break;
						}
					}
					if (found) {
						break;
					}

					TypedArray<Dictionary> costs = ability->get_costs();
					for (int j = 0; j < costs.size(); j++) {
						Dictionary cost = costs[j];
						if (cost.has("effect")) {
							Ref<ASEffect> cost_effect = cost["effect"];
							if (cost_effect == p_effect) {
								found = true;
								break;
							}
						}
					}
					if (found) {
						break;
					}
				}
			}

			if (!found) {
				String path = p_effect->get_path();
				if (path.is_empty()) {
					path = p_effect->get_class();
				}
				ERR_PRINT(vformat("ASComponent Error: Effect '%s' is NOT registered in the source's AbilityContainer.", path));
			}
		}
	}

	Ref<ASEffectSpec> spec;
	spec.instantiate();
	spec->init(p_effect, p_lvl);
	spec->set_source_component(this);
	spec->set_target_node(p_target_node);
	return spec;
}

void ASComponent::apply_effect_spec_to_target(Ref<ASEffectSpec> p_spec, ASComponent *p_target) {
	ERR_FAIL_COND(p_spec.is_null());
	ERR_FAIL_COND(p_target == nullptr);
	p_target->apply_effect_spec_to_self(p_spec);
}

void ASComponent::apply_effect_spec_to_self(Ref<ASEffectSpec> p_spec) {
	ERR_FAIL_COND(p_spec.is_null());
	Ref<ASEffect> effect = p_spec->get_effect();
	ERR_FAIL_COND(effect.is_null());

	p_spec->set_target_component(this);
	_record_effect_event(effect->get_effect_tag(), "Applied", (Node *)p_spec->get_source_component(), p_spec->get_stack_count());

	if (owned_tags.is_null()) {
		owned_tags.instantiate();
	}

	// --- Target Validation ---
	if (!owned_tags->has_all_tags(effect->get_activation_required_all_tags())) {
		emit_signal("effect_failed", effect->get_effect_tag(), "Target missing required tags");
		return;
	}

	if (!effect->get_activation_required_any_tags().is_empty() &&
			!owned_tags->has_any_tags(effect->get_activation_required_any_tags())) {
		emit_signal("effect_failed", effect->get_effect_tag(), "Target missing required any tags");
		return;
	}

	if (owned_tags->has_any_tags(effect->get_activation_blocked_any_tags())) {
		emit_signal("effect_failed", effect->get_effect_tag(), "Target has blocking tags");
		return;
	}

	if (!effect->get_activation_blocked_all_tags().is_empty() &&
			owned_tags->has_all_tags(effect->get_activation_blocked_all_tags())) {
		emit_signal("effect_failed", effect->get_effect_tag(), "Target blocked by all tags");
		return;
	}
	// -------------------------

	if (effect->get_duration_policy() == ASEffect::POLICY_DURATION) {
		float duration = calculate_effect_duration(p_spec);
		p_spec->set_duration_remaining(duration);
		p_spec->set_total_duration(duration);
	}

	if (effect->get_duration_policy() == ASEffect::POLICY_INSTANT) {
		for (int i = 0; i < effect->get_modifier_count(); i++) {
			StringName attr = effect->get_modifier_attribute(i);
			ASEffect::ModifierOp op = effect->get_modifier_operation(i);
			float mag = calculate_modifier_magnitude(p_spec, i);
			float current = get_attribute_value_by_tag(attr);
			float next = current;
			switch (op) {
				case ASEffect::OP_ADD:
					next += mag;
					break;
				case ASEffect::OP_MULTIPLY:
					next *= mag;
					break;
				case ASEffect::OP_DIVIDE:
					if (mag != 0) {
						next /= mag;
					}
					break;
				case ASEffect::OP_OVERRIDE:
					next = mag;
					break;
			}
			set_attribute_base_value_by_tag(attr, next);
		}
		_update_attribute_current_values();
	} else {
		ASEffect::StackingPolicy stacking = effect->get_stacking_policy();
		if (stacking != ASEffect::STACK_NEW_INSTANCE) {
			for (int i = 0; i < active_effects.size(); i++) {
				if (active_effects[i]->get_effect() == effect) {
					Ref<ASEffectSpec> existing = active_effects[i];
					switch (stacking) {
						case ASEffect::STACK_OVERRIDE:
							existing->set_duration_remaining(p_spec->get_total_duration());
							if (effect->get_period() > 0.0f) {
								existing->set_period_timer(effect->get_period());
							}
							break;
						case ASEffect::STACK_INTENSITY:
							existing->set_stack_count(existing->get_stack_count() + 1);
							break;
						case ASEffect::STACK_DURATION:
							existing->set_duration_remaining(existing->get_duration_remaining() + p_spec->get_total_duration());
							break;
						default:
							break;
					}
					_update_attribute_current_values();
					goto finish_cues;
				}
			}
		}

		active_effects.push_back(p_spec);
		if (effect->get_period() > 0.0f) {
			p_spec->set_period_timer(effect->get_period());

			if (effect->get_execute_periodic_tick_on_application()) {
				// Execute first tick immediately
				for (int j = 0; j < effect->get_modifier_count(); j++) {
					StringName attr = effect->get_modifier_attribute(j);
					ASEffect::ModifierOp op = effect->get_modifier_operation(j);
					float mag = calculate_modifier_magnitude(p_spec, j);
					float current_base = get_attribute_base_value_by_tag(attr);
					float next_base = current_base;
					switch (op) {
						case ASEffect::OP_ADD:
							next_base += mag;
							break;
						case ASEffect::OP_MULTIPLY:
							next_base *= mag;
							break;
						case ASEffect::OP_DIVIDE:
							if (mag != 0) {
								next_base /= mag;
							}
							break;
						case ASEffect::OP_OVERRIDE:
							next_base = mag;
							break;
					}
					// Use set_attribute_base_value_by_tag which handles _update_attribute_current_values
					set_attribute_base_value_by_tag(attr, next_base);
				}
			}
		}
		TypedArray<StringName> granted = effect->get_granted_tags();
		for (int i = 0; i < granted.size(); i++) {
			add_tag(granted[i]);
		}
		_update_attribute_current_values();
	}

finish_cues: {
	float rep_mag = 0.0f;
	for (int j = 0; j < effect->get_modifier_count(); j++) {
		rep_mag += calculate_modifier_magnitude(p_spec, j);
	}

	StringName effect_tag = effect->get_effect_tag();
	if (effect_tag != StringName()) {
		Ref<ASCue> cue = get_cue_resource(effect_tag);
		if (cue.is_null() && p_spec->get_source_component()) {
			cue = p_spec->get_source_component()->get_cue_resource(effect_tag);
		}
		if (cue.is_valid() && cue->get_event_type() != ASCue::ON_REMOVE) {
			Ref<ASCueSpec> cue_spec;
			cue_spec.instantiate();
			cue_spec->init_from_effect(cue, p_spec->get_source_component(), this, p_spec, rep_mag);
			_execute_cue_with_spec(effect_tag, cue_spec);
		} else if (cue.is_null()) {
			emit_signal("tag_event_received", effect_tag, Dictionary());
		}
	}

	TypedArray<ASCue> cues = effect->get_cues();
	for (int i = 0; i < cues.size(); i++) {
		Ref<ASCue> cue = cues[i];
		if (cue.is_valid() && cue->get_event_type() != ASCue::ON_REMOVE) {
			Ref<ASCueSpec> cue_spec;
			cue_spec.instantiate();
			cue_spec->init_from_effect(cue, p_spec->get_source_component(), this, p_spec, rep_mag);
			cue->execute(cue_spec);
		}
	}
}
	emit_signal("effect_applied", p_spec);

	// Emit events on apply
	TypedArray<StringName> apply_events = effect->get_events_on_apply();
	for (int i = 0; i < apply_events.size(); i++) {
		dispatch_event(apply_events[i], p_spec->get_source_component(), p_spec->get_level());
	}
}

// --- Cue Activation API ---

bool ASComponent::can_activate_cue_by_resource(const Ref<ASCue> &p_cue) {
	ERR_FAIL_COND_V(p_cue.is_null(), false);
	if (!owned_tags->has_all_tags(p_cue->get_activation_required_all_tags())) {
		emit_signal("cue_failed", p_cue->get_cue_tag(), "Required tags missing");
		return false;
	}

	if (!p_cue->get_activation_required_any_tags().is_empty() &&
			!owned_tags->has_any_tags(p_cue->get_activation_required_any_tags())) {
		emit_signal("cue_failed", p_cue->get_cue_tag(), "Required any tags missing");
		return false;
	}

	if (owned_tags->has_any_tags(p_cue->get_activation_blocked_any_tags())) {
		emit_signal("cue_failed", p_cue->get_cue_tag(), "Blocked by tags");
		return false;
	}

	if (!p_cue->get_activation_blocked_all_tags().is_empty() &&
			owned_tags->has_all_tags(p_cue->get_activation_blocked_all_tags())) {
		emit_signal("cue_failed", p_cue->get_cue_tag(), "Blocked by all tags");
		return false;
	}

	return true;
}

bool ASComponent::can_activate_cue_by_tag(const StringName &p_tag) {
	Ref<ASCue> cue = get_cue_resource(p_tag);
	if (cue.is_valid()) {
		return can_activate_cue_by_resource(cue);
	}
	emit_signal("cue_failed", p_tag, "Cue tag not found in registered cues");
	return false;
}

bool ASComponent::try_activate_cue_by_resource(const Ref<ASCue> &p_cue, const Dictionary &p_data, Object *p_target_node) {
	if (can_activate_cue_by_resource(p_cue)) {
		Ref<ASCueSpec> spec;
		spec.instantiate();
		spec->init_manual(p_cue, this, p_data);
		spec->set_target_node(p_target_node);
		_execute_cue_with_spec(p_cue->get_cue_tag(), spec);
		return true;
	}
	return false;
}

bool ASComponent::try_activate_cue_by_tag(const StringName &p_tag, const Dictionary &p_data, Object *p_target_node) {
	if (can_activate_cue_by_tag(p_tag)) {
		Ref<ASCue> cue = get_cue_resource(p_tag);
		return try_activate_cue_by_resource(cue, p_data, p_target_node);
	}
	return false;
}

void ASComponent::cancel_cue_by_tag(const StringName &p_tag) {
	Ref<ASCue> cue = get_cue_resource(p_tag);
	if (cue.is_valid()) {
		cancel_cue_by_resource(cue);
	}
}

void ASComponent::cancel_cue_by_resource(const Ref<ASCue> &p_cue) {
	ERR_FAIL_COND(p_cue.is_null());
	Vector<Ref<ASCueSpec>> active_snapshot = active_cues;
	for (int i = active_snapshot.size() - 1; i >= 0; i--) {
		Ref<ASCueSpec> spec = active_snapshot[i];
		if (spec.is_valid() && spec->get_cue() == p_cue) {
			spec->set_event_type_override(ASCue::ON_REMOVE);
			_execute_cue_with_spec(p_cue->get_cue_tag(), spec);
		}
	}
}

void ASComponent::_execute_cue_with_spec(const StringName &p_tag, Ref<ASCueSpec> p_spec) {
	if (p_spec.is_null()) {
		return;
	}
	emit_signal("tag_event_received", p_tag, p_spec->get_extra_data());
	Ref<ASCue> cue = p_spec->get_cue();
	if (cue.is_valid()) {
		int event_type = p_spec->get_event_type();
		if (event_type == ASCue::ON_ACTIVE) {
			if (active_cues.find(p_spec) == -1) {
				active_cues.push_back(p_spec);
			}
			_record_cue_event(p_tag, "Played", (Node *)p_spec->get_source_asc());
		} else if (event_type == ASCue::ON_REMOVE) {
			int active_index = active_cues.find(p_spec);
			if (active_index != -1) {
				active_cues.remove_at(active_index);
			}
			_record_cue_event(p_tag, "Removed", (Node *)p_spec->get_source_asc());
		}
		cue->execute(p_spec);
	}
}

void ASComponent::register_cue_resource(Ref<ASCue> p_cue) {
	ERR_FAIL_COND(p_cue.is_null());
	StringName tag = p_cue->get_cue_tag();
	if (tag != StringName()) {
		for (int i = 0; i < registered_cues.size(); i++) {
			if (registered_cues[i]->get_cue_tag() == tag) {
				registered_cues.write[i] = p_cue;
				return;
			}
		}
		registered_cues.push_back(p_cue);
	}
}

void ASComponent::unregister_cue_resource(const StringName &p_tag) {
	for (int i = 0; i < registered_cues.size(); i++) {
		if (registered_cues[i]->get_cue_tag() == p_tag) {
			registered_cues.remove_at(i);
			return;
		}
	}
}

Ref<ASCue> ASComponent::get_cue_resource(const StringName &p_tag) const {
	for (int i = 0; i < registered_cues.size(); i++) {
		if (registered_cues[i]->get_cue_tag() == p_tag) {
			return registered_cues[i];
		}
	}
	return Ref<ASCue>();
}

// --- Attribute API ---

float ASComponent::get_attribute_value_by_tag(const StringName &p_tag) const {
	for (int i = 0; i < attribute_sets.size(); i++) {
		if (attribute_sets[i].is_valid() && attribute_sets[i]->has_attribute(p_tag)) {
			return attribute_sets[i]->get_attribute_current_value(p_tag);
		}
	}
	return 0.0f;
}

float ASComponent::get_attribute_base_value_by_tag(const StringName &p_tag) const {
	for (int i = 0; i < attribute_sets.size(); i++) {
		if (attribute_sets[i].is_valid() && attribute_sets[i]->has_attribute(p_tag)) {
			return attribute_sets[i]->get_attribute_base_value(p_tag);
		}
	}
	return 0.0f;
}

float ASComponent::get_attribute_value_by_resource(const Ref<ASAttribute> &p_attribute) const {
	ERR_FAIL_COND_V(p_attribute.is_null(), 0.0f);
	return get_attribute_value_by_tag(p_attribute->get_attribute_name());
}

float ASComponent::get_attribute_base_value_by_resource(const Ref<ASAttribute> &p_attribute) const {
	ERR_FAIL_COND_V(p_attribute.is_null(), 0.0f);
	return get_attribute_base_value_by_tag(p_attribute->get_attribute_name());
}

void ASComponent::set_attribute_base_value_by_resource(const Ref<ASAttribute> &p_attribute, float p_value) {
	ERR_FAIL_COND(p_attribute.is_null());
	set_attribute_base_value_by_tag(p_attribute->get_attribute_name(), p_value);
}

bool ASComponent::has_attribute_by_tag(const StringName &p_tag) const {
	for (int i = 0; i < attribute_sets.size(); i++) {
		if (attribute_sets[i]->has_attribute(p_tag)) {
			return true;
		}
	}
	return false;
}

bool ASComponent::has_attribute_by_resource(const Ref<ASAttribute> &p_attribute) const {
	ERR_FAIL_COND_V(p_attribute.is_null(), false);
	return has_attribute_by_tag(p_attribute->get_attribute_name());
}

void ASComponent::_handle_ability_triggers(const StringName &p_tag, ASAbility::TriggerType p_type) {
	// Re-entrancy and Rollback guard
	if (_handling_triggers || _is_rolling_back) {
		return;
	}
	_handling_triggers = true;

	for (int i = 0; i < unlocked_abilities.size(); i++) {
		if (unlocked_abilities[i].is_null()) {
			continue;
		}
		Ref<ASAbility> ability = unlocked_abilities[i]->get_ability();
		if (ability.is_null()) {
			continue;
		}

		TypedArray<Dictionary> trigger_list = ability->get_triggers();
		for (int j = 0; j < trigger_list.size(); j++) {
			Dictionary d = trigger_list[j];
			if (d.has("tag") && (StringName)d["tag"] == p_tag && d.has("type") && (int)d["type"] == (int)p_type) {
				try_activate_ability_by_resource(ability);
				break;
			}
		}
	}

	// Handle Events as triggers
	if (p_type == ASAbility::TRIGGER_ON_EVENT) {
		// This is handled in dispatch_event itself to be more efficient
	}

	_handling_triggers = false;
}

// --- Logic & Calculations ---

float ASComponent::calculate_modifier_magnitude(const Ref<ASEffectSpec> &p_spec, int p_modifier_idx) const {
	ERR_FAIL_COND_V(p_spec.is_null(), 0.0f);
	Ref<ASEffect> effect = p_spec->get_effect();
	ERR_FAIL_COND_V(effect.is_null(), 0.0f);
	if (effect->is_modifier_custom(p_modifier_idx)) {
		float result = 0.0f;
		if (const_cast<ASComponent *>(this)->GDVIRTUAL_CALL(_on_calculate_custom_magnitude, p_spec, p_modifier_idx, result)) {
			return result;
		}
	}
	return effect->get_modifier_magnitude(p_modifier_idx) * p_spec->get_level();
}

float ASComponent::calculate_effect_duration(const Ref<ASEffectSpec> &p_spec) const {
	ERR_FAIL_COND_V(p_spec.is_null(), 0.0f);
	Ref<ASEffect> effect = p_spec->get_effect();
	ERR_FAIL_COND_V(effect.is_null(), 0.0f);
	if (effect->get_use_custom_duration()) {
		float result = 0.0f;
		if (const_cast<ASComponent *>(this)->GDVIRTUAL_CALL(_on_calculate_custom_magnitude, p_spec, -1, result)) {
			return result;
		}
	}
	return effect->get_duration_magnitude();
}

void ASComponent::add_attribute_set(Ref<ASAttributeSet> p_set) {
	ERR_FAIL_COND(p_set.is_null());
	attribute_sets.push_back(p_set);
	if (!p_set->is_connected("attribute_changed", callable_mp(this, &ASComponent::_on_attribute_set_attribute_changed))) {
		p_set->connect("attribute_changed", callable_mp(this, &ASComponent::_on_attribute_set_attribute_changed));
	}
}

TypedArray<ASAttributeSet> ASComponent::get_attribute_sets() const {
	TypedArray<ASAttributeSet> res;
	for (int i = 0; i < attribute_sets.size(); i++) {
		res.push_back(attribute_sets[i]);
	}
	return res;
}

void ASComponent::_on_attribute_set_attribute_changed(const StringName &p_name, float p_old_val, float p_new_val) {
	if (_is_rolling_back) {
		return;
	}
	emit_signal("attribute_changed", p_name, p_old_val, p_new_val);
}

void ASComponent::_update_attribute_current_values() {
	if (_updating_attributes) {
		return;
	}
	_updating_attributes = true;

	for (int k = 0; k < attribute_sets.size(); k++) {
		attribute_sets[k]->reset_current_values();
	}

	// Safe copy to prevent issues if calculate_modifier_magnitude triggers re-entrant changes
	Vector<Ref<ASEffectSpec>> effects_to_process = active_effects;

	const ASEffect::ModifierOp OP_ORDER[] = { ASEffect::OP_ADD, ASEffect::OP_MULTIPLY, ASEffect::OP_DIVIDE, ASEffect::OP_OVERRIDE };
	for (int pass = 0; pass < 4; pass++) {
		ASEffect::ModifierOp current_op = OP_ORDER[pass];
		for (int i = 0; i < effects_to_process.size(); i++) {
			Ref<ASEffectSpec> spec = effects_to_process[i];
			if (spec.is_null()) {
				continue;
			}
			Ref<ASEffect> effect = spec->get_effect();
			const float stack_multiplier = (effect->get_stacking_policy() == ASEffect::STACK_INTENSITY) ? (float)spec->get_stack_count() : 1.0f;
			for (int j = 0; j < effect->get_modifier_count(); j++) {
				if (effect->get_modifier_operation(j) != current_op || effect->get_period() > 0.0f) {
					continue;
				}
				StringName attr_name = effect->get_modifier_attribute(j);
				for (int k = 0; k < attribute_sets.size(); k++) {
					if (!attribute_sets[k]->has_attribute(attr_name)) {
						continue;
					}
					float current = attribute_sets[k]->get_attribute_current_value(attr_name);
					float mag = calculate_modifier_magnitude(spec, j) * stack_multiplier;
					float next = current;
					switch (current_op) {
						case ASEffect::OP_ADD:
							next += mag;
							break;
						case ASEffect::OP_MULTIPLY:
							next *= mag;
							break;
						case ASEffect::OP_DIVIDE:
							if (mag != 0) {
								next /= mag;
							}
							break;
						case ASEffect::OP_OVERRIDE:
							next = mag;
							break;
					}
					attribute_sets[k]->set_attribute_current_value(attr_name, next);
					break;
				}
			}
		}
	}
	_updating_attributes = false;
}

void ASComponent::play_montage(const StringName &p_name, Node *p_target) {
	if (!p_target) {
		p_target = animation_player_node;
	}
	if (!p_target) {
		return;
	}
	if (AnimationPlayer *ap = Object::cast_to<AnimationPlayer>(p_target)) {
		ap->play(p_name);
	} else if (AnimatedSprite2D *as2 = Object::cast_to<AnimatedSprite2D>(p_target)) {
		as2->play(p_name);
	} else if (AnimatedSprite3D *as3 = Object::cast_to<AnimatedSprite3D>(p_target)) {
		as3->play(p_name);
	}
}

void ASComponent::stop_montage(Node *p_target) {
	if (!p_target) {
		p_target = animation_player_node;
	}
	if (!p_target) {
		return;
	}
	if (AnimationPlayer *ap = Object::cast_to<AnimationPlayer>(p_target)) {
		ap->stop();
	} else if (AnimatedSprite2D *as2 = Object::cast_to<AnimatedSprite2D>(p_target)) {
		as2->stop();
	} else if (AnimatedSprite3D *as3 = Object::cast_to<AnimatedSprite3D>(p_target)) {
		as3->stop();
	}
}

bool ASComponent::is_montage_playing(const StringName &p_name, Node *p_target) const {
	if (!p_target) {
		p_target = animation_player_node;
	}
	if (!p_target) {
		return false;
	}
	if (AnimationPlayer *ap = Object::cast_to<AnimationPlayer>(p_target)) {
		return ap->is_playing() && ap->get_current_animation() == p_name;
	} else if (AnimatedSprite2D *as2 = Object::cast_to<AnimatedSprite2D>(p_target)) {
		return as2->is_playing() && as2->get_animation() == p_name;
	} else if (AnimatedSprite3D *as3 = Object::cast_to<AnimatedSprite3D>(p_target)) {
		return as3->is_playing() && as3->get_animation() == p_name;
	}
	return false;
}

void ASComponent::play_sound(Ref<AudioStream> p_sound, Node *p_target) {
	if (p_sound.is_null()) {
		return;
	}
	if (!p_target) {
		p_target = audio_player_node;
	}
	if (!p_target) {
		return;
	}
	if (AudioStreamPlayer *ap = Object::cast_to<AudioStreamPlayer>(p_target)) {
		ap->set_stream(p_sound);
		ap->play();
	} else if (AudioStreamPlayer2D *ap2 = Object::cast_to<AudioStreamPlayer2D>(p_target)) {
		ap2->set_stream(p_sound);
		ap2->play();
	} else if (AudioStreamPlayer3D *ap3 = Object::cast_to<AudioStreamPlayer3D>(p_target)) {
		ap3->set_stream(p_sound);
		ap3->play();
	}
}

void ASComponent::register_node(const StringName &p_name, Node *p_node) {
	registered_nodes[p_name] = p_node;
}
void ASComponent::unregister_node(const StringName &p_name) {
	registered_nodes.erase(p_name);
}
Node *ASComponent::get_node_ptr(const StringName &p_name) const {
	return registered_nodes.has(p_name) ? registered_nodes[p_name] : nullptr;
}

void ASComponent::set_container(Ref<ASContainer> p_container) {
	container = p_container;
}
Ref<ASContainer> ASComponent::get_container() const {
	return container;
}

void ASComponent::set_snapshot_state(Ref<ASStateSnapshot> p_snapshot) {
	snapshot_state = p_snapshot;
}

Ref<ASStateSnapshot> ASComponent::get_snapshot_state() const {
	return snapshot_state;
}

float ASComponent::get_ability_duration_preview(const StringName &p_tag) const {
	if (container.is_valid()) {
		TypedArray<ASAbility> catalog = container->get_abilities();
		for (int i = 0; i < catalog.size(); i++) {
			Ref<ASAbility> ability = catalog[i];
			if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
				return ability->calculate_ability_duration(const_cast<ASComponent *>(this));
			}
		}
	}
	return 0.0f;
}

float ASComponent::get_ability_cost_preview(const StringName &p_tag, const StringName &p_attr) const {
	if (container.is_valid()) {
		TypedArray<ASAbility> catalog = container->get_abilities();
		for (int i = 0; i < catalog.size(); i++) {
			Ref<ASAbility> ability = catalog[i];
			if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
				return ability->get_cost_amount(p_attr);
			}
		}
	}
	return 0.0f;
}

float ASComponent::get_ability_cooldown_preview(const StringName &p_tag) const {
	if (container.is_valid()) {
		TypedArray<ASAbility> catalog = container->get_abilities();
		for (int i = 0; i < catalog.size(); i++) {
			Ref<ASAbility> ability = catalog[i];
			if (ability.is_valid() && ability->get_ability_tag() == p_tag) {
				return ability->get_cooldown_duration();
			}
		}
	}
	return 0.0f;
}

bool ASComponent::_is_server() const {
#ifdef ABILITY_SYSTEM_GDEXTENSION
	Ref<MultiplayerAPI> mp = get_multiplayer();
	if (mp.is_null()) {
		return true; // Standalone
	}
	return mp->is_server();
#else
	return !get_tree() || get_tree()->get_multiplayer()->is_server();
#endif
}

bool ASComponent::_is_local_authority() const {
	return !is_inside_tree() || is_multiplayer_authority();
}

void ASComponent::capture_snapshot() {
	if (Engine::get_singleton()->is_editor_hint()) {
		return;
	}

	// 1. Capture to Light Cache (In-memory circular buffer)
	state_cache->capture_state_at_tick(this, current_tick);

	// 2. Capture to Snapshot Resource (If assigned - typically for Players/Saving)
	if (snapshot_state.is_valid()) {
		snapshot_state->set_tick(current_tick);
		snapshot_state->capture_from_component(this);
	}
}

void ASComponent::capture_snapshot_at_tick(uint32_t p_tick) {
	current_tick = p_tick;
	capture_snapshot();
}

void ASComponent::apply_snapshot(uint32_t p_tick) {
	_is_rolling_back = true;

	// 1. Try Light Cache first (High performance circular buffer)
	if (state_cache->restore_state(this, p_tick)) {
		current_tick = p_tick;
		_is_rolling_back = false;
		_update_attribute_current_values();
		return;
	}

	// 2. Try Snapshot Resource fallback
	if (snapshot_state.is_valid() && snapshot_state->get_tick() == p_tick) {
		snapshot_state->apply_to_component(this);
		current_tick = p_tick;
		_is_rolling_back = false;
		_update_attribute_current_values();
	}
	_is_rolling_back = false;
}

void ASComponent::rollback_to_tick(uint32_t p_tick) {
	if (p_tick >= current_tick) {
		return; // We don't rollback to the future (that's just applying a state)
	}

	apply_snapshot(p_tick);

	// Clean up history buffers: remove anything that happened after the rollback point
	auto filter_history = [p_tick](auto &history_vec) {
		for (int i = history_vec.size() - 1; i >= 0; i--) {
			if (history_vec[i].tick_id > p_tick) {
				history_vec.remove_at(i);
			} else {
				break; // Done, entries are chronological
			}
		}
	};

	filter_history(_name_history);
	filter_history(_cond_history);
	filter_history(_attribute_history);
	filter_history(_ability_history);
	filter_history(_effect_history);
	filter_history(_cue_history);

	// Event history uses .tick instead of .tick_id (v0.2 structure fix)
	for (int i = _event_history.size() - 1; i >= 0; i--) {
		if (_event_history[i].tick > p_tick) {
			_event_history.remove_at(i);
		} else {
			break;
		}
	}
}

void ASComponent::request_activate_ability(const StringName &p_tag) {
	if (_is_server()) {
		try_activate_ability_by_tag(p_tag);
	} else {
		// RPC call simulation
		// In GDExtension, you would use rpc("confirm_ability_activation", p_tag);
		// For now we simulate.
	}
}

void ASComponent::confirm_ability_activation(const StringName &p_tag) {
	// Reconcile prediction
}

void ASComponent::dispatch_event(const StringName &p_tag, Node *p_instigator, float p_magnitude, const Dictionary &p_custom_payload) {
	if (p_tag.is_empty()) {
		return;
	}

	// Business Rule: Ensure only EVENT tags are dispatched.
	// We use detection because tags might be created dynamically.
	if (ASTagUtils::detect_tag_type(p_tag) != ASTagType::EVENT) {
		ERR_PRINT(vformat("ASComponent: Cannot dispatch non-event tag '%s'. Tag must follow 'Event.' naming convention.", p_tag));
		return;
	}
	// Check if this event is subscribed in the container
	bool subscribed = false;
	if (container.is_valid()) {
		TypedArray<StringName> sub_events = container->get_events();
		for (int i = 0; i < sub_events.size(); i++) {
			if ((StringName)sub_events[i] == p_tag) {
				subscribed = true;
				break;
			}
		}
	}

	if (!subscribed) {
		// If not subscribed, we don't process it as a gameplay event,
		// but we still emit signals for external listeners.
		emit_signal("event_received", p_tag, p_instigator, p_magnitude, p_custom_payload);
		emit_signal("tag_event_received", p_tag, p_custom_payload);
		return;
	}

	_record_event_tag_event(p_tag, p_instigator);

	// Set magnitude and payload on the newly added entry (last one)
	if (!_event_history.is_empty()) {
		ASEventTagHistorical &last = _event_history.write[_event_history.size() - 1];
		last.data.magnitude = p_magnitude;
		last.data.custom_payload = p_custom_payload;
	}

	// Trigger abilities waiting for this event
	_handle_ability_triggers(p_tag, ASAbility::TRIGGER_ON_EVENT);

	emit_signal("event_received", p_tag, p_instigator, p_magnitude, p_custom_payload);
	emit_signal("tag_event_received", p_tag, p_custom_payload); // Legacy support
}

bool ASComponent::has_event_occurred(const StringName &p_tag, float p_lookback_sec) const {
	double current_time;
#ifdef ABILITY_SYSTEM_GDEXTENSION
	current_time = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	current_time = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif

	for (int i = _event_history.size() - 1; i >= 0; i--) {
		const ASEventTagHistorical &entry = _event_history[i];

		if (current_time - entry.data.timestamp > (double)p_lookback_sec) {
			break;
		}

		if (p_tag != StringName() && entry.data.event_tag != p_tag) {
			continue;
		}

		return true;
	}

	return false;
}

void ASComponent::clear_event_history() {
	_event_history.clear();
}

void ASComponent::clear_tag_history() {
	clear_name_history();
	clear_conditional_history();
	clear_event_history();
}

void ASComponent::clear_name_history() {
	_name_history.clear();
}

void ASComponent::clear_conditional_history() {
	_cond_history.clear();
}

void ASComponent::clear_attribute_history() {
	_attribute_history.clear();
}

void ASComponent::clear_ability_history() {
	_ability_history.clear();
}

void ASComponent::clear_effect_history() {
	_effect_history.clear();
}

void ASComponent::clear_cue_history() {
	_cue_history.clear();
}

void ASComponent::clear_all_history() {
	clear_tag_history();
	clear_attribute_history();
	clear_ability_history();
	clear_effect_history();
	clear_cue_history();
}

TypedArray<Dictionary> ASComponent::get_attribute_history(float p_lookback_sec) const {
	TypedArray<Dictionary> result;
#ifdef ABILITY_SYSTEM_GDEXTENSION
	double current_time = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	double current_time = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	for (int i = _attribute_history.size() - 1; i >= 0; i--) {
		const ASAttributeHistorical &entry = _attribute_history[i];
		if (current_time - entry.timestamp > (double)p_lookback_sec) {
			break;
		}
		result.push_back(entry.to_dict());
	}
	return result;
}

TypedArray<Dictionary> ASComponent::get_ability_history(float p_lookback_sec) const {
	TypedArray<Dictionary> result;
#ifdef ABILITY_SYSTEM_GDEXTENSION
	double current_time = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	double current_time = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	for (int i = _ability_history.size() - 1; i >= 0; i--) {
		const ASAbilityHistorical &entry = _ability_history[i];
		if (current_time - entry.timestamp > (double)p_lookback_sec) {
			break;
		}
		result.push_back(entry.to_dict());
	}
	return result;
}

TypedArray<Dictionary> ASComponent::get_effect_history(float p_lookback_sec) const {
	TypedArray<Dictionary> result;
#ifdef ABILITY_SYSTEM_GDEXTENSION
	double current_time = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	double current_time = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	for (int i = _effect_history.size() - 1; i >= 0; i--) {
		const ASEffectHistorical &entry = _effect_history[i];
		if (current_time - entry.timestamp > (double)p_lookback_sec) {
			break;
		}
		result.push_back(entry.to_dict());
	}
	return result;
}

TypedArray<Dictionary> ASComponent::get_cue_history(float p_lookback_sec) const {
	TypedArray<Dictionary> result;
#ifdef ABILITY_SYSTEM_GDEXTENSION
	double current_time = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	double current_time = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	for (int i = _cue_history.size() - 1; i >= 0; i--) {
		const ASCueHistorical &entry = _cue_history[i];
		if (current_time - entry.timestamp > (double)p_lookback_sec) {
			break;
		}
		result.push_back(entry.to_dict());
	}
	return result;
}

float ASComponent::get_attribute_last_delta(const StringName &p_attribute) const {
	for (int i = _attribute_history.size() - 1; i >= 0; i--) {
		if (_attribute_history[i].attribute == p_attribute) {
			return _attribute_history[i].delta;
		}
	}
	return 0.0f;
}

ASComponent::ASComponent() {
	owned_tags.instantiate();
	state_cache.instantiate();
}
ASComponent::~ASComponent() {
	cancel_all_abilities();
	active_abilities.clear();
	active_effects.clear();
	unlocked_abilities.clear();
}

void ASComponent::_record_ability_event(const StringName &p_ability_tag, const StringName &p_status, Node *p_instigator, int p_level) {
	ASAbilityHistorical entry;
	entry.ability_tag = p_ability_tag;
	entry.status = p_status;
	entry.set_instigator(p_instigator);
#ifdef ABILITY_SYSTEM_GDEXTENSION
	entry.timestamp = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	entry.timestamp = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	entry.tick_id = current_tick;
	entry.level = p_level;
	_ability_history.push_back(entry);
	if (_ability_history.size() > _ability_history_max_size) {
		_ability_history.remove_at(0);
	}
}

void ASComponent::_record_effect_event(const StringName &p_effect_tag, const StringName &p_status, Node *p_instigator, int p_stacks) {
	ASEffectHistorical entry;
	entry.effect_tag = p_effect_tag;
	entry.status = p_status;
	entry.set_instigator(p_instigator);
#ifdef ABILITY_SYSTEM_GDEXTENSION
	entry.timestamp = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	entry.timestamp = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	entry.tick_id = current_tick;
	entry.stack_count = p_stacks;
	_effect_history.push_back(entry);
	if (_effect_history.size() > _effect_history_max_size) {
		_effect_history.remove_at(0);
	}
}

void ASComponent::_record_cue_event(const StringName &p_cue_tag, const StringName &p_status, Node *p_instigator) {
	ASCueHistorical entry;
	entry.cue_tag = p_cue_tag;
	entry.status = p_status;
	entry.set_instigator(p_instigator);
#ifdef ABILITY_SYSTEM_GDEXTENSION
	entry.timestamp = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	entry.timestamp = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	entry.tick_id = current_tick;
	_cue_history.push_back(entry);
	if (_cue_history.size() > _cue_history_max_size) {
		_cue_history.remove_at(0);
	}
}

void ASComponent::_record_name_tag_event(const StringName &p_tag, bool p_added) {
	ASNameTagHistorical entry;
	entry.tag_name = p_tag;
	entry.set_target(this);
#ifdef ABILITY_SYSTEM_GDEXTENSION
	entry.timestamp = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	entry.timestamp = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	entry.tick_id = current_tick;
	entry.added = p_added;
	_name_history.push_back(entry);
	if (_name_history.size() > _name_history_max_size) {
		_name_history.remove_at(0);
	}
}

void ASComponent::_record_conditional_tag_event(const StringName &p_tag, bool p_added) {
	ASConditionalTagHistorical entry;
	entry.tag_name = p_tag;
	entry.set_target(this);
#ifdef ABILITY_SYSTEM_GDEXTENSION
	entry.timestamp = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	entry.timestamp = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	entry.tick_id = current_tick;
	entry.added = p_added;
	_cond_history.push_back(entry);
	if (_cond_history.size() > _cond_history_max_size) {
		_cond_history.remove_at(0);
	}
}

void ASComponent::_record_event_tag_event(const StringName &p_tag, Node *p_instigator) {
	ASEventTagHistorical entry;
	entry.data.event_tag = p_tag;
	entry.data.set_instigator(p_instigator);
	entry.data.set_target(this);
#ifdef ABILITY_SYSTEM_GDEXTENSION
	entry.data.timestamp = (double)Time::get_singleton()->get_ticks_msec() / 1000.0;
#else
	entry.data.timestamp = (double)OS::get_singleton()->get_ticks_msec() / 1000.0;
#endif
	entry.data.tick_id = current_tick;
	entry.tick = current_tick;
	_event_history.push_back(entry);
	if (_event_history.size() > _event_history_max_size) {
		_event_history.remove_at(0);
	}
}
