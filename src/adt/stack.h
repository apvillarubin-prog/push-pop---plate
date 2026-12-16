#pragma once

#include <vector>

namespace kitchen {

template <typename T>
class Stack {
    std::vector<T> items;

public:
    void push(const T &value) { items.push_back(value); }
    const T &top() const { return items.back(); }
    void pop() { items.pop_back(); }
    bool empty() const { return items.empty(); }
    void clear() { items.clear(); }
    auto begin() const { return items.begin(); }
    auto end() const { return items.end(); }
};

} // namespace kitchen
