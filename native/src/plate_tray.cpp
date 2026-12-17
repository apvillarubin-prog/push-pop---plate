#include "plate_tray.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void NativePlateTray::_bind_methods() {
    BIND_CONSTANT(CAPACITY);
    ClassDB::bind_method(D_METHOD("assign", "values"), &NativePlateTray::assign);
    ClassDB::bind_method(D_METHOD("snapshot"), &NativePlateTray::snapshot);
    ClassDB::bind_method(D_METHOD("plate_at", "index"), &NativePlateTray::plate_at);
    ClassDB::bind_method(D_METHOD("store", "index", "plate"), &NativePlateTray::store);
    ClassDB::bind_method(D_METHOD("first_empty"), &NativePlateTray::first_empty);
    ClassDB::bind_method(D_METHOD("carried_count"), &NativePlateTray::carried_count);
    ClassDB::bind_method(D_METHOD("remove_order", "order"), &NativePlateTray::remove_order);
    ClassDB::bind_method(D_METHOD("next_occupied", "after"), &NativePlateTray::next_occupied);
}

void NativePlateTray::assign(const TypedArray<Dictionary> &initial_plates) {
    for (int slot_index = 0; slot_index < plates.size(); ++slot_index) {
        plates[slot_index] = slot_index < initial_plates.size() ? Dictionary(initial_plates[slot_index]) : Dictionary();
    }
}

TypedArray<Dictionary> NativePlateTray::snapshot() const {
    TypedArray<Dictionary> plate_snapshots;
    for (const auto &plate_data : plates) {
        plate_snapshots.append(plate_data);
    }
    return plate_snapshots;
}

Dictionary NativePlateTray::plate_at(int slot_index) const {
    return plates.contains(slot_index) ? plates[slot_index] : Dictionary();
}

void NativePlateTray::store(int slot_index, const Dictionary &plate_data) {
    if (plates.contains(slot_index)) {
        plates[slot_index] = plate_data;
    }
}

int NativePlateTray::first_empty() const {
    return plates.find_if([](const Dictionary &plate_data) { return plate_data.is_empty(); });
}

int NativePlateTray::carried_count() const {
    return plates.count_if([](const Dictionary &plate_data) { return !plate_data.is_empty(); });
}

int NativePlateTray::remove_order(int64_t order_id) {
    const int matching_slot_index = plates.find_if([order_id](const Dictionary &plate_data) {
        return plate_data.get("order", Variant()) == Variant(order_id);
    });
    if (matching_slot_index >= 0) {
        plates[matching_slot_index] = Dictionary();
    }
    return matching_slot_index;
}

int NativePlateTray::next_occupied(int starting_slot_index) const {
    if (plates.contains(starting_slot_index)) {
        for (int slot_offset = 1; slot_offset < plates.size(); ++slot_offset) {
            const int candidate_slot_index = (starting_slot_index + slot_offset) % plates.size();
            if (!plates[candidate_slot_index].is_empty()) {
                return candidate_slot_index;
            }
        }
    }
    return -1;
}

} // namespace godot
