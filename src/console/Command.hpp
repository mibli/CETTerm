#pragma once

#include <cstdint>
#include <string>

namespace CETTerm::Console {

using SessionId = std::int32_t;
using RequestId = std::int32_t;

struct Request {
    RequestId id;
    std::string source;
};

// Values are part of the Lua/RTTI contract.
enum class ResultStatus : std::int32_t {
    Success = 0,
    CompileError = 1,
    RuntimeError = 2,
    Cancelled = 3,
};

struct Result {
    RequestId id;
    ResultStatus status;
    std::string output;
    std::string values;
    std::string error;
};

} // namespace CETTerm::Console
