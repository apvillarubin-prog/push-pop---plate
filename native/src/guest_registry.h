#pragma once

#include "adt/hash_table.h"

#include <godot_cpp/classes/ref_counted.hpp>

namespace godot {

class NativeGuestRegistry : public RefCounted {
    GDCLASS(NativeGuestRegistry, RefCounted)

    kitchen::HashTable<int64_t, Variant> guests;

protected:
    static void _bind_methods();

public:
    void insert(int64_t id, const Variant &guest);
    Variant find(int64_t id) const;
    void erase(int64_t id);
    Array values() const;
    Dictionary entries() const;
};

} // namespace godot
