#include "burger_layout.h"

#include "adt/queue.h"

#include <array>

namespace godot::burger_layout {

// Each base-N digit stores the tray index of one burger layer, smallest layer first.
std::vector<int> calculate_minimum_moves_per_state(int tray_count, const std::vector<bool> &is_required_layer) {
    const int layer_count = is_required_layer.size();
    std::array<int, 6> digit_place_values{};
    int total_state_count = 1;
    for (int layer_index = 0; layer_index < layer_count; ++layer_index) {
        digit_place_values[layer_index] = total_state_count;
        total_state_count *= tray_count;
    }

    std::vector<int> min_moves_to_solve(total_state_count, -1);
    kitchen::Queue<int> states_to_visit;
    for (int encoded_state = 0; encoded_state < total_state_count; ++encoded_state) {
        const int target_tray_index = encoded_state % tray_count; // The top bun is always required.
        bool is_solved_state = true;
        for (int layer_index = 1; layer_index < layer_count; ++layer_index) {
            const int layer_tray_index = (encoded_state / digit_place_values[layer_index]) % tray_count;
            if ((layer_tray_index == target_tray_index) != is_required_layer[layer_index]) {
                is_solved_state = false;
                break;
            }
        }
        if (is_solved_state) {
            min_moves_to_solve[encoded_state] = 0;
            states_to_visit.enqueue(encoded_state);
        }
    }
    while (!states_to_visit.empty()) {
        const int current_state = states_to_visit.front();
        states_to_visit.dequeue();
        std::array<int, 5> top_layer_on_tray;
        top_layer_on_tray.fill(layer_count);
        for (int layer_index = layer_count - 1; layer_index >= 0; --layer_index) {
            const int tray_index = (current_state / digit_place_values[layer_index]) % tray_count;
            top_layer_on_tray[tray_index] = layer_index;
        }
        for (int source_tray_index = 0; source_tray_index < tray_count; ++source_tray_index) {
            for (int destination_tray_index = 0; destination_tray_index < tray_count; ++destination_tray_index) {
                if (top_layer_on_tray[source_tray_index] >= top_layer_on_tray[destination_tray_index]) {
                    continue;
                }
                const int next_encoded_state = current_state +
                        (destination_tray_index - source_tray_index) * digit_place_values[top_layer_on_tray[source_tray_index]];
                if (min_moves_to_solve[next_encoded_state] < 0) {
                    min_moves_to_solve[next_encoded_state] = min_moves_to_solve[current_state] + 1;
                    states_to_visit.enqueue(next_encoded_state);
                }
            }
        }
    }
    return min_moves_to_solve;
}

} // namespace godot::burger_layout
