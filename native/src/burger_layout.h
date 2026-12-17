#pragma once

#include <vector>

namespace godot::burger_layout {

std::vector<int> calculate_minimum_moves_per_state(int tray_count, const std::vector<bool> &is_required_layer);

} // namespace godot::burger_layout
