#include "tray_trail.h"
#include "tray_layouts.h"
#include <algorithm>
#include <godot_cpp/variant/dictionary.hpp>

namespace godot {

bool NativeTrayTrail::is_cell_on_board(Vector2i grid_cell) {
    return decltype(grid)::contains(grid_cell.x, grid_cell.y);
}

void NativeTrayTrail::rebuild_tile_connections() {
    for (auto &tile_node : nodes) {
        tile_node.next = nullptr;
        Vector2i neighbor_cell = tile_node.cell + tile_node.outgoing;
        if (tile_node.outgoing != Vector2i() && is_cell_on_board(neighbor_cell)) {
            auto *neighbor_tile = tile_at_cell(neighbor_cell);
            if (neighbor_tile && tray_trail::edges_connect(tile_node, *neighbor_tile)) {
                tile_node.next = neighbor_tile;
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
    constexpr int customer_tile_index = tray_trail::ROUTE_SIZE - 1;
    const int difficulty_tier = std::clamp(level, 0, 5) / 2;
    const auto &level_preset = tray_trail::LEVEL_LAYOUTS[difficulty_tier * 4 + (layout & 3)];
    const auto index_to_board_cell = [layout](int flat_cell_index) {
        const int column = flat_cell_index % WIDTH;
        const int row = flat_cell_index / WIDTH;
        return Vector2i(layout & 4 ? WIDTH - 1 - column : column,
                        layout & 8 ? WIDTH - 1 - row : row);
    };
    grid.fill(nullptr);
    empty = index_to_board_cell(level_preset.hole);
    for (int route_index = 0; route_index < tray_trail::ROUTE_SIZE; ++route_index) {
        const Vector2i cell = index_to_board_cell(level_preset.route[route_index]);
        nodes[route_index] = {
            route_index,
            cell,
            route_index > 0 ? index_to_board_cell(level_preset.route[route_index - 1]) - cell : Vector2i(),
            route_index < customer_tile_index ? index_to_board_cell(level_preset.route[route_index + 1]) - cell : Vector2i()
        };
        tile_at_cell(cell) = &nodes[route_index];
    }
    int next_floor_tile_id = tray_trail::ROUTE_SIZE;
    for (int row = 0; row < WIDTH; ++row) {
        for (int column = 0; column < WIDTH; ++column) {
            const Vector2i cell(column, row);
            if (cell != empty && tile_at_cell(cell) == nullptr) {
                nodes[next_floor_tile_id] = {next_floor_tile_id, cell, {}, {}};
                tile_at_cell(cell) = &nodes[next_floor_tile_id++];
            }
        }
    }
    ready = true;
    rebuild_tile_connections();
    ready = !solved_route().is_empty();
    for (int scramble_index = 0; scramble_index < level_preset.slides && ready; ++scramble_index) {
        ready = slide(index_to_board_cell(level_preset.scramble[scramble_index]));
    }
    ready = ready && solved_route().is_empty();
    return ready;
}

bool NativeTrayTrail::slide(Vector2i cell) {
    if (!ready || !is_cell_on_board(cell) || empty.distance_squared_to(cell) != 1) {
        return false;
    }
    auto *tile_node = tile_at_cell(cell);
    if (!tile_node || tile_node->id == 0 || tile_node->id == tray_trail::ROUTE_SIZE - 1) {
        return false;
    }
    tile_at_cell(empty) = tile_node;
    tile_at_cell(cell) = nullptr;
    tile_node->cell = empty;
    empty = cell;
    rebuild_tile_connections();
    return true;
}

Vector2i NativeTrayTrail::empty_cell() const { return empty; }

Array NativeTrayTrail::tiles() const {
    Array tile_dictionaries;
    for (const auto &tile_node : nodes) {
        Dictionary tile_info;
        tile_info["id"] = tile_node.id;
        tile_info["cell"] = tile_node.cell;
        tile_info["incoming"] = tile_node.incoming;
        tile_info["outgoing"] = tile_node.outgoing;
        tile_info["kind"] = tile_node.id == 0 ? "chef" :
                tile_node.id == tray_trail::ROUTE_SIZE - 1 ? "customer" : "floor";
        tile_dictionaries.append(tile_info);
    }
    return tile_dictionaries;
}

PackedVector2Array NativeTrayTrail::solved_route() const {
    PackedVector2Array route_cells;
    if (ready) {
        const auto traced_nodes = tray_trail::trace_route(&nodes.front(), &nodes[tray_trail::ROUTE_SIZE - 1]);
        for (const auto *tile_node : traced_nodes) {
            route_cells.append(Vector2(tile_node->cell));
        }
    }
    return route_cells;
}

PackedVector2Array NativeTrayTrail::connected_cells() const {
    PackedVector2Array connected_board_cells;
    if (ready) {
        const auto traced_nodes = tray_trail::trace_connected(&nodes.front());
        for (const auto *tile_node : traced_nodes) {
            connected_board_cells.append(Vector2(tile_node->cell));
        }
    }
    return connected_board_cells;
}

} // namespace godot
