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

void NativePlateTray::assign(const TypedArray<Dictionary> &values) {
    for (int index = 0; index < plates.size(); ++index) {
        plates[index] = index < values.size() ? Dictionary(values[index]) : Dictionary();
    }
}

TypedArray<Dictionary> NativePlateTray::snapshot() const {
    TypedArray<Dictionary> values;
    for (const auto &plate : plates) {
        values.append(plate);
    }
    return values;
}

Dictionary NativePlateTray::plate_at(int index) const {
    return plates.contains(index) ? plates[index] : Dictionary();
}

void NativePlateTray::store(int index, const Dictionary &plate) {
    if (plates.contains(index)) {
        plates[index] = plate;
    }
}

int NativePlateTray::first_empty() const {
    return plates.find_if([](const Dictionary &plate) { return plate.is_empty(); });
}

int NativePlateTray::carried_count() const {
    return plates.count_if([](const Dictionary &plate) { return !plate.is_empty(); });
}

int NativePlateTray::remove_order(int64_t order) {
    const int index = plates.find_if([order](const Dictionary &plate) {
        return plate.get("order", Variant()) == Variant(order);
    });
    if (index >= 0) {
        plates[index] = Dictionary();
    }
    return index;
}

int NativePlateTray::next_occupied(int after) const {
    if (plates.contains(after)) {
        for (int step = 1; step < plates.size(); ++step) {
            const int index = (after + step) % plates.size();
            if (!plates[index].is_empty()) {
                return index;
            }
        }
    }
    return -1;
}

} // namespace godot
