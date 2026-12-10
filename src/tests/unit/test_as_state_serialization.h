/**************************************************************************/
/*  test_as_state_serialization.h                                         */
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

#ifndef TEST_AS_STATE_SERIALIZATION_H
#define TEST_AS_STATE_SERIALIZATION_H

#ifdef ABILITY_SYSTEM_GDEXTENSION
#include "src/core/as_effect_spec.h"
#include "src/core/as_utils.h"
#include "src/resources/as_attribute.h"
#include "src/resources/as_attribute_set.h"
#include "src/resources/as_container.h"
#include "src/resources/as_effect.h"
#include "src/resources/as_state_snapshot.h"
#include "src/scene/as_component.h"
#include "src/tests/doctest.h"
#else
#include "modules/ability_system/core/as_effect_spec.h"
#include "modules/ability_system/core/as_utils.h"
#include "modules/ability_system/resources/as_attribute.h"
#include "modules/ability_system/resources/as_attribute_set.h"
#include "modules/ability_system/resources/as_container.h"
#include "modules/ability_system/resources/as_effect.h"
#include "modules/ability_system/resources/as_state_snapshot.h"
#include "modules/ability_system/scene/as_component.h"
#include "modules/ability_system/tests/doctest.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
using namespace godot;
#endif

static ASComponent *_make_state_cache_component() {
	ASComponent *component = memnew(ASComponent);
	Ref<ASAttributeSet> attributes;
	attributes.instantiate();
	Ref<ASAttribute> health;
	health.instantiate();
	health->set_attribute_name("Health");
	health->set_min_value(0.0f);
	health->set_max_value(100.0f);
	health->set_base_value(100.0f);
	attributes->add_attribute_definition(health);
	component->add_attribute_set(attributes);
	Ref<ASEffect> burn;
	burn.instantiate();
	burn->set_effect_tag(StringName("Effect.Burn"));
	Ref<ASContainer> container;
	container.instantiate();
	container->add_effect(burn);
	component->set_container(container);
	return component;
}

TEST_CASE("[ASStateSnapshot] Serialization and comparison") {
	Ref<ASStateSnapshot> first;
	first.instantiate();
	first->set_tick(7);
	Dictionary attributes;
	attributes[StringName("Health")] = 75.0f;
	first->set_attributes(attributes);
	PackedStringArray tags;
	tags.push_back("State.Ready");
	first->set_tags(tags);
	Array effects;
	Dictionary effect;
	effect["tag"] = StringName("Effect.Burn");
	effect["remaining_time"] = 2.5f;
	effects.push_back(effect);
	first->set_active_effects(effects);

	PackedByteArray bytes = ASStateUtils::serialize_state(first);
	CHECK_FALSE(bytes.is_empty());
	Ref<ASStateSnapshot> restored = ASStateUtils::deserialize_state(bytes);
	CHECK(restored.is_valid());
	if (restored.is_null()) {
		return;
	}
	CHECK(ASStateUtils::compare_states(first, restored));
	CHECK(ASStateUtils::validate_state(restored));
	CHECK(restored->get_active_effects().size() == 1);
	CHECK(restored->get_active_effects()[0] == effect);
	CHECK(ASStateUtils::compute_state_difference(first, restored) == doctest::Approx(0.0f));
	PackedByteArray compressed = ASStateUtils::compress_state(first);
	CHECK_FALSE(compressed.is_empty());
	Ref<ASStateSnapshot> decompressed = ASStateUtils::decompress_state(compressed);
	CHECK(decompressed.is_valid());
	if (decompressed.is_null()) {
		return;
	}
	CHECK(ASStateUtils::compare_states(first, decompressed));

	Ref<ASStateSnapshot> changed;
	changed.instantiate();
	changed->set_tick(7);
	Dictionary changed_attributes;
	changed_attributes[StringName("Health")] = 60.0f;
	changed->set_attributes(changed_attributes);
	changed->set_tags(PackedStringArray());
	CHECK_FALSE(ASStateUtils::compare_states(first, changed));
	CHECK(ASStateUtils::compute_state_difference(first, changed) > 15.0f);

	CHECK(ASStateUtils::deserialize_state(PackedByteArray()).is_null());
	Ref<ASStateSnapshot> invalid;
	invalid.instantiate();
	CHECK_FALSE(ASStateUtils::validate_state(invalid));
	CHECK_FALSE(ASStateUtils::get_validation_errors(invalid).is_empty());
}

TEST_CASE("[ASStateCache] Ring buffer capture, restore, and serialization") {
	ASComponent *component = _make_state_cache_component();
	Ref<ASEffect> burn = component->get_container()->get_effects()[0];
	Ref<ASEffectSpec> burn_spec;
	burn_spec.instantiate();
	burn_spec->init(burn, 1.0f);
	burn_spec->set_duration_remaining(5.0f);
	component->active_effects.push_back(burn_spec);
	Ref<ASStateCache> cache;
	cache.instantiate();
	cache->set_buffer_size(2);
	cache->capture_state(component);
	component->set_attribute_base_value_by_tag(StringName("Health"), 80.0f);
	burn_spec->set_duration_remaining(3.0f);
	cache->capture_state(component);
	component->set_attribute_base_value_by_tag(StringName("Health"), 60.0f);
	burn_spec->set_duration_remaining(1.0f);
	cache->capture_state(component);

	CHECK_FALSE(cache->has_tick(1));
	CHECK(cache->has_tick(2));
	CHECK(cache->has_tick(3));
	CHECK(cache->get_used_slots() == 2);
	CHECK(cache->restore_state(component, 2));
	CHECK(component->get_attribute_base_value_by_tag(StringName("Health")) == doctest::Approx(80.0f));
	CHECK(component->active_effects.size() == 1);
	CHECK(component->active_effects[0]->get_duration_remaining() == doctest::Approx(3.0f));
	CHECK_FALSE(cache->restore_state(component, 1));

	Array serialized = cache->serialize();
	Ref<ASStateCache> restored;
	restored.instantiate();
	restored->set_buffer_size(2);
	restored->deserialize(serialized);
	CHECK(restored->get_current_tick() == 3);
	CHECK(restored->has_tick(2));
	CHECK(restored->has_tick(3));
	restored->capture_state(component);
	CHECK_FALSE(restored->has_tick(2));
	CHECK(restored->has_tick(3));
	CHECK(restored->has_tick(4));

	cache->set_buffer_size(0);
	CHECK(cache->get_buffer_size() == 1);
	memdelete(component);
}

TEST_CASE("[ASStateSnapshot] Capture and apply component state") {
	ASComponent *component = _make_state_cache_component();
	Ref<ASEffect> burn = component->get_container()->get_effects()[0];
	Ref<ASEffectSpec> burn_spec;
	burn_spec.instantiate();
	burn_spec->init(burn, 2.0f);
	burn_spec->set_duration_remaining(4.5f);
	burn_spec->set_period_timer(0.25f);
	burn_spec->set_stack_count(3);
	component->active_effects.push_back(burn_spec);
	component->set_attribute_base_value_by_tag(StringName("Health"), 90.0f);
	component->add_tag(StringName("State.Ready"));

	Ref<ASStateSnapshot> snapshot;
	snapshot.instantiate();
	snapshot->set_tick(12);
	snapshot->capture_from_component(component);
	component->set_attribute_base_value_by_tag(StringName("Health"), 20.0f);
	component->remove_tag(StringName("State.Ready"));
	component->active_effects.clear();
	CHECK(component->get_attribute_base_value_by_tag(StringName("Health")) == doctest::Approx(20.0f));
	CHECK_FALSE(component->has_tag(StringName("State.Ready")));

	snapshot->apply_to_component(component);
	CHECK(component->get_attribute_base_value_by_tag(StringName("Health")) == doctest::Approx(90.0f));
	CHECK(component->has_tag(StringName("State.Ready")));
	CHECK(component->active_effects.size() == 1);
	CHECK(component->active_effects[0]->get_duration_remaining() == doctest::Approx(4.5f));
	CHECK(component->active_effects[0]->get_period_timer() == doctest::Approx(0.25f));
	CHECK(component->active_effects[0]->get_stack_count() == 3);
	Ref<ASContainer> empty_container;
	empty_container.instantiate();
	component->set_container(empty_container);
	component->active_effects.clear();
	snapshot->apply_to_component(component);
	CHECK(component->active_effects.is_empty());
	memdelete(component);
}

#endif // TEST_AS_STATE_SERIALIZATION_H
