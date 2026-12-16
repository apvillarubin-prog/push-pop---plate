#include "ingredient_stack.h"

namespace godot {

void IngredientStack::_bind_methods() {
    ClassDB::bind_method(D_METHOD("push", "layer"), &IngredientStack::push);
    ClassDB::bind_method(D_METHOD("pop"), &IngredientStack::pop);
    ClassDB::bind_method(D_METHOD("top"), &IngredientStack::top);
    ClassDB::bind_method(D_METHOD("is_empty"), &IngredientStack::is_empty);
    ClassDB::bind_method(D_METHOD("layers"), &IngredientStack::layers);
}

void IngredientStack::push(int64_t ingredient_layer) { ingredients.push(ingredient_layer); }

int64_t IngredientStack::top() const { return ingredients.empty() ? -1 : ingredients.top(); }

bool IngredientStack::is_empty() const { return ingredients.empty(); }

int64_t IngredientStack::pop() {
    if (ingredients.empty()) {
        return -1;
    }
    const int64_t top_layer = ingredients.top();
    ingredients.pop();
    return top_layer;
}

TypedArray<int64_t> IngredientStack::layers() const {
    TypedArray<int64_t> layer_array;
    for (int64_t ingredient_layer : ingredients) {
        layer_array.append(ingredient_layer);
    }
    return layer_array;
}

} // namespace godot
