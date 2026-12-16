#pragma once

#include "adt/stack.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>

namespace godot {

class NativeDrawPile : public RefCounted {
    GDCLASS(NativeDrawPile, RefCounted)

    kitchen::Stack<Variant> items;

protected:
    static void _bind_methods();

public:
    void refill(const Array &values);
    Variant draw();
    bool is_empty() const;
};

} // namespace godot
