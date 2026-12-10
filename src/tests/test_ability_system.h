/**************************************************************************/
/*  test_ability_system.h                                                 */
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

// Godot's module test collector discovers headers only at the module tests root.
// The GDExtension runner includes these same fixtures from src/tests/test_main.cpp.
#include "bridge/test_as_bridge_prediction.h"
#include "bridge/test_as_bridge_state.h"
#include "bridge/test_as_bridge_tasks.h"
#include "bridge/test_as_limboai_full_integration.h"
#include "bridge/test_as_multiplayer_sync.h"
#include "bridge/test_as_prediction.h"
#include "unit/test_as_ability.h"
#include "unit/test_as_ability_spec.h"
#include "unit/test_as_attribute.h"
#include "unit/test_as_attribute_set.h"
#include "unit/test_as_base.h"
#include "unit/test_as_component.h"
#include "unit/test_as_component_rollback.h"
#include "unit/test_as_container_package.h"
#include "unit/test_as_effect.h"
#include "unit/test_as_effect_spec.h"
#include "unit/test_as_tag_spec.h"
#include "unit/test_as_tag_types.h"
#include "unit/test_gameplay_scenarios.h"
