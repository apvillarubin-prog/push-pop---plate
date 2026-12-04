#pragma once

#include <array>
#include <cstddef>
#include <optional>

enum class Ingredient { BottomBun, Patty, Cheese, Lettuce, TopBun };

class IngredientStack {
    std::array<Ingredient, 5> layers{};
    std::size_t count = 0;

public:
    bool push(Ingredient ingredient) {
        if (count == layers.size()) {
            return false;
        }
        layers[count++] = ingredient;
        return true;
    }

    std::optional<Ingredient> pop() {
        if (is_empty()) {
            return std::nullopt;
        }
        return layers[--count];
    }

    std::optional<Ingredient> peek() const {
        return is_empty() ? std::nullopt : std::optional<Ingredient>(layers[count - 1]);
    }

    bool is_empty() const { return count == 0; }
    std::size_t size() const { return count; }
};

class BurgerPuzzle {
    std::array<IngredientStack, 5> containers;
    int moves = 0;
    bool won = false;

    bool matches_recipe(IngredientStack stack) const {
        if (stack.size() != recipe.size()) {
            return false;
        }
        for (auto layer = recipe.rbegin(); layer != recipe.rend(); ++layer) {
            if (stack.pop() != *layer) {
                return false;
            }
        }
        return true;
    }

public:
    inline static constexpr std::array recipe{
        Ingredient::BottomBun, Ingredient::Patty, Ingredient::Cheese,
        Ingredient::Lettuce, Ingredient::TopBun
    };

    BurgerPuzzle() { reset(); }

    void reset() {
        containers = {};
        containers[0].push(Ingredient::BottomBun);
        containers[0].push(Ingredient::Lettuce);
        containers[1].push(Ingredient::Cheese);
        containers[1].push(Ingredient::TopBun);
        containers[2].push(Ingredient::Patty);
        moves = 0;
        won = false;
    }

    // An empty message means the move succeeded.
    const char *move(int from, int to) {
        if (won) {
            return "The burger is already complete.";
        }
        if (!valid_index(from) || !valid_index(to) || from == to) {
            return "Choose two different containers.";
        }

        auto &source = containers[from];
        auto &destination = containers[to];
        const auto ingredient = source.peek();
        if (!ingredient) {
            return "That container is empty.";
        }
        if (destination.peek() == Ingredient::TopBun) {
            return "Nothing can go on top of a top bun.";
        }
        if (*ingredient == Ingredient::BottomBun && !destination.is_empty()) {
            return "A bottom bun needs an empty container.";
        }
        if (!destination.push(*ingredient)) {
            return "That container is full.";
        }

        source.pop();
        ++moves;
        // Only the destination can gain the complete five-ingredient recipe.
        won = matches_recipe(destination);
        return "";
    }

    IngredientStack get_stack(int index) const {
        return valid_index(index) ? containers[index] : IngredientStack{};
    }

    int move_count() const { return moves; }
    bool is_won() const { return won; }

private:
    bool valid_index(int index) const {
        return index >= 0 && static_cast<std::size_t>(index) < containers.size();
    }
};
