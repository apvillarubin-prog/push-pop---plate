#pragma once

#include "adt/fixed_array.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace godot {

class NativePlateTray : public RefCounted {
    GDCLASS(NativePlateTray, RefCounted)

public:
    static constexpr int CAPACITY = 3;

private:
    kitchen::FixedArray<Dictionary, CAPACITY> plates;

protected:
    static void _bind_methods();

public:
    void assign(const TypedArray<Dictionary> &values);
    TypedArray<Dictionary> snapshot() const;
    Dictionary plate_at(int index) const;
    void store(int index, const Dictionary &plate);
    int first_empty() const;
    int carried_count() const;
    int remove_order(int64_t order);
    int next_occupied(int after) const;
};

} // namespace godot
