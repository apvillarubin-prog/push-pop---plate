#include "draw_pile.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void NativeDrawPile::_bind_methods() {
    ClassDB::bind_method(D_METHOD("refill", "values"), &NativeDrawPile::refill);
    ClassDB::bind_method(D_METHOD("draw"), &NativeDrawPile::draw);
    ClassDB::bind_method(D_METHOD("is_empty"), &NativeDrawPile::is_empty);
}

void NativeDrawPile::refill(const Array &values) {
    items.clear();
    for (int64_t index = 0; index < values.size(); ++index) {
        items.push(values[index]);
    }
}

Variant NativeDrawPile::draw() {
    if (items.empty()) {
        return {};
    }
    Variant value = items.top();
    items.pop();
    return value;
}

bool NativeDrawPile::is_empty() const { return items.empty(); }

} // namespace godot
