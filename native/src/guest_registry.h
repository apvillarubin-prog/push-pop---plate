#pragma once

#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/array.hpp>

#include <godot_cpp/classes/ref_counted.hpp>

namespace godot {

class NativeGuestRegistry : public RefCounted {
    GDCLASS(NativeGuestRegistry, RefCounted)

    // The diner retains a live, insertion-ordered view through entries().
    Dictionary guests;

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
