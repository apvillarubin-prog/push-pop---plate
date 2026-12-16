#include <array>
#include <cassert>
#include "adt/linked_list.h"

int main() {
    using namespace godot::tray_trail;
    std::array<Node, ROUTE_SIZE> route_nodes{};
    for (int node_index = 0; node_index < ROUTE_SIZE; ++node_index) {
        route_nodes[node_index].id = node_index;
        route_nodes[node_index].incoming = {-1, 0};
        route_nodes[node_index].outgoing = {1, 0};
        if (node_index + 1 < ROUTE_SIZE) {
            route_nodes[node_index].next = &route_nodes[node_index + 1];
        }
    }

    const auto complete_route = trace_route(&route_nodes.front(), &route_nodes.back());
    assert(!complete_route.empty() && complete_route.back() == &route_nodes.back());
    assert(edges_connect(route_nodes[2], route_nodes[3]));

    route_nodes[2].next = nullptr;
    assert(trace_route(&route_nodes.front(), &route_nodes.back()).empty());
    assert(trace_connected(&route_nodes.front()).size() == 3);

    // Swapped intermediate IDs and shorter variable-length chains reaching customer are valid.
    route_nodes[2].next = &route_nodes[3];
    std::swap(route_nodes[1].id, route_nodes[6].id);
    assert(edges_connect(route_nodes[0], route_nodes[1]) && edges_connect(route_nodes[5], route_nodes[6]));
    assert(trace_route(&route_nodes.front(), &route_nodes.back()).size() == ROUTE_SIZE);

    std::swap(route_nodes[1].id, route_nodes[6].id);
    route_nodes[1].next = &route_nodes.back();
    const auto shortcut_route = trace_route(&route_nodes.front(), &route_nodes.back());
    assert(shortcut_route.size() == 3 && shortcut_route.back() == &route_nodes.back());
    route_nodes[1].next = &route_nodes[2];

    // Cycles and outgoing links past the customer still fail.
    route_nodes[4].next = &route_nodes[2];
    assert(trace_route(&route_nodes.front(), &route_nodes.back()).empty());

    route_nodes[4].next = &route_nodes[5];
    route_nodes.back().next = &route_nodes[0];
    assert(trace_route(&route_nodes.front(), &route_nodes.back()).empty());
}
