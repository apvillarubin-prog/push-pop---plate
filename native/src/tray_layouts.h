#pragma once

#include <array>

namespace godot::tray_trail {

struct Layout {
    std::array<int, 9> route;
    int hole;
    int slides;
    std::array<int, 9> scramble;
};

// Verified by breadth-first search with floor-only tiles treated as interchangeable.
// Each row starts from a solved route and gives the cells to slide into the hole.
inline constexpr std::array<Layout, 12> LEVEL_LAYOUTS{{
    // Levels 1-2
    {{0, 1, 2, 6, 5, 9, 10, 11, 15}, 8, 2, {9, 10}},
    {{0, 4, 8, 9, 5, 6, 10, 11, 15}, 2, 3, {6, 10, 11}},
    {{0, 1, 5, 4, 8, 12, 13, 14, 15}, 9, 2, {13, 12}},
    {{0, 4, 5, 6, 2, 3, 7, 11, 15}, 10, 3, {11, 7, 6}},
    // Levels 3-4
    {{0, 1, 2, 6, 5, 9, 10, 11, 15}, 3, 3, {2, 1, 5}},
    {{0, 4, 8, 9, 5, 6, 10, 11, 15}, 14, 4, {10, 9, 8, 4}},
    {{0, 1, 5, 4, 8, 12, 13, 14, 15}, 10, 5, {14, 13, 9, 10, 11}},
    {{0, 4, 5, 6, 2, 3, 7, 11, 15}, 10, 4, {6, 7, 3, 2}},
    // Levels 5-6
    {{0, 1, 2, 6, 5, 9, 10, 11, 15}, 4, 4, {5, 6, 2, 3}},
    {{0, 4, 8, 9, 5, 6, 10, 11, 15}, 14, 5, {10, 11, 7, 6, 5}},
    {{0, 1, 5, 4, 8, 12, 13, 14, 15}, 6, 6, {5, 1, 2, 6, 10, 14}},
    {{0, 4, 5, 6, 2, 3, 7, 11, 15}, 10, 6, {11, 7, 6, 2, 1, 5}},
}};

} // namespace godot::tray_trail
