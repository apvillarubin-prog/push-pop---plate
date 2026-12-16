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

void KitchenQueue::enqueue(const Variant &queued_item) { items.enqueue(queued_item); }

Variant KitchenQueue::front() const { return items.empty() ? Variant() : items.front(); }

bool KitchenQueue::is_empty() const { return items.empty(); }

int64_t KitchenQueue::size() const { return static_cast<int64_t>(items.size()); }

Variant KitchenQueue::dequeue() {
    if (items.empty()) {
        return {};
    }
    Variant front_item = items.front();
    items.dequeue();
    return front_item;
}

Array KitchenQueue::snapshot() const {
    Array queued_items;
    for (const Variant &queued_item : items) {
        queued_items.append(queued_item);
    }
    return queued_items;
}

void KitchenQueue::withdraw(const Variant &queued_item) {
    items.withdraw(queued_item);
}

} // namespace godot
