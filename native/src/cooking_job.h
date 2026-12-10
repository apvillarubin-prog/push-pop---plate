#pragma once

#include <algorithm>
#include <array>
#include <deque>
#include <random>

#include "burger_layout.h"
#include "kitchen_adt.h"
#include "station_difficulty.h"
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace godot {

class NativeCookingJob : public RefCounted {
    GDCLASS(NativeCookingJob, RefCounted)

    String dish;
    std::vector<Ref<IngredientStack>> stacks;
    TypedArray<int64_t> goal;
    Ref<KitchenQueue> baskets;
    Ref<KitchenQueue> belt;
    Array recipes;
    Array allowed_toppings;
    int64_t batch_count = 2;
    int64_t coated = 0;
    int64_t loaded = 0;
    int64_t lifted = 0;
    int64_t golden_pieces = 0;
    String rejected_piece;
    int64_t baked = 0;
    std::vector<double> chicken_targets;
    std::deque<int> pending_pieces;
    int rejected_index = -1;
    double gold_window = 0.0;
    double bake_seconds = 0.0;
    double oven_left = 0.0;
    String baking;
    bool quality = true;
    bool finished = false;
    int64_t winning_tray = -1;
    int64_t last_golden_cue = 0;
    bool reset_toppings = false;
    double bin_interval = 0.0;
    double min_bin_interval = 0.0;
    double max_bin_interval = 0.0;
    double bin_elapsed = 0.0;
    std::mt19937 random;
    PackedInt32Array bin_order;
    PackedInt32Array pending_swap;
    inline static std::array<int, STATION_DIFFICULTY.size()> previous_deal{};
    inline static int previous_burger = -1;

    void start_front_basket(double now) {
        if (!baskets->is_empty()) {
            Dictionary front = baskets->front();
            if (static_cast<double>(front["since"]) < 0.0) {
                front["since"] = now;
            }
        }
    }

    int next_variant(int count, int &previous) {
        int choice = std::uniform_int_distribution<int>(0, count - 1)(random);
        if (choice == previous) {
            choice = (choice + 1 + std::uniform_int_distribution<int>(0, count - 2)(random)) % count;
        }
        previous = choice;
        return choice;
    }

    void deal_burger(int level, const StationDifficulty &settings) {
        static const std::vector<std::vector<int>> fillings{
            {1}, {4}, {4, 4}, {1, 2, 4}, {2, 4}, {1, 3, 4}, {1, 2, 3, 4},
        };
        const int variant = next_variant(level < 2 ? 3 : (level < 4 ? 6 : 7), previous_burger);
        std::vector<int> ingredients = fillings[variant];
        ingredients.insert(ingredients.begin(), 0);
        ingredients.push_back(5);
        for (auto layer = ingredients.rbegin(); layer != ingredients.rend(); ++layer) {
            goal.append(*layer);
        }
        std::vector<int> extras;
        for (int ingredient = 1; ingredient < 5; ++ingredient) {
            if (!goal.has(ingredient)) {
                extras.push_back(ingredient);
            }
        }
        std::shuffle(extras.begin(), extras.end(), random);
        const int count = std::min<int>({static_cast<int>(extras.size()), 6 - static_cast<int>(ingredients.size()),
                std::uniform_int_distribution<int>(settings.min_extras, settings.max_extras)(random)});
        ingredients.insert(ingredients.end(), extras.begin(), extras.begin() + count);
        std::sort(ingredients.begin(), ingredients.end());
        std::vector<bool> required;
        for (int ingredient : ingredients) {
            required.push_back(goal.has(ingredient));
        }
        const auto distances = burger_layout::distances(settings.trays, required);
        const int uniform_stack = (distances.size() - 1) / (settings.trays - 1);
        std::vector<int> candidates;
        for (int state = 1; state < static_cast<int>(distances.size()); ++state) {
            if (state != previous_deal[level] && state % uniform_stack != 0 &&
                    distances[state] >= settings.min_moves && distances[state] <= settings.max_moves) {
                candidates.push_back(state);
            }
        }
        if (candidates.empty()) {
            // The farthest reachable unsolved board works if the target range was edited.
            int best = 0;
            for (int state = 1; state < static_cast<int>(distances.size()); ++state) {
                if (state % uniform_stack != 0 && distances[state] > distances[best]) {
                    best = state;
                }
            }
            candidates.push_back(best);
        }
        int state = candidates[std::uniform_int_distribution<size_t>(0, candidates.size() - 1)(random)];
        previous_deal[level] = state;
        std::vector<int> locations(ingredients.size());
        for (size_t layer = 0; layer < ingredients.size(); ++layer) {
            locations[layer] = state % settings.trays;
            state /= settings.trays;
        }
        for (size_t layer = ingredients.size(); layer > 0; --layer) {
            stacks[locations[layer - 1]]->push(ingredients[layer - 1]);
        }
    }

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("setup", "food", "batch", "bake", "level",
                "seed", "pizza_recipes", "toppings"), &NativeCookingJob::setup);
        ClassDB::bind_method(D_METHOD("can_move", "source", "dest"), &NativeCookingJob::can_move);
        ClassDB::bind_method(D_METHOD("transfer", "source", "dest"), &NativeCookingJob::transfer);
        ClassDB::bind_method(D_METHOD("coat"), &NativeCookingJob::coat);
        ClassDB::bind_method(D_METHOD("load_basket", "now"), &NativeCookingJob::load_basket);
        ClassDB::bind_method(D_METHOD("cooking_state", "basket", "now"), &NativeCookingJob::cooking_state);
        ClassDB::bind_method(D_METHOD("lift", "now"), &NativeCookingJob::lift);
        ClassDB::bind_method(D_METHOD("discard_piece", "now"), &NativeCookingJob::discard_piece);
        ClassDB::bind_method(D_METHOD("can_discard_piece", "now"), &NativeCookingJob::can_discard_piece);
        ClassDB::bind_method(D_METHOD("can_coat"), &NativeCookingJob::can_coat);
        ClassDB::bind_method(D_METHOD("take_golden_cue", "now"), &NativeCookingJob::take_golden_cue);
        ClassDB::bind_method(D_METHOD("toggle_topping", "ingredient"), &NativeCookingJob::toggle_topping);
        ClassDB::bind_method(D_METHOD("advance_bins", "delta", "input_held"), &NativeCookingJob::advance_bins);
        ClassDB::bind_method(D_METHOD("commit_bin_swap"), &NativeCookingJob::commit_bin_swap);
        ClassDB::bind_method(D_METHOD("reset_bin_timer"), &NativeCookingJob::reset_bin_timer);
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
        BIND_STATE(ARRAY, pizza_toppings);
        BIND_STATE(ARRAY, fry_targets);
        BIND_STATE(INT, current_piece);
        BIND_STATE(INT, batch_count);
        BIND_STATE(INT, coated);
        BIND_STATE(INT, loaded);
        BIND_STATE(INT, lifted);
        BIND_STATE(INT, golden_pieces);
        BIND_STATE(STRING, rejected_piece);
        BIND_STATE(INT, baked);
        BIND_STATE(FLOAT, fry_seconds);
        BIND_STATE(FLOAT, gold_window);
        BIND_STATE(FLOAT, bake_seconds);
        BIND_STATE(FLOAT, oven_left);
        BIND_STATE(STRING, baking);
        BIND_STATE(BOOL, quality);
        BIND_STATE(BOOL, finished);
        BIND_STATE(INT, winning_tray);
        BIND_STATE(PACKED_INT32_ARRAY, bin_order);
#undef BIND_STATE
    }

public:
    void setup(const String &food, int64_t batch, double bake, int64_t level_index,
            int64_t seed, const Dictionary &pizza_recipes, const Array &toppings) {
        if (baskets.is_valid()) {
            return;
        }
        baskets.instantiate();
        belt.instantiate();
        dish = food;
        batch_count = std::clamp<int64_t>(batch, 2, 3);
        const int level = std::clamp<int64_t>(level_index, 0, STATION_DIFFICULTY.size() - 1);
        const auto &settings = STATION_DIFFICULTY[level];
        random.seed(seed);
        if (dish == "Fried Chicken") {
            std::array<double, 3> starts{1.7, 4.0, 7.3};
            std::shuffle(starts.begin(), starts.end(), random);
            chicken_targets.assign(starts.begin(), starts.begin() + batch_count);
            for (int piece = 0; piece < batch_count; ++piece) {
                pending_pieces.push_back(piece);
            }
        }
        gold_window = settings.lift_window;
        reset_toppings = settings.reset_toppings;
        min_bin_interval = settings.min_bin_interval;
        max_bin_interval = settings.max_bin_interval;
        reset_bin_timer();
        bake_seconds = bake;

        if (dish == "Burger") {
            stacks.resize(settings.trays);
            for (auto &stack : stacks) {
                stack.instantiate();
            }
            deal_burger(level, settings);
        } else if (dish == "Pizza") {
            (void)pizza_recipes;
            allowed_toppings = toppings;

            // Recipes reference the station's topping bins in their original order.
            static const std::vector<std::vector<int>> combinations{
                {0, 1}, {1, 2}, {1, 3}, {0, 2, 5}, {1, 4, 5}, {0, 1, 2},
                {0, 1, 3, 4}, {0, 2, 4, 5},
            };
            std::vector<size_t> variants;
            for (size_t i = 0; i < combinations.size(); ++i) {
                const auto &combination = combinations[i];
                if (combination.back() < toppings.size() && (level >= 2 || combination.size() <= 3)) {
                    variants.push_back(i);
                }
            }
            for (int64_t i = 0; i < toppings.size(); ++i) {
                bin_order.append(i);
            }
            std::shuffle(variants.begin(), variants.end(), random);
            const int segment_count = std::min<int>(variants.size(),
                    std::uniform_int_distribution<int>(2, 3)(random));
            for (int index = 0; index < segment_count; ++index) {
                Array target;
                for (int ingredient : combinations[variants[index]]) {
                    target.append(toppings[ingredient]);
                }
                recipes.append(target);
                Dictionary pizza;
                pizza["recipe"] = "Segment " + String::num_int64(index + 1);
                pizza["segment"] = index;
                pizza["added"] = Array();
                belt->enqueue(pizza);
            }
        }
    }

    bool can_move(int64_t source, int64_t dest) const {
        if (dish != "Burger" || finished || source == dest ||
                source < 0 || source >= static_cast<int64_t>(stacks.size()) ||
                dest < 0 || dest >= static_cast<int64_t>(stacks.size())) {
            return false;
        }
        return !stacks[source]->is_empty() &&
                (stacks[dest]->is_empty() || stacks[source]->top() <= stacks[dest]->top());
    }

    bool transfer(int64_t source, int64_t dest) {
        if (!can_move(source, dest)) {
            return false;
        }
        stacks[dest]->push(stacks[source]->pop());
        for (size_t i = 0; i < stacks.size(); ++i) {
            if (stacks[i]->layers() == goal) {
                winning_tray = i;
                finished = true;
                break;
            }
        }
        return true;
    }

    bool can_coat() const {
        return dish == "Fried Chicken" && !finished &&
                coated + golden_pieces + baskets->size() + !rejected_piece.is_empty() < batch_count;
    }

    bool coat() {
        if (!can_coat()) {
            return false;
        }
        ++coated;
        return true;
    }

    bool load_basket(double now) {
        if (coated == 0 || pending_pieces.empty()) {
            return false;
        }
        --coated;
        ++loaded;
        Dictionary basket;
        basket["number"] = loaded;
        basket["since"] = -1.0;
        basket["piece"] = pending_pieces.front();
        pending_pieces.pop_front();
        baskets->enqueue(basket);
        if (rejected_piece.is_empty()) {
            start_front_basket(now);
        }
        return true;
    }

    String cooking_state(const Dictionary &basket, double now) const {
        const double since = basket["since"];
        if (since < 0.0) {
            return "Queued";
        }
        const double golden_at = since + chicken_targets[static_cast<int>(basket["piece"])];
        if (now < golden_at) {
            return "Undercooked";
        }
        return now < golden_at + gold_window ? "Golden" : "Burnt";
    }

    bool take_golden_cue(double now) {
        if (!baskets.is_valid() || baskets->is_empty()) {
            return false;
        }
        const Dictionary front = baskets->front();
        const int64_t number = front["number"];
        if (number == last_golden_cue || cooking_state(front, now) != "Golden") {
            return false;
        }
        last_golden_cue = number;
        return true;
    }

    String lift(double now) {
        if (!baskets.is_valid() || baskets->is_empty() || !rejected_piece.is_empty()) {
            return {};
        }
        const Dictionary basket = baskets->dequeue();
        const String result = cooking_state(basket, now);
        ++lifted;
        if (result == "Golden") {
            ++golden_pieces;
            finished = golden_pieces == batch_count;
            start_front_basket(now);
        } else {
            rejected_piece = result;
            rejected_index = basket["piece"];
        }
        return result;
    }

    bool can_discard_piece(double now) const {
        return !rejected_piece.is_empty() ||
                (baskets.is_valid() && !baskets->is_empty() && cooking_state(baskets->front(), now) == "Burnt");
    }

    bool discard_piece(double now) {
        if (!can_discard_piece(now)) {
            return false;
        }
        if (!rejected_piece.is_empty()) {
            rejected_piece = String();
            pending_pieces.push_back(rejected_index);
            rejected_index = -1;
        } else {
            const Dictionary basket = baskets->dequeue();
            pending_pieces.push_back(basket["piece"]);
        }
        start_front_basket(now);
        return true;
    }

    String toggle_topping(const String &ingredient) {
        if (!belt.is_valid() || belt->is_empty() || !allowed_toppings.has(ingredient)) {
            return {};
        }
        const Dictionary pizza = belt->front();
        Array added = pizza["added"];
        const Array target = recipes[pizza["segment"]];
        const int64_t needed = target.count(ingredient);
        if (reset_toppings && needed == 0) {
            added.clear();
            return "reset";
        }
        if (added.count(ingredient) == std::max<int64_t>(1, needed)) {
            while (added.has(ingredient)) {
                added.erase(ingredient);
            }
        } else {
            added.append(ingredient);
        }
        return "updated";
    }

    PackedInt32Array advance_bins(double delta, bool input_held) {
        if (bin_interval <= 0.0 || bin_order.size() < 2 || belt->is_empty() ||
                !pending_swap.is_empty()) {
            return {};
        }
        bin_elapsed += delta;
        if (bin_elapsed < bin_interval || input_held) {
            return {};
        }
        const int first = std::uniform_int_distribution<int>(0, bin_order.size() - 1)(random);
        int second = std::uniform_int_distribution<int>(0, bin_order.size() - 2)(random);
        if (second >= first) {
            ++second;
        }
        pending_swap.append(first);
        pending_swap.append(second);
        return pending_swap;
    }

    bool commit_bin_swap() {
        if (pending_swap.size() != 2 || belt->is_empty()) {
            reset_bin_timer();
            return false;
        }
        const int a = pending_swap[0];
        const int b = pending_swap[1];
        const int first = bin_order[a];
        bin_order.set(a, bin_order[b]);
        bin_order.set(b, first);
        reset_bin_timer();
        return true;
    }

    void reset_bin_timer() {
        pending_swap.clear();
        bin_elapsed = 0.0;
        bin_interval = min_bin_interval > 0.0 ?
                std::uniform_real_distribution<double>(min_bin_interval, max_bin_interval)(random) : 0.0;
    }

    bool bake_front() {
        if (!belt.is_valid() || belt->is_empty() || oven_left > 0.0) {
            return false;
        }
        const Dictionary pizza = belt->front();
        const Array added = pizza["added"];
        const Array target = recipes[pizza["segment"]];
        if (target.size() != added.size()) {
            return false;
        }
        for (int64_t index = 0; index < target.size(); ++index) {
            if (added.count(target[index]) != target.count(target[index])) {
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
    Array get_recipes() const { return recipes.duplicate(true); }
    Array get_pizza_toppings() const {
        if (!belt.is_valid() || belt->is_empty()) {
            return {};
        }
        const Dictionary pizza = belt->front();
        const Array target = recipes[pizza["segment"]];
        return target.duplicate();
    }
    Array get_fry_targets() const {
        Array result;
        for (double target : chicken_targets) {
            result.append(target);
        }
        return result;
    }
    int64_t get_current_piece() const {
        if (baskets.is_valid() && !baskets->is_empty()) {
            const Dictionary basket = baskets->front();
            return basket["piece"];
        }
        if (rejected_index >= 0) {
            return rejected_index;
        }
        return pending_pieces.empty() ? -1 : pending_pieces.front();
    }
    int64_t get_batch_count() const { return batch_count; }
    int64_t get_coated() const { return coated; }
    int64_t get_loaded() const { return loaded; }
    int64_t get_lifted() const { return lifted; }
    int64_t get_golden_pieces() const { return golden_pieces; }
    String get_rejected_piece() const { return rejected_piece; }
    int64_t get_baked() const { return baked; }
    double get_fry_seconds() const {
        const int64_t piece = get_current_piece();
        return piece >= 0 ? chicken_targets[piece] : 0.0;
    }
    double get_gold_window() const { return gold_window; }
    double get_bake_seconds() const { return bake_seconds; }
    double get_oven_left() const { return oven_left; }
    String get_baking() const { return baking; }
    bool get_quality() const { return quality; }
    bool get_finished() const { return finished; }
    int64_t get_winning_tray() const { return winning_tray; }
    PackedInt32Array get_bin_order() const { return bin_order; }
};

} // namespace godot
