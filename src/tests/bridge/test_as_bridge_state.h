/**************************************************************************/
/*  test_as_bridge_state.h                                                */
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

#pragma once

// NOTE: ASBridgeState inherits LimboState (Node), not RefCounted — use memnew/memdelete.
// set_blackboard() does not exist on ASBridgeState; the blackboard is managed by
// LimboHSM/BTPlayer. These tests validate only the public configuration API.

#ifndef TEST_AS_BRIDGE_STATE_H
#define TEST_AS_BRIDGE_STATE_H

#ifdef ABILITY_SYSTEM_GDEXTENSION
#include "src/bridge/as_bridge_state.h"
#include "src/limboai/hsm/limbo_hsm.h"
#include "src/scene/as_component.h"
#include "src/tests/doctest.h"
#include <godot_cpp/classes/character_body2d.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/classes/window.hpp>
#else
#include "modules/ability_system/bridge/as_bridge_state.h"
#include "modules/ability_system/limboai/hsm/limbo_hsm.h"
#include "modules/ability_system/scene/as_component.h"
#include "modules/ability_system/tests/doctest.h"
#include "scene/2d/physics/character_body_2d.h"
#include "scene/main/scene_tree.h"
#include "scene/main/window.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
using namespace godot;
#endif

TEST_CASE("[ASBridgeState] Configuration API (Public)") {
	Node *root = memnew(Node);
	ASComponent *asc = memnew(ASComponent);
	asc->set_name("MainASC");
	root->add_child(asc);

	// ASBridgeState is a Node (LimboState), not a RefCounted — use raw pointer.
	ASBridgeState *bridge = memnew(ASBridgeState);
	root->add_child(bridge);

	SUBCASE("component_alias — setter/getter - 3 Variations") {
		// Var 1: Default alias is 'Self'
		CHECK(bridge->get_component_alias() == StringName("Self"));

		// Var 2: Alias can be changed
		bridge->set_component_alias(StringName("Player"));
		CHECK(bridge->get_component_alias() == StringName("Player"));

		// Var 3: Alias can be reset back to Self
		bridge->set_component_alias(StringName("Self"));
		CHECK(bridge->get_component_alias() == StringName("Self"));
	}

	SUBCASE("required_tags — setter/getter - 3 Variations") {
		// Var 1: Default is empty
		CHECK(bridge->get_required_tags().size() == 0);

		// Var 2: Tags are stored correctly
		TypedArray<StringName> tags;
		tags.push_back(StringName("State.Grounded"));
		tags.push_back(StringName("State.Armed"));
		bridge->set_required_tags(tags);
		CHECK(bridge->get_required_tags().size() == 2);

		// Var 3: Replacing with empty clears them
		bridge->set_required_tags(TypedArray<StringName>());
		CHECK(bridge->get_required_tags().size() == 0);
	}

	SUBCASE("check_tags_on_enter — toggle - 3 Variations") {
		// Var 1: Default is true
		CHECK(bridge->get_check_tags_on_enter() == true);

		// Var 2: Can be disabled
		bridge->set_check_tags_on_enter(false);
		CHECK(bridge->get_check_tags_on_enter() == false);

		// Var 3: Can be re-enabled
		bridge->set_check_tags_on_enter(true);
		CHECK(bridge->get_check_tags_on_enter() == true);
	}

	SUBCASE("transition_event — setter/getter - 3 Variations") {
		// Var 1: Default is empty
		CHECK(bridge->get_transition_event() == StringName(""));

		// Var 2: Event tag is stored
		bridge->set_transition_event(StringName("Event.OnDeath"));
		CHECK(bridge->get_transition_event() == StringName("Event.OnDeath"));

		// Var 3: Overwriting with a different event is fine
		bridge->set_transition_event(StringName("Event.OnHit"));
		CHECK(bridge->get_transition_event() == StringName("Event.OnHit"));
	}

	SUBCASE("listened event dispatches LimboAI transition") {
		CharacterBody2D *agent = memnew(CharacterBody2D);
		SceneTree::get_singleton()->get_root()->add_child(agent);
		ASComponent *agent_asc = memnew(ASComponent);
		agent_asc->set_name("ASC");
		agent->add_child(agent_asc);

		LimboHSM *hsm = memnew(LimboHSM);
		agent->add_child(hsm);
		ASBridgeState *bridge_state = memnew(ASBridgeState);
		bridge_state->set_asc_node_path(NodePath("ASC"));
		bridge_state->set_transition_event(StringName("Event.BridgeFinished"));
		hsm->add_child(bridge_state);
		LimboState *finished_state = memnew(LimboState);
		hsm->add_child(finished_state);
		hsm->set_initial_state(bridge_state);
		hsm->add_transition(bridge_state, finished_state, bridge_state->event_finished());
		hsm->initialize(agent);
		hsm->set_active(true);

		CHECK(hsm->get_active_state() == bridge_state);
		agent_asc->dispatch_event(StringName("Event.BridgeFinished"), agent, 1.0f, Dictionary());
		CHECK(hsm->get_active_state() == finished_state);

		TypedArray<StringName> listened_events;
		listened_events.push_back(StringName("Event.BridgeListened"));
		bridge_state->set_transition_event(StringName());
		bridge_state->set_listen_events(listened_events);
		hsm->change_active_state(bridge_state);
		agent_asc->dispatch_event(StringName("Event.BridgeListened"), agent, 1.0f, Dictionary());
		CHECK(hsm->get_active_state() == finished_state);

		hsm->set_active(false);
		agent->get_parent()->remove_child(agent);
		memdelete(agent);
	}

	memdelete(root);
}

#endif // TEST_AS_BRIDGE_STATE_H
