#pragma once

#include <cstddef>
#include <functional>
#include <list>
#include <utility>
#include <vector>

namespace kitchen {

// Each bucket owns one collision chain. Splicing preserves pointers during growth.
template <typename Key, typename Value, typename Hash = std::hash<Key>>
class HashTable {
    using Chain = std::list<std::pair<Key, Value>>;
    std::vector<Chain> buckets;
    std::size_t count = 0;
    Hash hash;

    std::size_t index(const Key &key) const { return hash(key) % capacity(); }

    void grow() {
        std::vector<Chain> next(capacity() * 2);
        for (auto &chain : buckets) {
            while (!chain.empty()) {
                auto &target = next[hash(chain.front().first) % next.size()];
                target.splice(target.end(), chain, chain.begin());
            }
        }
        buckets.swap(next);
    }

public:
    explicit HashTable(std::size_t initial = 8, Hash hasher = Hash())
        : buckets(initial < 2 ? 2 : initial), hash(std::move(hasher)) {}

    std::size_t size() const { return count; }
    std::size_t capacity() const { return buckets.size(); }
    double load_factor() const { return static_cast<double>(count) / capacity(); }

    const Value *find(const Key &key) const {
        for (const auto &entry : buckets[index(key)]) {
            if (entry.first == key) return &entry.second;
        }
        return nullptr;
    }

    Value *find(const Key &key) {
        return const_cast<Value *>(std::as_const(*this).find(key));
    }

    bool contains(const Key &key) const { return find(key) != nullptr; }

    bool insert(const Key &key, const Value &value) {
        if (contains(key)) return false;
        if (count + 1 > capacity() * 3 / 4) grow();
        buckets[index(key)].emplace_back(key, value);
        ++count;
        return true;
    }

    bool update(const Key &key, const Value &value) {
        auto *stored = find(key);
        if (!stored) return false;
        *stored = value;
        return true;
    }

    bool remove(const Key &key) {
        auto &chain = buckets[index(key)];
        for (auto it = chain.begin(); it != chain.end(); ++it) {
            if (it->first == key) {
                chain.erase(it);
                --count;
                return true;
            }
        }
        return false;
    }

    template <typename Visitor>
    void for_each(Visitor visit) const {
        for (const auto &chain : buckets)
            for (const auto &entry : chain) visit(entry.first, entry.second);
    }
};

} // namespace kitchen
