#include "burger_puzzle.h"

#include <cassert>
#include <initializer_list>
#include <iostream>

void expect_stack(IngredientStack stack, std::initializer_list<Ingredient> top_first) {
    assert(stack.size() == top_first.size());
    for (const auto layer : top_first) {
        assert(stack.pop() == layer);
    }
    assert(stack.is_empty());
    assert(!stack.peek());
    assert(!stack.pop());
}

int main() {
    using I = Ingredient;
    BurgerPuzzle puzzle;
    const auto expect_start = [&] {
        expect_stack(puzzle.get_stack(0), {I::Lettuce, I::BottomBun});
        expect_stack(puzzle.get_stack(1), {I::TopBun, I::Cheese});
        expect_stack(puzzle.get_stack(2), {I::Patty});
        expect_stack(puzzle.get_stack(3), {});
        expect_stack(puzzle.get_stack(4), {});
        assert(puzzle.move_count() == 0 && !puzzle.is_won());
    };

    assert(*puzzle.move(2, 1));
    expect_start();

    const int solution[][2] = {{1, 3}, {0, 4}, {2, 0}, {1, 0}, {4, 0}, {3, 0}};
    int moves = 0;
    for (const auto &step : solution) {
        assert(!*puzzle.move(step[0], step[1]));
        assert(puzzle.move_count() == ++moves);
        assert(puzzle.is_won() == (moves == 6));
    }
    expect_stack(puzzle.get_stack(0), {I::TopBun, I::Lettuce, I::Cheese, I::Patty, I::BottomBun});
    puzzle.reset();
    expect_start();

    assert(!*puzzle.move(1, 3));
    assert(!*puzzle.move(0, 4));
    assert(*puzzle.move(0, 2));
    assert(puzzle.move_count() == 2);
    expect_stack(puzzle.get_stack(0), {I::BottomBun});
    expect_stack(puzzle.get_stack(2), {I::Patty});
    assert(!*puzzle.move(1, 0));
    assert(!*puzzle.move(4, 0));
    assert(!*puzzle.move(2, 0));
    assert(!*puzzle.move(3, 0));
    assert(!puzzle.is_won());
    expect_stack(puzzle.get_stack(0), {I::TopBun, I::Patty, I::Lettuce, I::Cheese, I::BottomBun});

    std::cout << "Burger puzzle tests passed.\n";
}
