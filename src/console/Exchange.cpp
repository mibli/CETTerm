#include "Exchange.hpp"

#include <limits>
#include <utility>

namespace CETTerm::Console {
namespace {

std::int32_t TakeId(std::int32_t& next)
{
    const auto id = next;
    if (next != 0) {
        next = next == std::numeric_limits<std::int32_t>::max() ? 0 : next + 1;
    }
    return id;
}

} // namespace

SessionId Exchange::BeginSession()
{
    std::lock_guard lock(mutex);
    if (stopped) {
        return 0;
    }
    CancelOutstanding();
    session = TakeId(nextSession);
    return session;
}

void Exchange::EndSession(SessionId token)
{
    std::lock_guard lock(mutex);
    if (token != 0 && token == session) {
        CancelOutstanding();
        session = 0;
    }
}

std::optional<RequestId> Exchange::Submit(std::string source)
{
    std::lock_guard lock(mutex);
    if (stopped || session == 0 || nextRequest == 0) {
        return std::nullopt;
    }
    const auto id = TakeId(nextRequest);
    requests.push({id, std::move(source)});
    return id;
}

std::optional<Request> Exchange::TryTakeRequest(SessionId token)
{
    std::lock_guard lock(mutex);
    if (stopped || token == 0 || token != session || inFlight || requests.empty()) {
        return std::nullopt;
    }
    auto request = std::move(requests.front());
    requests.pop();
    inFlight = request.id;
    return request;
}

bool Exchange::Complete(SessionId token, Result result)
{
    std::lock_guard lock(mutex);
    if (stopped || token == 0 || token != session || inFlight != result.id) {
        return false;
    }
    results.push(std::move(result));
    inFlight.reset();
    return true;
}

std::optional<Result> Exchange::TryTakeResult()
{
    std::lock_guard lock(mutex);
    if (results.empty()) {
        return std::nullopt;
    }
    auto result = std::move(results.front());
    results.pop();
    return result;
}

void Exchange::Stop()
{
    std::lock_guard lock(mutex);
    stopped = true;
    CancelOutstanding();
    session = 0;
}

void Exchange::CancelOutstanding()
{
    if (inFlight) {
        results.push({*inFlight, ResultStatus::Cancelled, {}, {}, {}});
        inFlight.reset();
    }
    while (!requests.empty()) {
        results.push({requests.front().id, ResultStatus::Cancelled, {}, {}, {}});
        requests.pop();
    }
}

} // namespace CETTerm::Console
