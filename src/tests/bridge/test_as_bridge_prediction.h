/**************************************************************************/
/*  test_as_bridge_prediction.h                                           */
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

// NOTE: ASComponent::current_tick is internal (protected). The observable effect
// of a rollback is the restoration of public state (tags, attributes).
// These tests validate that contract via ASComponent's public API only.

#ifndef TEST_AS_BRIDGE_PREDICTION_H
#define TEST_AS_BRIDGE_PREDICTION_H

#ifdef ABILITY_SYSTEM_GDEXTENSION
#include "src/bridge/as_bridge_prediction.h"
#include "src/scene/as_component.h"
#include "src/tests/doctest.h"
#include <godot_cpp/classes/character_body2d.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/classes/window.hpp>
#else
#include "modules/ability_system/bridge/as_bridge_prediction.h"
#include "modules/ability_system/scene/as_component.h"
#include "modules/ability_system/tests/doctest.h"
#include "scene/2d/physics/character_body_2d.h"
#include "scene/main/scene_tree.h"
#include "scene/main/window.h"
#endif

#ifdef ABILITY_SYSTEM_GDEXTENSION
using namespace godot;
#endif

TEST_CASE("[ASBridgePrediction] Tag State Rollback (Public API)") {
	CharacterBody2D *body = memnew(CharacterBody2D);
	SceneTree::get_singleton()->get_root()->add_child(body);
	ASComponent *asc = memnew(ASComponent);
	ASBridgePrediction *predictor = memnew(ASBridgePrediction);

	body->add_child(asc);
	body->add_child(predictor);

	predictor->setup(asc, nullptr); // No AI node needed for pure ASC rollback tests

	SUBCASE("capture_tick / rollback_to_tick — tag state observable - 3 Variations") {
		// capture_tick records the component state for the requested tick.
		asc->add_tag(StringName("State.Active"));
		predictor->capture_tick(100);

		asc->remove_tag(StringName("State.Active"));
		CHECK_FALSE(asc->has_tag(StringName("State.Active")));

		predictor->rollback_to_tick(100);
		CHECK(asc->has_tag(StringName("State.Active")));

		// A later capture records the updated component state.
		asc->remove_tag(StringName("State.Active"));
		predictor->capture_tick(110);
		asc->add_tag(StringName("State.Active")); // Add AFTER capture
		predictor->rollback_to_tick(110);
		CHECK_FALSE(asc->has_tag(StringName("State.Active")));

		// A missing tick is a graceful no-op.
		predictor->rollback_to_tick(9999);
	}

	memdelete(body);
}

#endif // TEST_AS_BRIDGE_PREDICTION_H
