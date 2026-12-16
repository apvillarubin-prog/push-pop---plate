#pragma once

#include <algorithm>
#include <array>
#include <cstddef>

namespace kitchen {

template <typename T, std::size_t Size>
class FixedArray {
    std::array<T, Size> slots{};

public:
    static constexpr int size() { return Size; }
    static bool contains(int index) { return index >= 0 && index < size(); }
    const T &operator[](int index) const { return slots[index]; }
    T &operator[](int index) { return slots[index]; }
    auto begin() const { return slots.begin(); }
    auto end() const { return slots.end(); }

    template <typename Predicate>
    int find_if(Predicate match) const {
        const auto slot = std::find_if(begin(), end(), match);
        return slot == end() ? -1 : static_cast<int>(slot - begin());
    }

    template <typename Predicate>
    int count_if(Predicate match) const {
        return static_cast<int>(std::count_if(begin(), end(), match));
    }
};

} // namespace kitchen
