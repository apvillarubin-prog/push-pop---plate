#pragma once

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/variant.hpp>

namespace kitchen {

// Godot's ordered hash table preserves the insertion order seen by scene code.
template <typename Key, typename Value>
class HashTable {
    godot::Dictionary items;

public:
    void insert(const Key &key, const Value &value) { items[key] = value; }
    Value find(const Key &key) const { return items.get(key, Value()); }
    void erase(const Key &key) { items.erase(key); }
    godot::Array values() const { return items.values(); }

    // Dictionary copies share storage, so existing scene consumers see live changes.
    godot::Dictionary shared_entries() const { return items; }
};

} // namespace kitchen
