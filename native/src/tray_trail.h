#pragma once

#include <array>

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>

#include "adt/grid.h"
#include "adt/linked_list.h"

namespace godot {

class NativeTrayTrail : public RefCounted {
    GDCLASS(NativeTrayTrail, RefCounted)

    static constexpr int WIDTH = 4;
    std::array<tray_trail::Node, tray_trail::TILE_COUNT> nodes{};
    kitchen::Grid<tray_trail::Node *, WIDTH, WIDTH> grid{};
    Vector2i empty;
    bool ready = false;

    static bool on_board(Vector2i cell);

    tray_trail::Node *&at(Vector2i cell) { return grid(cell.x, cell.y); }

    void update_links();

protected:
    static void _bind_methods();

public:
    bool setup(int layout, int level = 0);

    bool slide(Vector2i cell);

    Vector2i empty_cell() const;

    Array tiles() const;

    PackedVector2Array solved_route() const;

    PackedVector2Array connected_cells() const;
};

} // namespace godot
