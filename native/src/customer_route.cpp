#include "customer_route.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void NativeCustomerRoute::_bind_methods() {
    ClassDB::bind_method(D_METHOD("assign", "path"), &NativeCustomerRoute::assign);
    ClassDB::bind_method(D_METHOD("redirect", "seat_aisle", "reaction_point", "seated"), &NativeCustomerRoute::redirect);
    ClassDB::bind_method(D_METHOD("front"), &NativeCustomerRoute::front);
    ClassDB::bind_method(D_METHOD("advance"), &NativeCustomerRoute::advance);
    ClassDB::bind_method(D_METHOD("is_empty"), &NativeCustomerRoute::is_empty);
}

void NativeCustomerRoute::assign(const PackedVector2Array &path) {
    points.clear();
    for (int64_t index = 0; index < path.size(); ++index) {
        points.push_back(path[index]);
    }
}

void NativeCustomerRoute::redirect(Vector2 seat_aisle, Vector2 reaction_point, bool seated) {
    if (seated || points.empty()) {
        points.clear();
        points.push_back(seat_aisle);
    } else {
        // A ticket can expire while the customer is still approaching the booth.
        points.pop_back();
    }
    points.push_back(reaction_point);
}

Vector2 NativeCustomerRoute::front() const { return points.empty() ? Vector2() : points.front(); }

void NativeCustomerRoute::advance() {
    if (!points.empty()) {
        points.pop_front();
    }
}

bool NativeCustomerRoute::is_empty() const { return points.empty(); }

} // namespace godot
