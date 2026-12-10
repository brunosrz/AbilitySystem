/**************************************************************************/
/*  as_bridge_prediction.cpp                                              */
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

#include "as_bridge_prediction.h"

void ASBridgePrediction::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "component", "ai_node"), &ASBridgePrediction::setup);
	ClassDB::bind_method(D_METHOD("capture_tick", "tick"), &ASBridgePrediction::capture_tick);
	ClassDB::bind_method(D_METHOD("rollback_to_tick", "tick"), &ASBridgePrediction::rollback_to_tick);
}

void ASBridgePrediction::setup(Node *p_component, Node *p_ai_node) {
	component_node = p_component;
	ai_node = p_ai_node;
}

void ASBridgePrediction::capture_tick(uint32_t p_tick) {
	ASComponent *asc = Object::cast_to<ASComponent>(component_node);
	if (asc) {
		asc->capture_snapshot_at_tick(p_tick);
	}
	if (ai_node && ai_node->has_method("capture_tick")) {
		ai_node->call("capture_tick", p_tick);
	}
}

void ASBridgePrediction::rollback_to_tick(uint32_t p_tick) {
	if (!component_node) {
		return;
	}

	// Roll back Ability System Component state.
	ASComponent *asc = Object::cast_to<ASComponent>(component_node);
	if (asc) {
		asc->rollback_to_tick(p_tick);
	}
	if (ai_node && ai_node->has_method("rollback_to_tick")) {
		ai_node->call("rollback_to_tick", p_tick);
	}
}
