#include "chef_skins.h"

#include <godot_cpp/core/class_db.hpp>

namespace godot {

void NativeChefSkins::_bind_methods() {
    ClassDB::bind_method(D_METHOD("register_skin", "id", "name", "description", "rarity",
            "sprite", "animations", "method", "price", "required_day", "tint", "goal", "target"),
            &NativeChefSkins::register_skin, DEFVAL(""), DEFVAL(1));
    ClassDB::bind_method(D_METHOD("reward_info", "id", "progress"), &NativeChefSkins::reward_info);
    ClassDB::bind_method(D_METHOD("claim_reward", "id", "progress"), &NativeChefSkins::claim_reward);
    ClassDB::bind_method(D_METHOD("mark_seen", "id"), &NativeChefSkins::mark_seen);
    ClassDB::bind_method(D_METHOD("get_skin", "id"), &NativeChefSkins::get_skin);
    ClassDB::bind_method(D_METHOD("owns", "id"), &NativeChefSkins::owns);
    ClassDB::bind_method(D_METHOD("can_unlock", "id", "balance", "day"), &NativeChefSkins::can_unlock);
    ClassDB::bind_method(D_METHOD("unlock", "id", "balance", "day"), &NativeChefSkins::unlock);
    ClassDB::bind_method(D_METHOD("equip", "id"), &NativeChefSkins::equip);
    ClassDB::bind_method(D_METHOD("current"), &NativeChefSkins::current);
    ClassDB::bind_method(D_METHOD("list_skins", "rarity", "ownership"), &NativeChefSkins::list_skins, DEFVAL(""), DEFVAL(-1));
    ClassDB::bind_method(D_METHOD("completion"), &NativeChefSkins::completion);
    ClassDB::bind_method(D_METHOD("save_state"), &NativeChefSkins::save_state);
    ClassDB::bind_method(D_METHOD("restore", "state"), &NativeChefSkins::restore);
}

NativeChefSkins::NativeChefSkins() {
    const String sprite = "res://assets/characters/new_chef.png";
    const String frames = "res://assets/characters/new_chef.tres";
    register_skin("default", "Classic Pepper", "The original white jacket.", "Common",
            sprite, frames, "default", 0, 1, Color(1, 1, 1));
    register_skin("mint", "Mint Pepper", "A cool mint uniform.", "Rare",
            sprite, frames, "petot", 25, 1, Color(0.65, 1, 0.85));
    register_skin("berry", "Berry Pepper", "A berry-purple jacket.", "Epic",
            sprite, frames, "milestone", 0, 3, Color(0.85, 0.65, 1));
    register_skin("gold", "Golden Pepper", "Golden colors for the final shift.", "Legendary",
            sprite, frames, "petot", 100, 6, Color(1, 0.8, 0.4));
    register_skin("peach", "Peach Pepper", "A peach apron for your first delivery.", "Common",
            sprite, frames, "milestone", 0, 1, Color(1, 0.74, 0.67), "delivery");
    register_skin("punch", "Punch Pepper", "A sky-blue jacket for a banana hero.", "Rare",
            sprite, frames, "milestone", 0, 1, Color(0.58, 0.81, 1), "punch");
    register_skin("sunset", "Sunset Pepper", "A fiery orange coat for a star chef.", "Legendary",
            sprite, frames, "milestone", 0, 1, Color(1, 0.52, 0.23), "stars", 12);
}

bool NativeChefSkins::register_skin(const String &id, const String &name, const String &description,
        const String &rarity, const String &sprite, const String &animations,
        const String &method, int64_t price, int64_t required_day, Color tint,
        const String &goal, int64_t target) {
    if (id.is_empty() || id != id.strip_edges() || name.strip_edges().is_empty() ||
            description.strip_edges().is_empty() || sprite.is_empty() || animations.is_empty() ||
            required_day < 1) return false;
    if (rarity != "Common" && rarity != "Rare" && rarity != "Epic" && rarity != "Legendary") return false;
    String metric = goal;
    if (method != "milestone" && (!goal.is_empty() || target != 1)) return false;
    if (method == "default") {
        if (id != "default" || price != 0) return false;
    } else if (method == "petot") {
        if (price <= 0) return false;
    } else if (method != "milestone" || price != 0) {
        return false;
    } else if (goal.is_empty()) {
        if (target != 1) return false;
        metric = "day";
        target = required_day;
    } else if (required_day != 1 || target < 1 ||
            (goal != "stars" && !((goal == "delivery" || goal == "punch") && target == 1))) {
        return false;
    }
    return skins.insert(id, {name, description, rarity, sprite, animations, method,
            price, required_day, tint, method == "default", false, metric, target});
}

Dictionary NativeChefSkins::describe(const String &id, const Skin &skin) {
    Dictionary result;
    result["id"] = id;
    result["name"] = skin.name;
    result["description"] = skin.description;
    result["rarity"] = skin.rarity;
    result["sprite"] = skin.sprite;
    result["animations"] = skin.animations;
    result["tint"] = skin.tint;
    result["price"] = skin.price;
    result["required_day"] = skin.required_day;
    result["method"] = skin.method;
    result["owned"] = skin.owned;
    result["is_new"] = skin.unseen;
    result["goal"] = skin.goal;
    result["target"] = skin.target;
    return result;
}

Dictionary NativeChefSkins::get_skin(const String &id) const {
    const auto *skin = skins.find(id);
    return skin ? describe(id, *skin) : Dictionary();
}

bool NativeChefSkins::owns(const String &id) const {
    const auto *skin = skins.find(id);
    return skin && skin->owned;
}

bool NativeChefSkins::can_unlock(const String &id, int64_t balance, int64_t day) const {
    const auto *skin = skins.find(id);
    return skin && skin->method == "petot" && !skin->owned &&
            day >= skin->required_day && balance >= skin->price;
}

// Return the new bank balance or -1 on failure. Session owns the wallet.
int64_t NativeChefSkins::unlock(const String &id, int64_t balance, int64_t day) {
    if (!can_unlock(id, balance, day)) return -1;
    auto *skin = skins.find(id);
    skin->owned = true;
    skin->unseen = true;
    return balance - skin->price;
}

Dictionary NativeChefSkins::reward_info(const String &id, const Dictionary &progress) const {
    const auto *skin = skins.find(id);
    if (!skin || skin->method != "milestone") return Dictionary();
    const Variant value = progress.get(skin->goal, 0);
    int64_t current = value.get_type() == Variant::INT ? int64_t(value) : 0;
    if (current < 0) current = 0;
    if (current > skin->target) current = skin->target;
    Dictionary info = describe(id, *skin);
    info["progress"] = current;
    info["ready"] = !skin->owned && current == skin->target;
    return info;
}

bool NativeChefSkins::claim_reward(const String &id, const Dictionary &progress) {
    if (!bool(reward_info(id, progress).get("ready", false))) return false;
    auto *skin = skins.find(id);
    skin->owned = true;
    skin->unseen = true;
    return true;
}

bool NativeChefSkins::mark_seen(const String &id) {
    auto *skin = skins.find(id);
    if (!skin || !skin->unseen) return false;
    skin->unseen = false;
    return true;
}

bool NativeChefSkins::equip(const String &id) {
    if (!owns(id)) return false;
    equipped = id;
    return true;
}

Dictionary NativeChefSkins::current() const { return get_skin(equipped); }

Array NativeChefSkins::list_skins(const String &rarity, int64_t ownership) const {
    Array ids;
    skins.for_each([&](const String &id, const Skin &skin) {
        if ((rarity.is_empty() || rarity == skin.rarity) &&
                (ownership == -1 || ownership == int64_t(skin.owned))) ids.append(id);
    });
    ids.sort();
    Array result;
    for (int64_t i = 0; i < ids.size(); ++i) result.append(get_skin(ids[i]));
    return result;
}

double NativeChefSkins::completion() const {
    size_t owned = 0;
    skins.for_each([&](const String &, const Skin &skin) { owned += skin.owned; });
    return double(owned) / skins.size();
}

Dictionary NativeChefSkins::save_state() const {
    Array owned, unseen;
    skins.for_each([&](const String &id, const Skin &skin) {
        if (skin.owned) owned.append(id);
        if (skin.unseen) unseen.append(id);
    });
    Dictionary state;
    state["owned"] = owned;
    state["unseen"] = unseen;
    state["equipped"] = equipped;
    return state;
}

void NativeChefSkins::restore(const Variant &state) {
    equipped = "default";
    skins.for_each([&](const String &id, const Skin &) {
        auto *skin = skins.find(id);
        skin->owned = id == equipped;
        skin->unseen = false;
    });
    if (state.get_type() != Variant::DICTIONARY) return;
    const Dictionary data = state;
    const Variant owned = data.get("owned", Variant());
    if (owned.get_type() == Variant::ARRAY) {
        const Array ids = owned;
        for (int64_t i = 0; i < ids.size(); ++i) {
            if (ids[i].get_type() != Variant::STRING) continue;
            if (auto *skin = skins.find(ids[i])) skin->owned = true;
        }
    }
    const Variant unseen = data.get("unseen", Variant());
    if (unseen.get_type() == Variant::ARRAY) {
        const Array ids = unseen;
        for (int64_t i = 0; i < ids.size(); ++i) {
            if (ids[i].get_type() != Variant::STRING) continue;
            auto *skin = skins.find(ids[i]);
            if (skin && skin->owned && skin->method != "default") skin->unseen = true;
        }
    }
    const Variant selected = data.get("equipped", Variant());
    if (selected.get_type() == Variant::STRING) equip(selected);
}

} // namespace godot
