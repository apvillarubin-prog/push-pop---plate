#pragma once

#include <algorithm>
#include <deque>
#include <vector>

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace godot {

class KitchenQueue : public RefCounted {
    GDCLASS(KitchenQueue, RefCounted)

    std::deque<Variant> items;

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("enqueue", "value"), &KitchenQueue::enqueue);
        ClassDB::bind_method(D_METHOD("front"), &KitchenQueue::front);
        ClassDB::bind_method(D_METHOD("dequeue"), &KitchenQueue::dequeue);
        ClassDB::bind_method(D_METHOD("is_empty"), &KitchenQueue::is_empty);
        ClassDB::bind_method(D_METHOD("size"), &KitchenQueue::size);
        ClassDB::bind_method(D_METHOD("snapshot"), &KitchenQueue::snapshot);
        ClassDB::bind_method(D_METHOD("withdraw", "value"), &KitchenQueue::withdraw);
    }

public:
    void enqueue(const Variant &value) { items.push_back(value); }
    Variant front() const { return items.empty() ? Variant() : items.front(); }
    bool is_empty() const { return items.empty(); }
    int64_t size() const { return static_cast<int64_t>(items.size()); }

    Variant dequeue() {
        if (items.empty()) {
            return {};
        }
        Variant value = items.front();
        items.pop_front();
        return value;
    }

    Array snapshot() const {
        Array result;
        for (const Variant &item : items) {
            result.append(item);
        }
        return result;
    }

    // Remove the first matching entry while preserving the order of the others.
    void withdraw(const Variant &value) {
        const auto match = std::find(items.begin(), items.end(), value);
        if (match != items.end()) {
            items.erase(match);
        }
    }
};

class IngredientStack : public RefCounted {
    GDCLASS(IngredientStack, RefCounted)

    std::vector<int64_t> ingredients;

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("push", "layer"), &IngredientStack::push);
        ClassDB::bind_method(D_METHOD("pop"), &IngredientStack::pop);
        ClassDB::bind_method(D_METHOD("top"), &IngredientStack::top);
        ClassDB::bind_method(D_METHOD("is_empty"), &IngredientStack::is_empty);
        ClassDB::bind_method(D_METHOD("layers"), &IngredientStack::layers);
    }

public:
    void push(int64_t layer) { ingredients.push_back(layer); }
    int64_t top() const { return ingredients.empty() ? -1 : ingredients.back(); }
    bool is_empty() const { return ingredients.empty(); }

    int64_t pop() {
        if (ingredients.empty()) {
            return -1;
        }
        const int64_t layer = ingredients.back();
        ingredients.pop_back();
        return layer;
    }

    TypedArray<int64_t> layers() const {
        TypedArray<int64_t> result;
        for (int64_t layer : ingredients) {
            result.append(layer);
        }
        return result;
    }
};

} // namespace godot
