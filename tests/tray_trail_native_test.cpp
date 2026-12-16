#include <array>
#include <cassert>
#include "adt/linked_list.h"

int main() {
    using namespace godot::tray_trail;
    std::array<Node, ROUTE_SIZE> nodes{};
    for (int i = 0; i < ROUTE_SIZE; ++i) {
        nodes[i].id = i;
        nodes[i].incoming = {-1, 0};
        nodes[i].outgoing = {1, 0};
        if (i + 1 < ROUTE_SIZE) {
            nodes[i].next = &nodes[i + 1];
        }
    }

    const auto full = trace_route(&nodes.front(), &nodes.back());
    assert(!full.empty() && full.back() == &nodes.back());
    assert(edges_connect(nodes[2], nodes[3]));

    nodes[2].next = nullptr;
    assert(trace_route(&nodes.front(), &nodes.back()).empty());
    assert(trace_connected(&nodes.front()).size() == 3);

    // Swapped intermediate IDs and shorter variable-length chains reaching customer are valid.
    nodes[2].next = &nodes[3];
    std::swap(nodes[1].id, nodes[6].id);
    assert(edges_connect(nodes[0], nodes[1]) && edges_connect(nodes[5], nodes[6]));
    assert(trace_route(&nodes.front(), &nodes.back()).size() == ROUTE_SIZE);

    std::swap(nodes[1].id, nodes[6].id);
    nodes[1].next = &nodes.back();
    const auto shortcut = trace_route(&nodes.front(), &nodes.back());
    assert(shortcut.size() == 3 && shortcut.back() == &nodes.back());
    nodes[1].next = &nodes[2];

    // Cycles and outgoing links past the customer still fail.
    nodes[4].next = &nodes[2];
    assert(trace_route(&nodes.front(), &nodes.back()).empty());

    nodes[4].next = &nodes[5];
    nodes.back().next = &nodes[0];
    assert(trace_route(&nodes.front(), &nodes.back()).empty());
}
