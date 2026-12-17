#pragma once

#include "adt/queue.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>

namespace godot {

class KitchenQueue : public RefCounted {
    GDCLASS(KitchenQueue, RefCounted)

    kitchen::Queue<Variant> items;

protected:
    static void _bind_methods();

public:
    void enqueue(const Variant &value);
    Variant front() const;
    bool is_empty() const;
    int64_t size() const;

    Variant dequeue();

    Array snapshot() const;

    // Remove the first matching entry while preserving the order of the others.
    void withdraw(const Variant &value);
};

} // namespace godot
