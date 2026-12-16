#pragma once

#include <algorithm>
#include <array>
#include <bitset>
#include <vector>

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>

#include "tray_layouts.h"

namespace godot {
namespace tray_trail {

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

inline Route trace_route(const Node *head, const Node *customer) {
    std::bitset<TILE_COUNT> visited;
    Route path;
    path.reserve(TILE_COUNT);
    for (const Node *node = head; node != nullptr; node = node->next) {
        if (node->id < 0 || node->id >= TILE_COUNT || visited.test(node->id)
                || static_cast<int>(path.size()) >= TILE_COUNT) {
            return {};
        }
        visited.set(node->id);
        path.push_back(node);
        if (node == customer) {
            return !node->next ? path : Route{};
        }
    }
    return {};
}

inline Route trace_connected(const Node *head) {
    std::bitset<TILE_COUNT> visited;
    Route path;
    path.reserve(TILE_COUNT);
    for (const Node *node = head; node != nullptr; node = node->next) {
        if (node->id < 0 || node->id >= TILE_COUNT || visited.test(node->id)
                || static_cast<int>(path.size()) >= TILE_COUNT) {
            break;
        }
        visited.set(node->id);
        path.push_back(node);
    }
    return path;
}

inline bool edges_connect(const Node &from, const Node &to) {
    return from.outgoing != Vector2i() && to.incoming == -from.outgoing;
}

} // namespace tray_trail

class NativeTrayTrail : public RefCounted {
    GDCLASS(NativeTrayTrail, RefCounted)

    static constexpr int WIDTH = 4;
    std::array<tray_trail::Node, tray_trail::TILE_COUNT> nodes{};
    std::array<tray_trail::Node *, WIDTH * WIDTH> grid{};
    Vector2i empty;
    bool ready = false;

    static bool on_board(Vector2i cell) {
        return cell.x >= 0 && cell.x < WIDTH && cell.y >= 0 && cell.y < WIDTH;
    }

    tray_trail::Node *&at(Vector2i cell) { return grid[cell.y * WIDTH + cell.x]; }

    void update_links() {
        for (auto &node : nodes) {
            node.next = nullptr;
            Vector2i neighbor = node.cell + node.outgoing;
            if (node.outgoing != Vector2i() && on_board(neighbor)) {
                auto *candidate = at(neighbor);
                if (candidate && tray_trail::edges_connect(node, *candidate)) {
                    node.next = candidate;
                }
            }
        }
    }

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("setup", "layout", "level"), &NativeTrayTrail::setup, DEFVAL(0));
        ClassDB::bind_method(D_METHOD("slide", "cell"), &NativeTrayTrail::slide);
        ClassDB::bind_method(D_METHOD("tiles"), &NativeTrayTrail::tiles);
        ClassDB::bind_method(D_METHOD("empty_cell"), &NativeTrayTrail::empty_cell);
        ClassDB::bind_method(D_METHOD("solved_route"), &NativeTrayTrail::solved_route);
        ClassDB::bind_method(D_METHOD("connected_cells"), &NativeTrayTrail::connected_cells);
    }

public:
    bool setup(int layout, int level = 0) {
        constexpr int finish = tray_trail::ROUTE_SIZE - 1;
        const int tier = std::clamp(level, 0, 5) / 2;
        const auto &preset = tray_trail::LEVEL_LAYOUTS[tier * 4 + (layout & 3)];
        const auto from_index = [layout](int index) {
            const int x = index % WIDTH;
            const int y = index / WIDTH;
            return Vector2i(layout & 4 ? WIDTH - 1 - x : x,
                            layout & 8 ? WIDTH - 1 - y : y);
        };
        grid.fill(nullptr);
        empty = from_index(preset.hole);
        for (int i = 0; i < tray_trail::ROUTE_SIZE; ++i) {
            const Vector2i cell = from_index(preset.route[i]);
            nodes[i] = {i, cell, i > 0 ? from_index(preset.route[i - 1]) - cell : Vector2i(),
                        i < finish ? from_index(preset.route[i + 1]) - cell : Vector2i()};
            at(cell) = &nodes[i];
        }
        int id = tray_trail::ROUTE_SIZE;
        for (int y = 0; y < WIDTH; ++y) {
            for (int x = 0; x < WIDTH; ++x) {
                const Vector2i cell(x, y);
                if (cell != empty && at(cell) == nullptr) {
                    nodes[id] = {id, cell, {}, {}};
                    at(cell) = &nodes[id++];
                }
            }
        }
        ready = true;
        update_links();
        ready = !solved_route().is_empty();
        for (int i = 0; i < preset.slides && ready; ++i) {
            ready = slide(from_index(preset.scramble[i]));
        }
        ready = ready && solved_route().is_empty();
        return ready;
    }

    bool slide(Vector2i cell) {
        if (!ready || !on_board(cell) || empty.distance_squared_to(cell) != 1) {
            return false;
        }
        auto *node = at(cell);
        if (!node || node->id == 0 || node->id == tray_trail::ROUTE_SIZE - 1) {
            return false;
        }
        at(empty) = node;
        at(cell) = nullptr;
        node->cell = empty;
        empty = cell;
        update_links();
        return true;
    }

    Vector2i empty_cell() const { return empty; }

    Array tiles() const {
        Array result;
        for (const auto &node : nodes) {
            Dictionary tile;
            tile["id"] = node.id;
            tile["cell"] = node.cell;
            tile["incoming"] = node.incoming;
            tile["outgoing"] = node.outgoing;
            tile["kind"] = node.id == 0 ? "chef" :
                    node.id == tray_trail::ROUTE_SIZE - 1 ? "customer" : "floor";
            result.append(tile);
        }
        return result;
    }

    PackedVector2Array solved_route() const {
        PackedVector2Array cells;
        if (ready) {
            const auto path = tray_trail::trace_route(&nodes.front(), &nodes[tray_trail::ROUTE_SIZE - 1]);
            for (const auto *node : path) {
                cells.append(Vector2(node->cell));
            }
        }
        return cells;
    }

    PackedVector2Array connected_cells() const {
        PackedVector2Array cells;
        if (ready) {
            const auto path = tray_trail::trace_connected(&nodes.front());
            for (const auto *node : path) {
                cells.append(Vector2(node->cell));
            }
        }
        return cells;
    }
};

} // namespace godot
