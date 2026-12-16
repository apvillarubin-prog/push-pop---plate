#pragma once

#include "adt/stack.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace godot {

class IngredientStack : public RefCounted {
    GDCLASS(IngredientStack, RefCounted)

    kitchen::Stack<int64_t> ingredients;

protected:
    static void _bind_methods();

public:
    void push(int64_t layer);
    int64_t top() const;
    bool is_empty() const;

    int64_t pop();

    TypedArray<int64_t> layers() const;
};

} // namespace godot
