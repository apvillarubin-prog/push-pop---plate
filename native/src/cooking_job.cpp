#include "cooking_job.h"
#include "burger_layout.h"

#include <algorithm>

namespace godot {

void NativeCookingJob::start_front_basket_timer(double current_time) {
    if (!baskets->is_empty()) {
        Dictionary front_basket = baskets->front();
        if (static_cast<double>(front_basket["since"]) < 0.0) {
            front_basket["since"] = current_time;
        }
    }
}

int NativeCookingJob::pick_non_repeating_variant_index(int variant_count, int &previous_variant_index) {
    int chosen_variant_index = std::uniform_int_distribution<int>(0, variant_count - 1)(random);
    if (chosen_variant_index == previous_variant_index) {
        chosen_variant_index = (chosen_variant_index + 1 +
                std::uniform_int_distribution<int>(0, variant_count - 2)(random)) % variant_count;
    }
    previous_variant_index = chosen_variant_index;
    return chosen_variant_index;
}

void NativeCookingJob::deal_initial_burger_puzzle(int difficulty_level, const StationDifficulty &difficulty_settings) {
    static const std::vector<std::vector<int>> burger_filling_recipes{
        {1}, {4}, {4, 4}, {1, 2, 4}, {2, 4}, {1, 3, 4}, {1, 2, 3, 4},
    };
    const int chosen_recipe_index = pick_non_repeating_variant_index(
            difficulty_level < 2 ? 3 : (difficulty_level < 4 ? 6 : 7), previous_burger);
    std::vector<int> burger_layers = burger_filling_recipes[chosen_recipe_index];
    burger_layers.insert(burger_layers.begin(), 0);
    burger_layers.push_back(5);
    for (auto layer_iter = burger_layers.rbegin(); layer_iter != burger_layers.rend(); ++layer_iter) {
        goal.append(*layer_iter);
    }
    std::vector<int> unused_extra_layers;
    for (int layer_id = 1; layer_id < 5; ++layer_id) {
        if (!goal.has(layer_id)) {
            unused_extra_layers.push_back(layer_id);
        }
    }
    std::shuffle(unused_extra_layers.begin(), unused_extra_layers.end(), random);
    const int extra_layer_count = std::min<int>({
        static_cast<int>(unused_extra_layers.size()),
        6 - static_cast<int>(burger_layers.size()),
        std::uniform_int_distribution<int>(difficulty_settings.min_extras, difficulty_settings.max_extras)(random)
    });
    burger_layers.insert(burger_layers.end(), unused_extra_layers.begin(), unused_extra_layers.begin() + extra_layer_count);
    std::sort(burger_layers.begin(), burger_layers.end());
    std::vector<bool> is_required_layer;
    for (int layer_id : burger_layers) {
        is_required_layer.push_back(goal.has(layer_id));
    }
    const auto min_moves_per_state = burger_layout::calculate_minimum_moves_per_state(
            difficulty_settings.trays, is_required_layer);
    const int all_same_tray_stride = (min_moves_per_state.size() - 1) / (difficulty_settings.trays - 1);
    std::vector<int> valid_starting_states;
    for (int encoded_state = 1; encoded_state < static_cast<int>(min_moves_per_state.size()); ++encoded_state) {
        if (encoded_state != previous_deal[difficulty_level] && encoded_state % all_same_tray_stride != 0 &&
                min_moves_per_state[encoded_state] >= difficulty_settings.min_moves &&
                min_moves_per_state[encoded_state] <= difficulty_settings.max_moves) {
            valid_starting_states.push_back(encoded_state);
        }
    }
    if (valid_starting_states.empty()) {
        // The farthest reachable unsolved board works if the target range was edited.
        int farthest_starting_state = 0;
        for (int encoded_state = 1; encoded_state < static_cast<int>(min_moves_per_state.size()); ++encoded_state) {
            if (encoded_state % all_same_tray_stride != 0 &&
                    min_moves_per_state[encoded_state] > min_moves_per_state[farthest_starting_state]) {
                farthest_starting_state = encoded_state;
            }
        }
        valid_starting_states.push_back(farthest_starting_state);
    }
    int encoded_state = valid_starting_states[
            std::uniform_int_distribution<size_t>(0, valid_starting_states.size() - 1)(random)];
    previous_deal[difficulty_level] = encoded_state;
    std::vector<int> tray_index_per_layer(burger_layers.size());
    for (size_t layer_index = 0; layer_index < burger_layers.size(); ++layer_index) {
        tray_index_per_layer[layer_index] = encoded_state % difficulty_settings.trays;
        encoded_state /= difficulty_settings.trays;
    }
    for (size_t layer_index = burger_layers.size(); layer_index > 0; --layer_index) {
        stacks[tray_index_per_layer[layer_index - 1]]->push(burger_layers[layer_index - 1]);
    }
}

void NativeCookingJob::_bind_methods() {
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

void NativeCookingJob::setup(const String &dish_name, int64_t requested_batch_count, double bake_duration_seconds,
        int64_t difficulty_level_index, int64_t random_seed, const Dictionary &pizza_recipes, const Array &available_toppings) {
    if (baskets.is_valid()) {
        return;
    }
    baskets.instantiate();
    belt.instantiate();
    dish = dish_name;
    batch_count = std::clamp<int64_t>(requested_batch_count, 2, 3);
    const int clamped_level = std::clamp<int64_t>(difficulty_level_index, 0, STATION_DIFFICULTY.size() - 1);
    const auto &difficulty_settings = STATION_DIFFICULTY[clamped_level];
    random.seed(random_seed);
    if (dish == "Fried Chicken") {
        std::array<double, 3> fry_duration_options{1.7, 4.0, 7.3};
        std::shuffle(fry_duration_options.begin(), fry_duration_options.end(), random);
        chicken_targets.assign(fry_duration_options.begin(), fry_duration_options.begin() + batch_count);
        for (int chicken_piece_index = 0; chicken_piece_index < batch_count; ++chicken_piece_index) {
            pending_pieces.enqueue(chicken_piece_index);
        }
    }
    gold_window = difficulty_settings.lift_window;
    reset_toppings = difficulty_settings.reset_toppings;
    min_bin_interval = difficulty_settings.min_bin_interval;
    max_bin_interval = difficulty_settings.max_bin_interval;
    reset_bin_timer();
    bake_seconds = bake_duration_seconds;

    if (dish == "Burger") {
        stacks.resize(difficulty_settings.trays);
        for (auto &tray_stack : stacks) {
            tray_stack.instantiate();
        }
        deal_initial_burger_puzzle(clamped_level, difficulty_settings);
    } else if (dish == "Pizza") {
        (void)pizza_recipes;
        allowed_toppings = available_toppings;

        // Recipes reference the station's topping bins in their original order.
        static const std::vector<std::vector<int>> pizza_recipe_combinations{
            {0, 1}, {1, 2}, {1, 3}, {0, 2, 5}, {1, 4, 5}, {0, 1, 2},
            {0, 1, 3, 4}, {0, 2, 4, 5},
        };
        std::vector<size_t> eligible_recipe_indices;
        for (size_t recipe_index = 0; recipe_index < pizza_recipe_combinations.size(); ++recipe_index) {
            const auto &recipe_bin_indices = pizza_recipe_combinations[recipe_index];
            if (recipe_bin_indices.back() < available_toppings.size() &&
                    (clamped_level >= 2 || recipe_bin_indices.size() <= 3)) {
                eligible_recipe_indices.push_back(recipe_index);
            }
        }
        for (int64_t bin_index = 0; bin_index < available_toppings.size(); ++bin_index) {
            bin_order.append(bin_index);
        }
        std::shuffle(eligible_recipe_indices.begin(), eligible_recipe_indices.end(), random);
        const int segment_count = std::min<int>(eligible_recipe_indices.size(),
                std::uniform_int_distribution<int>(2, 3)(random));
        for (int segment_index = 0; segment_index < segment_count; ++segment_index) {
            Array required_toppings;
            for (int topping_bin_index : pizza_recipe_combinations[eligible_recipe_indices[segment_index]]) {
                required_toppings.append(available_toppings[topping_bin_index]);
            }
            recipes.append(required_toppings);
            Dictionary pizza_segment;
            pizza_segment["recipe"] = "Segment " + String::num_int64(segment_index + 1);
            pizza_segment["segment"] = segment_index;
            pizza_segment["added"] = Array();
            belt->enqueue(pizza_segment);
        }
    }
}

bool NativeCookingJob::can_move(int64_t source_tray_index, int64_t destination_tray_index) const {
    if (dish != "Burger" || finished || source_tray_index == destination_tray_index ||
            source_tray_index < 0 || source_tray_index >= static_cast<int64_t>(stacks.size()) ||
            destination_tray_index < 0 || destination_tray_index >= static_cast<int64_t>(stacks.size())) {
        return false;
    }
    return !stacks[source_tray_index]->is_empty() &&
            (stacks[destination_tray_index]->is_empty() ||
             stacks[source_tray_index]->top() <= stacks[destination_tray_index]->top());
}

bool NativeCookingJob::transfer(int64_t source_tray_index, int64_t destination_tray_index) {
    if (!can_move(source_tray_index, destination_tray_index)) {
        return false;
    }
    stacks[destination_tray_index]->push(stacks[source_tray_index]->pop());
    for (size_t tray_index = 0; tray_index < stacks.size(); ++tray_index) {
        if (stacks[tray_index]->layers() == goal) {
            winning_tray = tray_index;
            finished = true;
            break;
        }
    }
    return true;
}

bool NativeCookingJob::can_coat() const {
    return dish == "Fried Chicken" && !finished &&
            coated + golden_pieces + baskets->size() + !rejected_piece.is_empty() < batch_count;
}

bool NativeCookingJob::coat() {
    if (!can_coat()) {
        return false;
    }
    ++coated;
    return true;
}

bool NativeCookingJob::load_basket(double current_time) {
    if (coated == 0 || pending_pieces.empty()) {
        return false;
    }
    --coated;
    ++loaded;
    Dictionary fryer_basket;
    fryer_basket["number"] = loaded;
    fryer_basket["since"] = -1.0;
    fryer_basket["piece"] = pending_pieces.front();
    pending_pieces.dequeue();
    baskets->enqueue(fryer_basket);
    if (rejected_piece.is_empty()) {
        start_front_basket_timer(current_time);
    }
    return true;
}

String NativeCookingJob::cooking_state(const Dictionary &fryer_basket, double current_time) const {
    const double fry_start_time = fryer_basket["since"];
    if (fry_start_time < 0.0) {
        return "Queued";
    }
    const double golden_ready_time = fry_start_time + chicken_targets[static_cast<int>(fryer_basket["piece"])];
    if (current_time < golden_ready_time) {
        return "Undercooked";
    }
    return current_time < golden_ready_time + gold_window ? "Golden" : "Burnt";
}

bool NativeCookingJob::take_golden_cue(double current_time) {
    if (!baskets.is_valid() || baskets->is_empty()) {
        return false;
    }
    const Dictionary front_basket = baskets->front();
    const int64_t basket_number = front_basket["number"];
    if (basket_number == last_golden_cue || cooking_state(front_basket, current_time) != "Golden") {
        return false;
    }
    last_golden_cue = basket_number;
    return true;
}

String NativeCookingJob::lift(double current_time) {
    if (!baskets.is_valid() || baskets->is_empty() || !rejected_piece.is_empty()) {
        return {};
    }
    const Dictionary fryer_basket = baskets->dequeue();
    const String cook_outcome = cooking_state(fryer_basket, current_time);
    ++lifted;
    if (cook_outcome == "Golden") {
        ++golden_pieces;
        finished = golden_pieces == batch_count;
        start_front_basket_timer(current_time);
    } else {
        rejected_piece = cook_outcome;
        rejected_index = fryer_basket["piece"];
    }
    return cook_outcome;
}

bool NativeCookingJob::can_discard_piece(double current_time) const {
    return !rejected_piece.is_empty() ||
            (baskets.is_valid() && !baskets->is_empty() && cooking_state(baskets->front(), current_time) == "Burnt");
}

bool NativeCookingJob::discard_piece(double current_time) {
    if (!can_discard_piece(current_time)) {
        return false;
    }
    if (!rejected_piece.is_empty()) {
        rejected_piece = String();
        pending_pieces.enqueue(rejected_index);
        rejected_index = -1;
    } else {
        const Dictionary fryer_basket = baskets->dequeue();
        pending_pieces.enqueue(fryer_basket["piece"]);
    }
    start_front_basket_timer(current_time);
    return true;
}

String NativeCookingJob::toggle_topping(const String &topping_name) {
    if (!belt.is_valid() || belt->is_empty() || !allowed_toppings.has(topping_name)) {
        return {};
    }
    const Dictionary pizza_segment = belt->front();
    Array added_toppings = pizza_segment["added"];
    const Array required_toppings = recipes[pizza_segment["segment"]];
    const int64_t required_count = required_toppings.count(topping_name);
    if (reset_toppings && required_count == 0) {
        added_toppings.clear();
        return "reset";
    }
    if (added_toppings.count(topping_name) == std::max<int64_t>(1, required_count)) {
        while (added_toppings.has(topping_name)) {
            added_toppings.erase(topping_name);
        }
    } else {
        added_toppings.append(topping_name);
    }
    return "updated";
}

PackedInt32Array NativeCookingJob::advance_bins(double elapsed_seconds, bool input_held) {
    if (bin_interval <= 0.0 || bin_order.size() < 2 || belt->is_empty() ||
            !pending_swap.is_empty()) {
        return {};
    }
    bin_elapsed += elapsed_seconds;
    if (bin_elapsed < bin_interval || input_held) {
        return {};
    }
    const int first_bin_index = std::uniform_int_distribution<int>(0, bin_order.size() - 1)(random);
    int second_bin_index = std::uniform_int_distribution<int>(0, bin_order.size() - 2)(random);
    if (second_bin_index >= first_bin_index) {
        ++second_bin_index;
    }
    pending_swap.append(first_bin_index);
    pending_swap.append(second_bin_index);
    return pending_swap;
}

bool NativeCookingJob::commit_bin_swap() {
    if (pending_swap.size() != 2 || belt->is_empty()) {
        reset_bin_timer();
        return false;
    }
    const int first_swap_index = pending_swap[0];
    const int second_swap_index = pending_swap[1];
    const int first_bin_value = bin_order[first_swap_index];
    bin_order.set(first_swap_index, bin_order[second_swap_index]);
    bin_order.set(second_swap_index, first_bin_value);
    reset_bin_timer();
    return true;
}

void NativeCookingJob::reset_bin_timer() {
    pending_swap.clear();
    bin_elapsed = 0.0;
    bin_interval = min_bin_interval > 0.0 ?
            std::uniform_real_distribution<double>(min_bin_interval, max_bin_interval)(random) : 0.0;
}

bool NativeCookingJob::bake_front() {
    if (!belt.is_valid() || belt->is_empty() || oven_left > 0.0) {
        return false;
    }
    const Dictionary pizza_segment = belt->front();
    const Array added_toppings = pizza_segment["added"];
    const Array required_toppings = recipes[pizza_segment["segment"]];
    if (required_toppings.size() != added_toppings.size()) {
        return false;
    }
    for (int64_t topping_index = 0; topping_index < required_toppings.size(); ++topping_index) {
        if (added_toppings.count(required_toppings[topping_index]) !=
                required_toppings.count(required_toppings[topping_index])) {
            return false;
        }
    }
    baking = pizza_segment["recipe"];
    belt->dequeue();
    oven_left = bake_seconds;
    return true;
}

void NativeCookingJob::tick(double elapsed_seconds) {
    if (oven_left <= 0.0) {
        return;
    }
    oven_left = std::max(0.0, oven_left - elapsed_seconds);
    if (oven_left == 0.0) {
        ++baked;
        baking = String();
        finished = belt->is_empty();
    }
}

String NativeCookingJob::get_dish() const { return dish; }

Array NativeCookingJob::get_stacks() const {
    Array stack_list;
    for (const auto &tray_stack : stacks) {
        if (tray_stack.is_valid()) {
            stack_list.append(tray_stack);
        }
    }
    return stack_list;
}

TypedArray<int64_t> NativeCookingJob::get_goal() const { return goal.duplicate(); }

Ref<KitchenQueue> NativeCookingJob::get_baskets() const { return baskets; }

Ref<KitchenQueue> NativeCookingJob::get_belt() const { return belt; }

Array NativeCookingJob::get_recipes() const { return recipes.duplicate(true); }

Array NativeCookingJob::get_pizza_toppings() const {
    if (!belt.is_valid() || belt->is_empty()) {
        return {};
    }
    const Dictionary pizza_segment = belt->front();
    const Array required_toppings = recipes[pizza_segment["segment"]];
    return required_toppings.duplicate();
}

Array NativeCookingJob::get_fry_targets() const {
    Array target_list;
    for (double target_seconds : chicken_targets) {
        target_list.append(target_seconds);
    }
    return target_list;
}

int64_t NativeCookingJob::get_current_piece() const {
    if (baskets.is_valid() && !baskets->is_empty()) {
        const Dictionary front_basket = baskets->front();
        return front_basket["piece"];
    }
    if (rejected_index >= 0) {
        return rejected_index;
    }
    return pending_pieces.empty() ? -1 : pending_pieces.front();
}

int64_t NativeCookingJob::get_batch_count() const { return batch_count; }

int64_t NativeCookingJob::get_coated() const { return coated; }

int64_t NativeCookingJob::get_loaded() const { return loaded; }

int64_t NativeCookingJob::get_lifted() const { return lifted; }

int64_t NativeCookingJob::get_golden_pieces() const { return golden_pieces; }

String NativeCookingJob::get_rejected_piece() const { return rejected_piece; }

int64_t NativeCookingJob::get_baked() const { return baked; }

double NativeCookingJob::get_fry_seconds() const {
    const int64_t piece = get_current_piece();
    return piece >= 0 ? chicken_targets[piece] : 0.0;
}

double NativeCookingJob::get_gold_window() const { return gold_window; }

double NativeCookingJob::get_bake_seconds() const { return bake_seconds; }

double NativeCookingJob::get_oven_left() const { return oven_left; }

String NativeCookingJob::get_baking() const { return baking; }

bool NativeCookingJob::get_quality() const { return quality; }

bool NativeCookingJob::get_finished() const { return finished; }

int64_t NativeCookingJob::get_winning_tray() const { return winning_tray; }

PackedInt32Array NativeCookingJob::get_bin_order() const { return bin_order; }

} // namespace godot
