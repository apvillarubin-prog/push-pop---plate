#include "burger_puzzle.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>

using namespace godot;

namespace {
const char *ingredient_name(Ingredient ingredient) {
    switch (ingredient) {
        case Ingredient::BottomBun: return "Bottom bun";
        case Ingredient::Patty: return "Patty";
        case Ingredient::Cheese: return "Cheese";
        case Ingredient::Lettuce: return "Lettuce";
        case Ingredient::TopBun: return "Top bun";
    }
    return "";
}
}

class BurgerPuzzleState : public RefCounted {
    GDCLASS(BurgerPuzzleState, RefCounted)

    BurgerPuzzle puzzle;

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("move", "from", "to"), &BurgerPuzzleState::move);
        ClassDB::bind_method(D_METHOD("get_stack", "index"), &BurgerPuzzleState::get_stack);
        ClassDB::bind_method(D_METHOD("get_recipe"), &BurgerPuzzleState::get_recipe);
        ClassDB::bind_method(D_METHOD("get_move_count"), &BurgerPuzzleState::get_move_count);
        ClassDB::bind_method(D_METHOD("is_won"), &BurgerPuzzleState::is_won);
        ClassDB::bind_method(D_METHOD("reset"), &BurgerPuzzleState::reset);
    }

public:
    String move(int from, int to) { return puzzle.move(from, to); }
    PackedStringArray get_stack(int index) const {
        auto stack = puzzle.get_stack(index);
        PackedStringArray layers;
        layers.resize(static_cast<int64_t>(stack.size()));
        for (int64_t i = layers.size(); i > 0; --i) {
            layers.set(i - 1, ingredient_name(*stack.pop()));
        }
        return layers;
    }

    PackedStringArray get_recipe() const {
        PackedStringArray layers;
        for (const auto ingredient : BurgerPuzzle::recipe) {
            layers.append(ingredient_name(ingredient));
        }
        return layers;
    }

    int get_move_count() const { return puzzle.move_count(); }
    bool is_won() const { return puzzle.is_won(); }
    void reset() { puzzle.reset(); }
};

extern "C" {
GDExtensionBool GDE_EXPORT burger_puzzle_init(
    GDExtensionInterfaceGetProcAddress get_proc_address,
    GDExtensionClassLibraryPtr library,
    GDExtensionInitialization *initialization
) {
    GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
    init.register_initializer([](ModuleInitializationLevel level) {
        if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
            GDREGISTER_CLASS(BurgerPuzzleState);
        }
    });
    init.register_terminator([](ModuleInitializationLevel) {});
    init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
}
