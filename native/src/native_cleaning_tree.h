#pragma once

#include "cleaning_tree.h"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>

namespace godot {
class NativeCleaningTree : public RefCounted {
    GDCLASS(NativeCleaningTree, RefCounted)

    kitchen::CleaningTree tree;

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("add_spot", "parent"), &NativeCleaningTree::add_spot);
        ClassDB::bind_method(D_METHOD("depth", "id"), &NativeCleaningTree::depth);
        ClassDB::bind_method(D_METHOD("is_dirty", "id"), &NativeCleaningTree::is_dirty);
        ClassDB::bind_method(D_METHOD("clean", "id"), &NativeCleaningTree::clean);
        ClassDB::bind_method(D_METHOD("complete"), &NativeCleaningTree::complete);
    }

public:
    bool add_spot(int parent) { return tree.add(parent); }
    int depth(int id) const { return tree.depth(id); }
    bool is_dirty(int id) const { return tree.is_dirty(id); }
    bool clean(int id) { return tree.clean(id); }
    bool complete() const { return tree.complete(); }
};
}
