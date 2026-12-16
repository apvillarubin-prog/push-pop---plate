#pragma once

#include <vector>

namespace kitchen {
class CleaningTree {
    struct Spot {
        int parent;
        int depth;
        int dirty_children = 0;
        bool dirty = true;
    };
    std::vector<Spot> spots;

public:
    bool add(int parent) {
        if (spots.empty() ? parent != -1 : parent < 0 || parent >= static_cast<int>(spots.size())) {
            return false;
        }
        if (parent >= 0) {
            if (!spots[parent].dirty) {
                return false;
            }
            ++spots[parent].dirty_children;
        }
        spots.push_back({parent, parent < 0 ? 0 : spots[parent].depth + 1});
        return true;
    }

    bool is_dirty(int id) const {
        return id >= 0 && id < static_cast<int>(spots.size()) && spots[id].dirty;
    }

    int depth(int id) const {
        return id >= 0 && id < static_cast<int>(spots.size()) ? spots[id].depth : -1;
    }

    bool clean(int id) {
        if (!is_dirty(id) || spots[id].dirty_children != 0) {
            return false;
        }
        auto &spot = spots[id];
        spot.dirty = false;
        if (spot.parent >= 0) {
            --spots[spot.parent].dirty_children;
        }
        return true;
    }

    bool complete() const { return !spots.empty() && !spots.front().dirty; }
};
}
