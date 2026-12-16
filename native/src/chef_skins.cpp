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
    const String sprite_sheet_path = "res://assets/characters/new_chef.png";
    const String animation_frames_path = "res://assets/characters/new_chef.tres";
    register_skin("default", "Classic Pepper", "The original white jacket.", "Common",
            sprite_sheet_path, animation_frames_path, "default", 0, 1, Color(1, 1, 1));
    register_skin("mint", "Mint Pepper", "A cool mint uniform.", "Rare",
            sprite_sheet_path, animation_frames_path, "petot", 25, 1, Color(0.65, 1, 0.85));
    register_skin("berry", "Berry Pepper", "A berry-purple jacket.", "Epic",
            sprite_sheet_path, animation_frames_path, "milestone", 0, 3, Color(0.85, 0.65, 1));
    register_skin("gold", "Golden Pepper", "Golden colors for the final shift.", "Legendary",
            sprite_sheet_path, animation_frames_path, "petot", 100, 6, Color(1, 0.8, 0.4));
    register_skin("peach", "Peach Pepper", "A peach apron for your first delivery.", "Common",
            sprite_sheet_path, animation_frames_path, "milestone", 0, 1, Color(1, 0.74, 0.67), "delivery");
    register_skin("punch", "Punch Pepper", "A sky-blue jacket for a banana hero.", "Rare",
            sprite_sheet_path, animation_frames_path, "milestone", 0, 1, Color(0.58, 0.81, 1), "punch");
    register_skin("sunset", "Sunset Pepper", "A fiery orange coat for a star chef.", "Legendary",
            sprite_sheet_path, animation_frames_path, "milestone", 0, 1, Color(1, 0.52, 0.23), "stars", 12);
}

bool NativeChefSkins::register_skin(const String &skin_id, const String &name, const String &description,
        const String &rarity, const String &sprite, const String &animations,
        const String &method, int64_t price, int64_t required_day, Color tint,
        const String &goal, int64_t target) {
    if (skin_id.is_empty() || skin_id != skin_id.strip_edges() || name.strip_edges().is_empty() ||
            description.strip_edges().is_empty() || sprite.is_empty() || animations.is_empty() ||
            required_day < 1) return false;
    if (rarity != "Common" && rarity != "Rare" && rarity != "Epic" && rarity != "Legendary") return false;
    String progress_metric_key = goal;
    if (method != "milestone" && (!goal.is_empty() || target != 1)) return false;
    if (method == "default") {
        if (skin_id != "default" || price != 0) return false;
    } else if (method == "petot") {
        if (price <= 0) return false;
    } else if (method != "milestone" || price != 0) {
        return false;
    } else if (goal.is_empty()) {
        if (target != 1) return false;
        progress_metric_key = "day";
        target = required_day;
    } else if (required_day != 1 || target < 1 ||
            (goal != "stars" && !((goal == "delivery" || goal == "punch") && target == 1))) {
        return false;
    }
    return skins.insert(skin_id, {name, description, rarity, sprite, animations, method,
            price, required_day, tint, method == "default", false, progress_metric_key, target});
}

Dictionary NativeChefSkins::build_skin_dictionary(const String &skin_id, const Skin &skin_data) {
    Dictionary skin_dictionary;
    skin_dictionary["id"] = skin_id;
    skin_dictionary["name"] = skin_data.name;
    skin_dictionary["description"] = skin_data.description;
    skin_dictionary["rarity"] = skin_data.rarity;
    skin_dictionary["sprite"] = skin_data.sprite;
    skin_dictionary["animations"] = skin_data.animations;
    skin_dictionary["tint"] = skin_data.tint;
    skin_dictionary["price"] = skin_data.price;
    skin_dictionary["required_day"] = skin_data.required_day;
    skin_dictionary["method"] = skin_data.method;
    skin_dictionary["owned"] = skin_data.owned;
    skin_dictionary["is_new"] = skin_data.unseen;
    skin_dictionary["goal"] = skin_data.goal;
    skin_dictionary["target"] = skin_data.target;
    return skin_dictionary;
}

Dictionary NativeChefSkins::get_skin(const String &skin_id) const {
    const auto *skin_entry = skins.find(skin_id);
    return skin_entry ? build_skin_dictionary(skin_id, *skin_entry) : Dictionary();
}

bool NativeChefSkins::owns(const String &skin_id) const {
    const auto *skin_entry = skins.find(skin_id);
    return skin_entry && skin_entry->owned;
}

bool NativeChefSkins::can_unlock(const String &skin_id, int64_t balance, int64_t day) const {
    const auto *skin_entry = skins.find(skin_id);
    return skin_entry && skin_entry->method == "petot" && !skin_entry->owned &&
            day >= skin_entry->required_day && balance >= skin_entry->price;
}

// Return the new bank balance or -1 on failure. Session owns the wallet.
int64_t NativeChefSkins::unlock(const String &skin_id, int64_t balance, int64_t day) {
    if (!can_unlock(skin_id, balance, day)) return -1;
    auto *skin_entry = skins.find(skin_id);
    skin_entry->owned = true;
    skin_entry->unseen = true;
    return balance - skin_entry->price;
}

Dictionary NativeChefSkins::reward_info(const String &skin_id, const Dictionary &progress) const {
    const auto *skin_entry = skins.find(skin_id);
    if (!skin_entry || skin_entry->method != "milestone") return Dictionary();
    const Variant raw_progress_value = progress.get(skin_entry->goal, 0);
    int64_t clamped_progress = raw_progress_value.get_type() == Variant::INT ? int64_t(raw_progress_value) : 0;
    if (clamped_progress < 0) clamped_progress = 0;
    if (clamped_progress > skin_entry->target) clamped_progress = skin_entry->target;
    Dictionary reward_dictionary = build_skin_dictionary(skin_id, *skin_entry);
    reward_dictionary["progress"] = clamped_progress;
    reward_dictionary["ready"] = !skin_entry->owned && clamped_progress == skin_entry->target;
    return reward_dictionary;
}

bool NativeChefSkins::claim_reward(const String &skin_id, const Dictionary &progress) {
    if (!bool(reward_info(skin_id, progress).get("ready", false))) return false;
    auto *skin_entry = skins.find(skin_id);
    skin_entry->owned = true;
    skin_entry->unseen = true;
    return true;
}

bool NativeChefSkins::mark_seen(const String &skin_id) {
    auto *skin_entry = skins.find(skin_id);
    if (!skin_entry || !skin_entry->unseen) return false;
    skin_entry->unseen = false;
    return true;
}

bool NativeChefSkins::equip(const String &skin_id) {
    if (!owns(skin_id)) return false;
    equipped = skin_id;
    return true;
}

Dictionary NativeChefSkins::current() const { return get_skin(equipped); }

Array NativeChefSkins::list_skins(const String &rarity, int64_t ownership) const {
    Array matching_skin_ids;
    skins.for_each([&](const String &skin_id, const Skin &skin_data) {
        if ((rarity.is_empty() || rarity == skin_data.rarity) &&
                (ownership == -1 || ownership == int64_t(skin_data.owned))) {
            matching_skin_ids.append(skin_id);
        }
    });
    matching_skin_ids.sort();
    Array matching_skins;
    for (int64_t list_index = 0; list_index < matching_skin_ids.size(); ++list_index) {
        matching_skins.append(get_skin(matching_skin_ids[list_index]));
    }
    return matching_skins;
}

double NativeChefSkins::completion() const {
    size_t owned_count = 0;
    skins.for_each([&](const String &, const Skin &skin_data) { owned_count += skin_data.owned; });
    return double(owned_count) / skins.size();
}

Dictionary NativeChefSkins::save_state() const {
    Array owned_skin_ids, unseen_skin_ids;
    skins.for_each([&](const String &skin_id, const Skin &skin_data) {
        if (skin_data.owned) owned_skin_ids.append(skin_id);
        if (skin_data.unseen) unseen_skin_ids.append(skin_id);
    });
    Dictionary state;
    state["owned"] = owned_skin_ids;
    state["unseen"] = unseen_skin_ids;
    state["equipped"] = equipped;
    return state;
}

void NativeChefSkins::restore(const Variant &state) {
    equipped = "default";
    skins.for_each([&](const String &skin_id, const Skin &) {
        auto *skin_entry = skins.find(skin_id);
        skin_entry->owned = skin_id == equipped;
        skin_entry->unseen = false;
    });
    if (state.get_type() != Variant::DICTIONARY) return;
    const Dictionary saved_state_dict = state;
    const Variant raw_owned_ids = saved_state_dict.get("owned", Variant());
    if (raw_owned_ids.get_type() == Variant::ARRAY) {
        const Array skin_id_list = raw_owned_ids;
        for (int64_t list_index = 0; list_index < skin_id_list.size(); ++list_index) {
            if (skin_id_list[list_index].get_type() != Variant::STRING) continue;
            if (auto *skin_entry = skins.find(skin_id_list[list_index])) skin_entry->owned = true;
        }
    }
    const Variant raw_unseen_ids = saved_state_dict.get("unseen", Variant());
    if (raw_unseen_ids.get_type() == Variant::ARRAY) {
        const Array skin_id_list = raw_unseen_ids;
        for (int64_t list_index = 0; list_index < skin_id_list.size(); ++list_index) {
            if (skin_id_list[list_index].get_type() != Variant::STRING) continue;
            auto *skin_entry = skins.find(skin_id_list[list_index]);
            if (skin_entry && skin_entry->owned && skin_entry->method != "default") skin_entry->unseen = true;
        }
    }
    const Variant raw_equipped_id = saved_state_dict.get("equipped", Variant());
    if (raw_equipped_id.get_type() == Variant::STRING) equip(raw_equipped_id);
}

} // namespace godot
