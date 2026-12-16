#pragma once

#include <deque>

namespace kitchen {

template <typename T>
class Deque {
    std::deque<T> items;

public:
    void push_back(const T &value) { items.push_back(value); }
    const T &front() const { return items.front(); }
    void pop_front() { items.pop_front(); }
    void pop_back() { items.pop_back(); }
    bool empty() const { return items.empty(); }
    void clear() { items.clear(); }
};

} // namespace kitchen
