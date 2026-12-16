#pragma once

#include "adt/cleaning_tree.h"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>

namespace godot {
class NativeCleaningTree : public RefCounted {
    GDCLASS(NativeCleaningTree, RefCounted)

    kitchen::CleaningTree tree;

protected:
    static void _bind_methods();

public:
    bool add_spot(int parent);
    int depth(int id) const;
    bool is_dirty(int id) const;
    bool clean(int id);
    bool complete() const;
};
}
