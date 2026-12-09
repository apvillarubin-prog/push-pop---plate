#include <cassert>
#include "tray_trail.h"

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

    assert(trace_route(&nodes.front(), &nodes.back()).back() == &nodes.back());
    assert(edges_connect(nodes[2], nodes[3]));

    nodes[2].next = nullptr;
    assert(trace_route(&nodes.front(), &nodes.back()).front() == nullptr);

    // The arrows still join in the same physical sequence, but the ID order is illegal.
    nodes[2].next = &nodes[3];
    std::swap(nodes[1].id, nodes[6].id);
    assert(edges_connect(nodes[0], nodes[1]) && edges_connect(nodes[5], nodes[6]));
    assert(trace_route(&nodes.front(), &nodes.back()).front() == nullptr);

    std::swap(nodes[1].id, nodes[6].id);
    nodes[4].next = &nodes[2];
    assert(trace_route(&nodes.front(), &nodes.back()).front() == nullptr);

    nodes[4].next = &nodes[5];
    nodes.back().next = &nodes[0];
    assert(trace_route(&nodes.front(), &nodes.back()).front() == nullptr);
}
