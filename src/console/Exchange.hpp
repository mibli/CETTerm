#pragma once

#include "Command.hpp"

#include <mutex>
#include <optional>
#include <queue>

namespace CETTerm::Console {

// Thread-safe, non-waiting exchange of owned values. No engine or Lua dependencies.
// IDs are positive, never reused; zero denotes an unavailable session.
class Exchange {
public:
    // CET lifecycle: starting a session cancels all previous unfinished work.
    [[nodiscard]] SessionId BeginSession();
    void EndSession(SessionId session);

    // Native producer; rejects submissions without an active session.
    [[nodiscard]] std::optional<RequestId> Submit(std::string source);

    // CET update: at most one acquired request may be unfinished.
    [[nodiscard]] std::optional<Request> TryTakeRequest(SessionId session);
    [[nodiscard]] bool Complete(SessionId session, Result result);

    // Native consumer; completed and cancelled results survive session changes.
    [[nodiscard]] std::optional<Result> TryTakeResult();

    // Permanently closes admission and cancels outstanding requests.
    void Stop();

private:
    // Requires mutex ownership.
    void CancelOutstanding();

    std::mutex mutex;
    std::queue<Request> requests;
    std::queue<Result> results;
    SessionId session = 0;
    SessionId nextSession = 1;
    RequestId nextRequest = 1;
    std::optional<RequestId> inFlight;
    bool stopped = false;
};

} // namespace CETTerm::Console
