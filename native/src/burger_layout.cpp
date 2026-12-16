#include "burger_layout.h"

#include "adt/queue.h"

#include <array>

namespace godot::burger_layout {

// Each base-N digit stores the tray of one layer, smallest layer first.
std::vector<int> distances(int trays, const std::vector<bool> &required) {
    const int layers = required.size();
    std::array<int, 6> place{};
    int size = 1;
    for (int layer = 0; layer < layers; ++layer) {
        place[layer] = size;
        size *= trays;
    }

    std::vector<int> distance(size, -1);
    kitchen::Queue<int> pending;
    for (int state = 0; state < size; ++state) {
        const int tray = state % trays; // The top bun is always required.
        bool solved = true;
        for (int layer = 1; layer < layers; ++layer) {
            if (((state / place[layer]) % trays == tray) != required[layer]) {
                solved = false;
                break;
            }
        }
        if (solved) {
            distance[state] = 0;
            pending.enqueue(state);
        }
    }
    while (!pending.empty()) {
        const int state = pending.front();
        pending.dequeue();
        std::array<int, 5> top;
        top.fill(layers);
        for (int layer = layers - 1; layer >= 0; --layer) {
            top[(state / place[layer]) % trays] = layer;
        }
        for (int from = 0; from < trays; ++from) {
            for (int to = 0; to < trays; ++to) {
                if (top[from] >= top[to]) {
                    continue;
                }
                const int next = state + (to - from) * place[top[from]];
                if (distance[next] < 0) {
                    distance[next] = distance[state] + 1;
                    pending.enqueue(next);
                }
            }
        }
    }
    return distance;
}

} // namespace godot::burger_layout
