#pragma once

#include <array>

namespace godot {

struct StationDifficulty {
    int trays;
    int layers;
    int min_moves;
    int max_moves;
    int min_extras;
    int max_extras;
    double golden;
    double lift_window;
    bool reset_toppings;
    double min_bin_interval;
    double max_bin_interval;
};

// Indexed by the existing zero-based day (Level 1 through Level 6).
inline constexpr std::array<StationDifficulty, 6> STATION_DIFFICULTY{{
    {5, 3, 2, 3, 0, 0, 4.0, 1.8, false, 0.0, 0.0},
    {5, 3, 3, 4, 0, 1, 4.0, 1.6, false, 0.0, 0.0},
    {4, 4, 4, 5, 1, 1, 3.8, 1.5, true, 0.0, 0.0},
    {4, 4, 5, 6, 1, 2, 3.8, 1.4, true, 0.0, 0.0},
    {3, 4, 6, 7, 1, 2, 3.6, 1.3, true, 3.0, 4.5},
    {3, 4, 8, 9, 1, 2, 3.6, 1.2, true, 2.5, 4.0},
}};

} // namespace godot
