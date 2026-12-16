#include "adt/hash_table.h"

#include <cassert>
#include <string>

struct ConstantCollisionHasher {
    std::size_t operator()(int) const { return 1; }
};

int main() {
    kitchen::HashTable<int, std::string, ConstantCollisionHasher> collision_table(0);
    assert(collision_table.capacity() >= 2 && collision_table.size() == 0 && collision_table.load_factor() == 0);
    assert(!collision_table.find(0) && !collision_table.remove(0) && !collision_table.update(0, "missing"));
    assert(collision_table.insert(0, "zero"));
    auto *original_value_ptr = collision_table.find(0);
    assert(!collision_table.insert(0, "duplicate") && *original_value_ptr == "zero");
    for (int key_index = 1; key_index < 256; ++key_index) {
        assert(collision_table.insert(key_index, std::to_string(key_index)));
        assert(collision_table.load_factor() <= 0.75);
    }
    assert(collision_table.capacity() == 512 && collision_table.size() == 256 && collision_table.load_factor() == 0.5);
    assert(collision_table.find(0) == original_value_ptr && collision_table.update(0, "0"));
    const auto copied_table = collision_table;
    for (int key_index = 0; key_index < 256; ++key_index) {
        assert(*copied_table.find(key_index) == std::to_string(key_index));
    }
    for (int key_to_remove : {0, 127, 255}) {
        assert(collision_table.remove(key_to_remove) && !collision_table.contains(key_to_remove) &&
               !collision_table.remove(key_to_remove));
        assert(copied_table.contains(key_to_remove));
    }
    int visited_entry_count = 0;
    collision_table.for_each([&](int key, const std::string &value) {
        assert(value == std::to_string(key));
        ++visited_entry_count;
    });
    assert(visited_entry_count == 253 && collision_table.size() == 253);

    kitchen::HashTable<std::string, int> string_to_int_table;
    for (int key_index = 0; key_index < 1000; ++key_index) {
        assert(string_to_int_table.insert(std::to_string(key_index), key_index));
    }
    for (int key_index = 0; key_index < 1000; ++key_index) {
        assert(*string_to_int_table.find(std::to_string(key_index)) == key_index);
    }
}
