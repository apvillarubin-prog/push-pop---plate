#pragma once

#include "adt/hash_table.h"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/color.hpp>
#include <godot_cpp/variant/dictionary.hpp>

namespace godot {

class NativeChefSkins : public RefCounted {
    GDCLASS(NativeChefSkins, RefCounted)

    struct Skin {
        String name, description, rarity, sprite, animations, method;
        int64_t price, required_day;
        Color tint;
        bool owned = false;
        bool unseen = false;
        String goal;
        int64_t target;
    };
    struct StringHash {
        size_t operator()(const String &id) const { return id.hash(); }
    };
    kitchen::HashTable<String, Skin, StringHash> skins;
    String equipped = "default";

    static Dictionary build_skin_dictionary(const String &skin_id, const Skin &skin_data);

protected:
    static void _bind_methods();

public:
    NativeChefSkins();
    bool register_skin(const String &id, const String &name, const String &description,
            const String &rarity, const String &sprite, const String &animations,
            const String &method, int64_t price, int64_t required_day, Color tint,
            const String &goal = "", int64_t target = 1);
    Dictionary reward_info(const String &id, const Dictionary &progress) const;
    bool claim_reward(const String &id, const Dictionary &progress);
    bool mark_seen(const String &id);
    Dictionary get_skin(const String &id) const;
    bool owns(const String &id) const;
    bool can_unlock(const String &id, int64_t balance, int64_t day) const;
    int64_t unlock(const String &id, int64_t balance, int64_t day);
    bool equip(const String &id);
    Dictionary current() const;
    Array list_skins(const String &rarity, int64_t ownership) const;
    double completion() const;
    Dictionary save_state() const;
    void restore(const Variant &state);
};

} // namespace godot
