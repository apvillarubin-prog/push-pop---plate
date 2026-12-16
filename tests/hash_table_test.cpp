#include "adt/hash_table.h"

#include <cassert>
#include <string>

struct Collision {
    std::size_t operator()(int) const { return 1; }
};

int main() {
    kitchen::HashTable<int, std::string, Collision> table(0);
    assert(table.capacity() >= 2 && table.size() == 0 && table.load_factor() == 0);
    assert(!table.find(0) && !table.remove(0) && !table.update(0, "missing"));
    assert(table.insert(0, "zero"));
    auto *original = table.find(0);
    assert(!table.insert(0, "duplicate") && *original == "zero");
    for (int i = 1; i < 256; ++i) {
        assert(table.insert(i, std::to_string(i)));
        assert(table.load_factor() <= 0.75);
    }
    assert(table.capacity() == 512 && table.size() == 256 && table.load_factor() == 0.5);
    assert(table.find(0) == original && table.update(0, "0"));
    const auto copy = table;
    for (int i = 0; i < 256; ++i) assert(*copy.find(i) == std::to_string(i));
    for (int i : {0, 127, 255}) {
        assert(table.remove(i) && !table.contains(i) && !table.remove(i));
        assert(copy.contains(i));
    }
    int seen = 0;
    table.for_each([&](int key, const std::string &value) {
        assert(value == std::to_string(key));
        ++seen;
    });
    assert(seen == 253 && table.size() == 253);

    kitchen::HashTable<std::string, int> normal;
    for (int i = 0; i < 1000; ++i) assert(normal.insert(std::to_string(i), i));
    for (int i = 0; i < 1000; ++i) assert(*normal.find(std::to_string(i)) == i);
}
