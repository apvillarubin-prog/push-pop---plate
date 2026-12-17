#include "draw_pile.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void NativeDrawPile::_bind_methods() {
    ClassDB::bind_method(D_METHOD("refill", "values"), &NativeDrawPile::refill);
    ClassDB::bind_method(D_METHOD("draw"), &NativeDrawPile::draw);
    ClassDB::bind_method(D_METHOD("is_empty"), &NativeDrawPile::is_empty);
}

void NativeDrawPile::refill(const Array &card_values) {
    items.clear();
    for (int64_t card_index = 0; card_index < card_values.size(); ++card_index) {
        items.push(card_values[card_index]);
    }
}

Variant NativeDrawPile::draw() {
    if (items.empty()) {
        return {};
    }
    Variant drawn_card = items.top();
    items.pop();
    return drawn_card;
}

bool NativeDrawPile::is_empty() const { return items.empty(); }

} // namespace godot
