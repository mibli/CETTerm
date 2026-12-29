#include "../src/console/Exchange.hpp"

#include <cstdlib>
#include <iostream>
#include <thread>

using namespace CETTerm::Console;

namespace {

void Check(bool condition)
{
    if (!condition) {
        std::cerr << "Exchange invariant failed\n";
        std::exit(EXIT_FAILURE);
    }
}

Result Success(RequestId id)
{
    return {id, ResultStatus::Success, "output\n", "42", {}};
}

} // namespace

int main()
{
    Exchange exchange;
    Check(!exchange.Submit("unavailable"));
    const auto first = exchange.BeginSession();
    Check(first > 0);
    const auto a = exchange.Submit("local x = 1\nreturn x");
    const auto b = exchange.Submit("return 2");
    Check(a && b && *a < *b);
    Check(!exchange.TryTakeRequest(0));
    const auto request = exchange.TryTakeRequest(first);
    Check(request && request->id == *a && request->source == "local x = 1\nreturn x");
    Check(!exchange.TryTakeRequest(first));
    Check(!exchange.Complete(first, Success(*b)));
    Check(exchange.Complete(first, Success(*a)));
    Check(!exchange.Complete(first, Success(*a)));
    const auto secondRequest = exchange.TryTakeRequest(first);
    Check(secondRequest && secondRequest->id == *b);
    const auto c = exchange.Submit("return 3");
    Check(c.has_value());

    const auto second = exchange.BeginSession();
    Check(second > first);
    Check(!exchange.Complete(first, Success(*b)));
    exchange.EndSession(first); // Must not close the newer session.
    const auto d = exchange.Submit("return 4");
    Check(d && *d > *c);
    auto result = exchange.TryTakeResult();
    Check(result && result->id == *a && result->status == ResultStatus::Success &&
          result->output == "output\n" && result->values == "42");
    for (auto id : {*b, *c}) {
        result = exchange.TryTakeResult();
        Check(result && result->id == id && result->status == ResultStatus::Cancelled);
    }

    std::thread consumer([&] {
        auto received = exchange.TryTakeRequest(second);
        Check(received && received->id == *d);
        Check(exchange.Complete(second, Success(received->id)));
    });
    consumer.join();
    result = exchange.TryTakeResult();
    Check(result && result->id == *d && result->status == ResultStatus::Success);
    Check(!exchange.TryTakeResult());

    const auto e = exchange.Submit("return 5");
    Check(e.has_value());
    exchange.EndSession(second);
    Check(!exchange.Submit("closed"));
    result = exchange.TryTakeResult();
    Check(result && result->id == *e && result->status == ResultStatus::Cancelled);

    const auto third = exchange.BeginSession();
    const auto f = exchange.Submit("return 6");
    Check(f && exchange.TryTakeRequest(third));
    exchange.Stop();
    exchange.Stop();
    Check(exchange.BeginSession() == 0 && !exchange.Submit("stopped"));
    Check(!exchange.Complete(third, Success(*f)));
    result = exchange.TryTakeResult();
    Check(result && result->id == *f && result->status == ResultStatus::Cancelled);
    Check(!exchange.TryTakeResult());
    std::cout << "Exchange tests passed\n";
}
