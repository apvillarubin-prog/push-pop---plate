#include "tray_trail.h"
#include "tray_layouts.h"
#include <algorithm>
#include <godot_cpp/variant/dictionary.hpp>

namespace godot {

bool NativeTrayTrail::on_board(Vector2i cell) {
    return decltype(grid)::contains(cell.x, cell.y);
}

void NativeTrayTrail::update_links() {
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

void NativeTrayTrail::_bind_methods() {
    ClassDB::bind_method(D_METHOD("setup", "layout", "level"), &NativeTrayTrail::setup, DEFVAL(0));
    ClassDB::bind_method(D_METHOD("slide", "cell"), &NativeTrayTrail::slide);
    ClassDB::bind_method(D_METHOD("tiles"), &NativeTrayTrail::tiles);
    ClassDB::bind_method(D_METHOD("empty_cell"), &NativeTrayTrail::empty_cell);
    ClassDB::bind_method(D_METHOD("solved_route"), &NativeTrayTrail::solved_route);
    ClassDB::bind_method(D_METHOD("connected_cells"), &NativeTrayTrail::connected_cells);
}

bool NativeTrayTrail::setup(int layout, int level) {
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

bool NativeTrayTrail::slide(Vector2i cell) {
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

Vector2i NativeTrayTrail::empty_cell() const { return empty; }

Array NativeTrayTrail::tiles() const {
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

PackedVector2Array NativeTrayTrail::solved_route() const {
    PackedVector2Array cells;
    if (ready) {
        const auto path = tray_trail::trace_route(&nodes.front(), &nodes[tray_trail::ROUTE_SIZE - 1]);
        for (const auto *node : path) {
            cells.append(Vector2(node->cell));
        }
    }
    return cells;
}

PackedVector2Array NativeTrayTrail::connected_cells() const {
    PackedVector2Array cells;
    if (ready) {
        const auto path = tray_trail::trace_connected(&nodes.front());
        for (const auto *node : path) {
            cells.append(Vector2(node->cell));
        }
    }
    return cells;
}

} // namespace godot
