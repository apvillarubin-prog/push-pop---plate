#pragma once

#include <algorithm>
#include <deque>

namespace kitchen {

template <typename T>
class Queue {
    std::deque<T> items;

public:
    void enqueue(const T &value) { items.push_back(value); }
    const T &front() const { return items.front(); }
    void dequeue() { items.pop_front(); }
    bool empty() const { return items.empty(); }
    auto size() const { return items.size(); }
    auto begin() const { return items.begin(); }
    auto end() const { return items.end(); }

    // Remove the first matching entry and keep the other entries in FIFO order.
    void withdraw(const T &value) {
        const auto match = std::find(items.begin(), items.end(), value);
        if (match != items.end()) {
            items.erase(match);
        }
    }
};

} // namespace kitchen
