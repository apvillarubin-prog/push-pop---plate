#pragma once

#include <array>

#include "kitchen_adt.h"
#include <godot_cpp/variant/dictionary.hpp>

namespace godot {

class NativeCookingJob : public RefCounted {
    GDCLASS(NativeCookingJob, RefCounted)

    String dish;
    std::array<Ref<IngredientStack>, 3> stacks;
    TypedArray<int64_t> goal;
    Ref<KitchenQueue> baskets;
    Ref<KitchenQueue> belt;
    Array recipes;
    Dictionary requirements;
    Array allowed_toppings;
    int64_t batch_count = 2;
    int64_t coated = 0;
    int64_t loaded = 0;
    int64_t lifted = 0;
    int64_t baked = 0;
    double fry_seconds = 0.0;
    double gold_window = 0.0;
    double bake_seconds = 0.0;
    double oven_left = 0.0;
    String baking;
    bool quality = true;
    bool finished = false;

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("setup", "food", "batch", "cook", "window",
                "bake", "layer_count", "rotation", "pizza_recipes", "toppings"), &NativeCookingJob::setup);
        ClassDB::bind_method(D_METHOD("can_move", "source", "dest"), &NativeCookingJob::can_move);
        ClassDB::bind_method(D_METHOD("transfer", "source", "dest"), &NativeCookingJob::transfer);
        ClassDB::bind_method(D_METHOD("coat"), &NativeCookingJob::coat);
        ClassDB::bind_method(D_METHOD("load_basket", "now"), &NativeCookingJob::load_basket);
        ClassDB::bind_method(D_METHOD("cooking_state", "basket", "now"), &NativeCookingJob::cooking_state);
        ClassDB::bind_method(D_METHOD("lift", "now"), &NativeCookingJob::lift);
        ClassDB::bind_method(D_METHOD("toggle_topping", "ingredient"), &NativeCookingJob::toggle_topping);
        ClassDB::bind_method(D_METHOD("bake_front"), &NativeCookingJob::bake_front);
        ClassDB::bind_method(D_METHOD("tick", "delta"), &NativeCookingJob::tick);

        // Station scripts read these properties to render the current job.
#define BIND_STATE(type, field) \
        ClassDB::bind_method(D_METHOD("get_" #field), &NativeCookingJob::get_##field); \
        ADD_PROPERTY(PropertyInfo(Variant::type, #field), "", "get_" #field)
        BIND_STATE(STRING, dish);
        BIND_STATE(ARRAY, stacks);
        BIND_STATE(ARRAY, goal);
        BIND_STATE(OBJECT, baskets);
        BIND_STATE(OBJECT, belt);
        BIND_STATE(ARRAY, recipes);
        BIND_STATE(INT, batch_count);
        BIND_STATE(INT, coated);
        BIND_STATE(INT, loaded);
        BIND_STATE(INT, lifted);
        BIND_STATE(INT, baked);
        BIND_STATE(FLOAT, fry_seconds);
        BIND_STATE(FLOAT, gold_window);
        BIND_STATE(FLOAT, bake_seconds);
        BIND_STATE(FLOAT, oven_left);
        BIND_STATE(STRING, baking);
        BIND_STATE(BOOL, quality);
        BIND_STATE(BOOL, finished);
#undef BIND_STATE
    }

public:
    void setup(const String &food, int64_t batch, double cook, double window, double bake,
            int64_t layer_count, int64_t rotation, const Dictionary &pizza_recipes, const Array &toppings) {
        if (baskets.is_valid()) {
            return;
        }
        baskets.instantiate();
        belt.instantiate();
        dish = food;
        batch_count = std::max<int64_t>(2, batch);
        fry_seconds = cook;
        gold_window = window;
        bake_seconds = bake;

        if (dish == "Burger") {
            for (auto &stack : stacks) {
                stack.instantiate();
            }
            goal.append(3);
            goal.append(2);
            if (layer_count > 3) {
                goal.append(1);
            }
            goal.append(0);
            for (int64_t index = 0; index < goal.size(); ++index) {
                stacks[0]->push(goal[index]);
            }
        } else if (dish == "Pizza") {
            requirements = pizza_recipes;
            allowed_toppings = toppings;
            const Array names = requirements.keys();
            for (int64_t index = 0; index < names.size(); ++index) {
                const int64_t offset = (index + rotation) % names.size();
                const Variant recipe = names[(offset + names.size()) % names.size()];
                recipes.append(recipe);
                Dictionary pizza;
                pizza["recipe"] = recipe;
                pizza["added"] = Array();
                belt->enqueue(pizza);
            }
        }
    }

    bool can_move(int64_t source, int64_t dest) const {
        if (dish != "Burger" || finished || source == dest ||
                source < 0 || source >= 3 || dest < 0 || dest >= 3) {
            return false;
        }
        return !stacks[source]->is_empty() &&
                (stacks[dest]->is_empty() || stacks[source]->top() < stacks[dest]->top());
    }

    bool transfer(int64_t source, int64_t dest) {
        if (!can_move(source, dest)) {
            return false;
        }
        stacks[dest]->push(stacks[source]->pop());
        finished = stacks[2]->layers() == goal;
        return true;
    }

    bool coat() {
        if (dish != "Fried Chicken" || coated + loaded >= batch_count) {
            return false;
        }
        ++coated;
        return true;
    }

    bool load_basket(double now) {
        if (coated == 0) {
            return false;
        }
        --coated;
        ++loaded;
        Dictionary basket;
        basket["number"] = loaded;
        basket["since"] = now;
        baskets->enqueue(basket);
        return true;
    }

    String cooking_state(const Dictionary &basket, double now) const {
        const double age = now - static_cast<double>(basket["since"]);
        if (age < fry_seconds) {
            return "Undercooked";
        }
        return age <= fry_seconds + gold_window ? "Golden" : "Burnt";
    }

    String lift(double now) {
        if (!baskets.is_valid() || baskets->is_empty()) {
            return {};
        }
        const String result = cooking_state(baskets->dequeue(), now);
        ++lifted;
        quality = quality && result == "Golden";
        finished = lifted == batch_count;
        return result;
    }

    void toggle_topping(const String &ingredient) {
        if (!belt.is_valid() || belt->is_empty() || !allowed_toppings.has(ingredient)) {
            return;
        }
        const Dictionary pizza = belt->front();
        Array added = pizza["added"];
        if (added.has(ingredient)) {
            added.erase(ingredient);
        } else {
            added.append(ingredient);
        }
    }

    bool bake_front() {
        if (!belt.is_valid() || belt->is_empty() || oven_left > 0.0) {
            return false;
        }
        const Dictionary pizza = belt->front();
        const Array required = requirements[pizza["recipe"]];
        const Array added = pizza["added"];
        if (required.size() != added.size()) {
            return false;
        }
        for (int64_t index = 0; index < required.size(); ++index) {
            if (!added.has(required[index])) {
                return false;
            }
        }
        baking = pizza["recipe"];
        belt->dequeue();
        oven_left = bake_seconds;
        return true;
    }

    void tick(double delta) {
        if (oven_left <= 0.0) {
            return;
        }
        oven_left = std::max(0.0, oven_left - delta);
        if (oven_left == 0.0) {
            ++baked;
            baking = String();
            finished = belt->is_empty();
        }
    }

    String get_dish() const { return dish; }
    Array get_stacks() const {
        Array result;
        for (const auto &stack : stacks) {
            if (stack.is_valid()) {
                result.append(stack);
            }
        }
        return result;
    }
    TypedArray<int64_t> get_goal() const { return goal.duplicate(); }
    Ref<KitchenQueue> get_baskets() const { return baskets; }
    Ref<KitchenQueue> get_belt() const { return belt; }
    Array get_recipes() const { return recipes.duplicate(); }
    int64_t get_batch_count() const { return batch_count; }
    int64_t get_coated() const { return coated; }
    int64_t get_loaded() const { return loaded; }
    int64_t get_lifted() const { return lifted; }
    int64_t get_baked() const { return baked; }
    double get_fry_seconds() const { return fry_seconds; }
    double get_gold_window() const { return gold_window; }
    double get_bake_seconds() const { return bake_seconds; }
    double get_oven_left() const { return oven_left; }
    String get_baking() const { return baking; }
    bool get_quality() const { return quality; }
    bool get_finished() const { return finished; }
};

} // namespace godot
