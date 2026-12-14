/**************************************************************************/
/*  as_container_field.h                                                  */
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

#ifdef ABILITY_SYSTEM_GDEXTENSION
#include <godot_cpp/classes/resource.hpp>
#include <godot_cpp/variant/variant.hpp>
using namespace godot;
#else
#include "core/io/resource.h"
#include "core/variant/variant.h"
#endif

class ASContainerField : public Resource {
	GDCLASS(ASContainerField, Resource);

private:
	StringName field_name;
	Variant::Type value_type = Variant::NIL;
	String resource_class = "Resource";
	Variant::Type array_element_type = Variant::NIL;
	String array_resource_class = "Resource";
	Variant value;

	static String _get_type_options();
	static Variant _make_default_value(Variant::Type p_type);
	static bool _is_resource_compatible(const Ref<Resource> &p_resource, const String &p_class_name);
	String _get_array_hint() const;

protected:
	static void _bind_methods();
	void _validate_property(PropertyInfo &p_property) const;

public:
	void set_field_name(const StringName &p_name);
	StringName get_field_name() const;

	void set_value_type(int p_type);
	int get_value_type() const;

	void set_resource_class(const String &p_class_name);
	String get_resource_class() const;

	void set_array_element_type(int p_type);
	int get_array_element_type() const;

	void set_array_resource_class(const String &p_class_name);
	String get_array_resource_class() const;

	void set_value(const Variant &p_value);
	Variant get_value() const;
	bool is_value_compatible(const Variant &p_value) const;

	ASContainerField();
};
