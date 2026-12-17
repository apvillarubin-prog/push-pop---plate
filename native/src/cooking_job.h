#pragma once

#include <array>
#include <random>
#include <vector>

#include "ingredient_stack.h"
#include "kitchen_queue.h"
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
    kitchen::Queue<int> pending_pieces;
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

    void start_front_basket_timer(double current_time);

    int pick_non_repeating_variant_index(int variant_count, int &previous_variant_index);

    void deal_initial_burger_puzzle(int difficulty_level, const StationDifficulty &difficulty_settings);

protected:
    static void _bind_methods();

public:
    void setup(const String &food, int64_t batch, double bake, int64_t level_index,
            int64_t seed, const Dictionary &pizza_recipes, const Array &toppings);

    bool can_move(int64_t source, int64_t dest) const;

    bool transfer(int64_t source, int64_t dest);

    bool can_coat() const;

    bool coat();

    bool load_basket(double now);

    String cooking_state(const Dictionary &basket, double now) const;

    bool take_golden_cue(double now);

    String lift(double now);

    bool can_discard_piece(double now) const;

    bool discard_piece(double now);

    String toggle_topping(const String &ingredient);

    PackedInt32Array advance_bins(double delta, bool input_held);

    bool commit_bin_swap();

    void reset_bin_timer();

    bool bake_front();

    void tick(double delta);

    String get_dish() const;
    Array get_stacks() const;
    TypedArray<int64_t> get_goal() const;
    Ref<KitchenQueue> get_baskets() const;
    Ref<KitchenQueue> get_belt() const;
    Array get_recipes() const;
    Array get_pizza_toppings() const;
    Array get_fry_targets() const;
    int64_t get_current_piece() const;
    int64_t get_batch_count() const;
    int64_t get_coated() const;
    int64_t get_loaded() const;
    int64_t get_lifted() const;
    int64_t get_golden_pieces() const;
    String get_rejected_piece() const;
    int64_t get_baked() const;
    double get_fry_seconds() const;
    double get_gold_window() const;
    double get_bake_seconds() const;
    double get_oven_left() const;
    String get_baking() const;
    bool get_quality() const;
    bool get_finished() const;
    int64_t get_winning_tray() const;
    PackedInt32Array get_bin_order() const;
};

} // namespace godot
