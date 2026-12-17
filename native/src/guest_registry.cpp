#include "guest_registry.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void NativeGuestRegistry::_bind_methods() {
    ClassDB::bind_method(D_METHOD("insert", "id", "guest"), &NativeGuestRegistry::insert);
    ClassDB::bind_method(D_METHOD("find", "id"), &NativeGuestRegistry::find);
    ClassDB::bind_method(D_METHOD("erase", "id"), &NativeGuestRegistry::erase);
    ClassDB::bind_method(D_METHOD("values"), &NativeGuestRegistry::values);
    ClassDB::bind_method(D_METHOD("entries"), &NativeGuestRegistry::entries);
}

void NativeGuestRegistry::insert(int64_t guest_id, const Variant &guest_data) { guests[guest_id] = guest_data; }
Variant NativeGuestRegistry::find(int64_t guest_id) const { return guests.get(guest_id, Variant()); }
void NativeGuestRegistry::erase(int64_t guest_id) { guests.erase(guest_id); }
Array NativeGuestRegistry::values() const { return guests.values(); }
Dictionary NativeGuestRegistry::entries() const { return guests; }

} // namespace godot
