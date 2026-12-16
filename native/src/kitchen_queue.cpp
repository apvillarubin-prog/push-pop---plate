#include "kitchen_queue.h"

namespace godot {

void KitchenQueue::_bind_methods() {
    ClassDB::bind_method(D_METHOD("enqueue", "value"), &KitchenQueue::enqueue);
    ClassDB::bind_method(D_METHOD("front"), &KitchenQueue::front);
    ClassDB::bind_method(D_METHOD("dequeue"), &KitchenQueue::dequeue);
    ClassDB::bind_method(D_METHOD("is_empty"), &KitchenQueue::is_empty);
    ClassDB::bind_method(D_METHOD("size"), &KitchenQueue::size);
    ClassDB::bind_method(D_METHOD("snapshot"), &KitchenQueue::snapshot);
    ClassDB::bind_method(D_METHOD("withdraw", "value"), &KitchenQueue::withdraw);
}

void KitchenQueue::enqueue(const Variant &value) { items.enqueue(value); }

Variant KitchenQueue::front() const { return items.empty() ? Variant() : items.front(); }

bool KitchenQueue::is_empty() const { return items.empty(); }

int64_t KitchenQueue::size() const { return static_cast<int64_t>(items.size()); }

Variant KitchenQueue::dequeue() {
    if (items.empty()) {
        return {};
    }
    Variant value = items.front();
    items.dequeue();
    return value;
}

Array KitchenQueue::snapshot() const {
    Array result;
    for (const Variant &item : items) {
        result.append(item);
    }
    return result;
}

void KitchenQueue::withdraw(const Variant &value) {
    items.withdraw(value);
}

} // namespace godot
