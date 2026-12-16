#include "native_cleaning_tree.h"

namespace godot {

void NativeCleaningTree::_bind_methods() {
    ClassDB::bind_method(D_METHOD("add_spot", "parent"), &NativeCleaningTree::add_spot);
    ClassDB::bind_method(D_METHOD("depth", "id"), &NativeCleaningTree::depth);
    ClassDB::bind_method(D_METHOD("is_dirty", "id"), &NativeCleaningTree::is_dirty);
    ClassDB::bind_method(D_METHOD("clean", "id"), &NativeCleaningTree::clean);
    ClassDB::bind_method(D_METHOD("complete"), &NativeCleaningTree::complete);
}

bool NativeCleaningTree::add_spot(int parent) { return tree.add(parent); }

int NativeCleaningTree::depth(int id) const { return tree.depth(id); }

bool NativeCleaningTree::is_dirty(int id) const { return tree.is_dirty(id); }

bool NativeCleaningTree::clean(int id) { return tree.clean(id); }

bool NativeCleaningTree::complete() const { return tree.complete(); }

} // namespace godot
