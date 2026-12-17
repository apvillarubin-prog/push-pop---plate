#pragma once

#include "adt/deque.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/vector2.hpp>

namespace godot {

class NativeCustomerRoute : public RefCounted {
    GDCLASS(NativeCustomerRoute, RefCounted)

    kitchen::Deque<Vector2> points;

protected:
    static void _bind_methods();

public:
    void assign(const PackedVector2Array &path);
    void redirect(Vector2 seat_aisle, Vector2 reaction_point, bool seated);
    Vector2 front() const;
    void advance();
    bool is_empty() const;
};

} // namespace godot
