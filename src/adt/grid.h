#pragma once

#include <array>
#include <cstddef>

namespace kitchen {

template <typename T, int Width, int Height>
class Grid {
    std::array<T, static_cast<std::size_t>(Width) * Height> cells{};

public:
    static bool contains(int x, int y) {
        return x >= 0 && x < Width && y >= 0 && y < Height;
    }

    T &operator()(int x, int y) { return cells[y * Width + x]; }
    const T &operator()(int x, int y) const { return cells[y * Width + x]; }
    void fill(const T &value) { cells.fill(value); }
};

} // namespace kitchen
