#pragma once

#include <bitset>
#include <vector>

#include <godot_cpp/variant/vector2i.hpp>

namespace godot::tray_trail {

struct Node {
    int id = -1;
    Vector2i cell;
    Vector2i incoming;
    Vector2i outgoing;
    Node *next = nullptr;
};

// IDs 0 through 8 are the required serving order. Plain floor tiles follow.
constexpr int ROUTE_SIZE = 9;
constexpr int TILE_COUNT = 15;

using Route = std::vector<const Node *>;

inline Route trace_connected(const Node *head) {
    std::bitset<TILE_COUNT> visited;
    Route path;
    path.reserve(TILE_COUNT);
    for (const Node *node = head; node != nullptr; node = node->next) {
        if (node->id < 0 || node->id >= TILE_COUNT || visited.test(node->id)) {
            break;
        }
        visited.set(node->id);
        path.push_back(node);
    }
    return path;
}

inline Route trace_route(const Node *head, const Node *customer) {
    Route path = trace_connected(head);
    if (path.empty() || path.back() != customer || customer->next) {
        return {};
    }
    return path;
}

inline bool edges_connect(const Node &from, const Node &to) {
    return from.outgoing != Vector2i() && to.incoming == -from.outgoing;
}

} // namespace godot::tray_trail
