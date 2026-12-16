#include "native_cleaning_tree.h"

namespace godot {

void NativeCleaningTree::_bind_methods() {
    ClassDB::bind_method(D_METHOD("add_spot", "parent"), &NativeCleaningTree::add_spot);
    ClassDB::bind_method(D_METHOD("depth", "id"), &NativeCleaningTree::depth);
    ClassDB::bind_method(D_METHOD("is_dirty", "id"), &NativeCleaningTree::is_dirty);
    ClassDB::bind_method(D_METHOD("clean", "id"), &NativeCleaningTree::clean);
    ClassDB::bind_method(D_METHOD("complete"), &NativeCleaningTree::complete);
}

bool NativeCleaningTree::add_spot(int parent_spot_id) { return tree.add(parent_spot_id); }

int NativeCleaningTree::depth(int spot_id) const { return tree.depth(spot_id); }

bool NativeCleaningTree::is_dirty(int spot_id) const { return tree.is_dirty(spot_id); }

bool NativeCleaningTree::clean(int spot_id) { return tree.clean(spot_id); }

bool NativeCleaningTree::complete() const { return tree.complete(); }

} // namespace godot
